import tempfile
import unittest
from datetime import date
from pathlib import Path

from fastapi import HTTPException

from backend import main


class BackendApiTests(unittest.TestCase):
    def setUp(self):
        self.temp_dir = tempfile.TemporaryDirectory()
        self.original_database_path = main.DATABASE_PATH
        main.DATABASE_PATH = Path(self.temp_dir.name) / "test.sqlite"
        main.initialize_database()

    def tearDown(self):
        main.DATABASE_PATH = self.original_database_path
        self.temp_dir.cleanup()

    def test_schema_file_creates_tables_and_initial_data(self):
        with main.connect() as connection:
            tables = {
                row["name"]
                for row in connection.execute(
                    "SELECT name FROM sqlite_master WHERE type = 'table'"
                )
            }
            self.assertTrue(
                {"bahan_baku", "menu", "resep", "transaksi"}.issubset(tables)
            )
            self.assertEqual(
                connection.execute("SELECT COUNT(*) FROM resep").fetchone()[0], 1
            )
            stock = connection.execute(
                "SELECT nama, jumlah, satuan FROM bahan_baku"
            ).fetchone()
            self.assertEqual(tuple(stock), ("Beras", 0.0, "kg"))

        main.create_bahan_baku(
            main.BahanBakuInput(nama="Telur", jumlah=4, satuan="butir")
        )
        main.initialize_database()
        self.assertEqual(
            [item["nama"] for item in main.get_bahan_baku()["data"]],
            ["Beras", "Telur"],
        )

    def test_existing_database_gets_payment_status_column(self):
        with main.connect() as connection:
            connection.execute("DROP TABLE transaksi")
            connection.execute(
                """
                CREATE TABLE transaksi (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    nama_menu TEXT NOT NULL,
                    jumlah INTEGER NOT NULL,
                    total_harga REAL NOT NULL,
                    tanggal TEXT NOT NULL,
                    metode_pembayaran TEXT NOT NULL DEFAULT 'cash',
                    qris_payload TEXT,
                    sumber TEXT NOT NULL DEFAULT 'manual'
                )
                """
            )
            connection.execute(
                """
                INSERT INTO transaksi
                    (nama_menu, jumlah, total_harga, tanggal, metode_pembayaran)
                VALUES ('Nasi', 1, 10000, '2026-12-16', 'cash')
                """
            )
            connection.execute(
                """
                INSERT INTO transaksi
                    (nama_menu, jumlah, total_harga, tanggal, metode_pembayaran,
                     sumber)
                VALUES ('Es Teh', 1, 5000, '2026-12-16', 'cash', 'pelanggan')
                """
            )

        main.initialize_database()

        transactions = {
            transaction["nama_menu"]: transaction
            for transaction in main.get_transaksi()["data"]
        }
        self.assertEqual(transactions["Nasi"]["status_pembayaran"], "lunas")
        self.assertEqual(transactions["Es Teh"]["status_pembayaran"], "pending")
        self.assertEqual(main.get_ringkasan()["data"]["omzet"], 10000)

    def test_revenue_only_counts_confirmed_transactions(self):
        main.create_transaksi(
            main.TransaksiInput(
                nama_menu="Nasi",
                jumlah=1,
                total_harga=10000,
                tanggal=date(2026, 12, 16),
                status_pembayaran="lunas",
            )
        )
        main.create_transaksi(
            main.TransaksiInput(
                nama_menu="Es Teh",
                jumlah=1,
                total_harga=5000,
                tanggal=date(2026, 12, 16),
                metode_pembayaran="qris",
                status_pembayaran="pending",
            )
        )

        summary = main.get_ringkasan()["data"]

        self.assertEqual(summary["total_transaksi"], 2)
        self.assertEqual(summary["transaksi_lunas"], 1)
        self.assertEqual(summary["transaksi_pending"], 1)
        self.assertEqual(summary["omzet"], 10000)

    def test_confirming_pending_transaction_counts_it_as_revenue(self):
        created = main.create_transaksi(
            main.TransaksiInput(
                nama_menu="Nasi",
                jumlah=1,
                total_harga=10000,
                tanggal=date(2026, 12, 16),
                metode_pembayaran="qris",
                status_pembayaran="pending",
            )
        )

        confirmed = main.confirm_transaksi_payment(created["data"]["id"])

        self.assertEqual(confirmed["data"]["status_pembayaran"], "lunas")
        self.assertEqual(main.get_ringkasan()["data"]["omzet"], 10000)

    def test_admin_page_is_served(self):
        response = main.admin_dashboard()
        page = response.body.decode()
        self.assertIn("Ringkasan usaha dan pembayaran", page)
        self.assertIn("Konfirmasi lunas", page)
        self.assertIn("/konfirmasi", page)

    def test_order_deducts_stock_and_rejects_overselling(self):
        initial_menu = main.get_menu()["data"][0]
        self.assertEqual(initial_menu["porsi_tersedia"], 0)

        main.update_bahan_baku(
            1, main.BahanBakuInput(nama="Beras", jumlah=0.25, satuan="kg")
        )
        self.assertEqual(main.get_menu()["data"][0]["porsi_tersedia"], 2)

        order = main.create_pesanan(main.PesananInput(menu_id=1, jumlah=2))
        self.assertEqual(order["data"]["total_harga"], 20000)
        self.assertEqual(order["data"]["porsi_tersedia"], 0)
        self.assertEqual(order["data"]["sumber"], "pelanggan")
        self.assertEqual(order["data"]["status_pembayaran"], "pending")
        self.assertAlmostEqual(main.get_bahan_baku()["data"][0]["jumlah"], 0.05)

        with self.assertRaises(HTTPException) as error:
            main.create_pesanan(main.PesananInput(menu_id=1, jumlah=1))
        self.assertEqual(error.exception.status_code, 409)
        self.assertAlmostEqual(main.get_bahan_baku()["data"][0]["jumlah"], 0.05)
        self.assertEqual(main.get_transaksi()["data"][0]["jumlah"], 2)

    def test_menu_is_unavailable_when_recipe_units_do_not_match_stock(self):
        main.update_bahan_baku(
            1, main.BahanBakuInput(nama="Beras", jumlah=10, satuan="gram")
        )
        self.assertEqual(main.get_menu()["data"][0]["porsi_tersedia"], 0)
        with self.assertRaises(HTTPException) as error:
            main.create_pesanan(main.PesananInput(menu_id=1, jumlah=1))
        self.assertEqual(error.exception.status_code, 409)

    def test_stock_crud_persists_fractional_quantities(self):
        created = main.create_bahan_baku(
            main.BahanBakuInput(nama="Telur", jumlah=3, satuan="butir")
        )
        item_id = created["data"]["id"]
        updated = main.update_bahan_baku(
            item_id,
            main.BahanBakuInput(nama="Telur", jumlah=3.5, satuan="butir"),
        )
        self.assertEqual(updated["data"]["jumlah"], 3.5)
        main.delete_bahan_baku(item_id)
        self.assertEqual(
            [item["nama"] for item in main.get_bahan_baku()["data"]], ["Beras"]
        )


if __name__ == "__main__":
    unittest.main()
