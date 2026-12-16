import tempfile
import unittest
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
