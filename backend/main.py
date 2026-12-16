import math
import os
import sqlite3
from contextlib import asynccontextmanager, contextmanager
from datetime import date
from pathlib import Path
from typing import Annotated, Iterator, Literal

from fastapi import FastAPI, HTTPException, Response
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from pydantic import BaseModel, Field


DATABASE_PATH = Path(
    os.environ.get("DATABASE_PATH", Path(__file__).with_name("wartegsansan.db"))
)


@contextmanager
def connect() -> Iterator[sqlite3.Connection]:
    DATABASE_PATH.parent.mkdir(parents=True, exist_ok=True)
    connection = sqlite3.connect(DATABASE_PATH, timeout=10)
    connection.row_factory = sqlite3.Row
    connection.execute("PRAGMA foreign_keys = ON")
    try:
        yield connection
        connection.commit()
    except Exception:
        connection.rollback()
        raise
    finally:
        connection.close()


def initialize_database() -> None:
    with connect() as connection:
        schema = Path(__file__).with_name("schema.sql").read_text(encoding="utf-8")
        connection.executescript(schema)
        transaction_columns = {
            row["name"]
            for row in connection.execute("PRAGMA table_info(transaksi)")
        }
        if "status_pembayaran" not in transaction_columns:
            connection.execute(
                """
                ALTER TABLE transaksi
                ADD COLUMN status_pembayaran TEXT NOT NULL DEFAULT 'lunas'
                CHECK (status_pembayaran IN ('pending', 'lunas'))
                """
            )
            connection.execute(
                """
                UPDATE transaksi SET status_pembayaran = 'pending'
                WHERE sumber = 'pelanggan'
                """
            )


@asynccontextmanager
async def lifespan(_: FastAPI):
    initialize_database()
    yield


app = FastAPI(title="Warteg Sansan Bahari API", version="1.0.0", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


class BahanBakuInput(BaseModel):
    nama: Annotated[str, Field(min_length=1, max_length=120)]
    jumlah: Annotated[float, Field(ge=0)]
    satuan: Annotated[str, Field(min_length=1, max_length=30)]


class TransaksiInput(BaseModel):
    nama_menu: Annotated[str, Field(min_length=1, max_length=120)]
    jumlah: Annotated[int, Field(gt=0)]
    total_harga: Annotated[float, Field(ge=0)]
    tanggal: date
    metode_pembayaran: Literal["cash", "qris"] = "cash"
    qris_payload: str | None = None
    status_pembayaran: Literal["pending", "lunas"] = "lunas"


class PesananInput(BaseModel):
    menu_id: Annotated[int, Field(gt=0)]
    jumlah: Annotated[int, Field(gt=0)]


def envelope(data):
    return {"success": True, "data": data}


def menu_availability(connection: sqlite3.Connection, menu_id: int) -> int:
    recipe = connection.execute(
        """
        SELECT b.jumlah AS stok, b.satuan AS satuan_stok,
               r.jumlah AS jumlah_resep, r.satuan AS satuan_resep
        FROM resep r
        JOIN bahan_baku b ON b.id = r.bahan_baku_id
        WHERE r.menu_id = ?
        """,
        (menu_id,),
    ).fetchall()
    if not recipe:
        return 0
    availability = []
    for ingredient in recipe:
        if ingredient["satuan_stok"].strip().casefold() != ingredient[
            "satuan_resep"
        ].strip().casefold():
            return 0
        availability.append(
            math.floor(ingredient["stok"] / ingredient["jumlah_resep"] + 1e-9)
        )
    return min(availability)


def menu_rows(connection: sqlite3.Connection):
    menus = connection.execute(
        "SELECT id, nama, harga FROM menu WHERE aktif = 1 ORDER BY id"
    ).fetchall()
    result = []
    for menu in menus:
        ingredients = connection.execute(
            """
            SELECT b.nama, r.jumlah AS jumlah_per_porsi, r.satuan
            FROM resep r
            JOIN bahan_baku b ON b.id = r.bahan_baku_id
            WHERE r.menu_id = ?
            ORDER BY b.nama
            """,
            (menu["id"],),
        ).fetchall()
        result.append(
            {
                "id": menu["id"],
                "nama": menu["nama"],
                "harga": menu["harga"],
                "porsi_tersedia": menu_availability(connection, menu["id"]),
                "bahan": [dict(ingredient) for ingredient in ingredients],
            }
        )
    return result


@app.get("/")
def health():
    return {"status": "ok", "service": "Warteg Sansan Bahari API"}


@app.get("/admin", response_class=HTMLResponse)
def admin_dashboard():
    page = Path(__file__).with_name("admin.html").read_text(encoding="utf-8")
    return HTMLResponse(page)


@app.get("/ringkasan")
def get_ringkasan():
    with connect() as connection:
        row = connection.execute(
            """
            SELECT COUNT(*) AS total_transaksi,
                   SUM(CASE WHEN status_pembayaran = 'lunas' THEN 1 ELSE 0 END)
                       AS transaksi_lunas,
                   SUM(CASE WHEN status_pembayaran = 'pending' THEN 1 ELSE 0 END)
                       AS transaksi_pending,
                   COALESCE(
                       SUM(CASE
                           WHEN status_pembayaran = 'lunas' THEN total_harga
                           ELSE 0
                       END),
                       0
                   ) AS omzet
            FROM transaksi
            """
        ).fetchone()
    return envelope(dict(row))


@app.get("/bahan-baku")
def get_bahan_baku():
    with connect() as connection:
        rows = connection.execute(
            "SELECT id, nama, jumlah, satuan FROM bahan_baku ORDER BY nama"
        ).fetchall()
    return envelope([dict(row) for row in rows])


@app.post("/bahan-baku", status_code=201)
def create_bahan_baku(item: BahanBakuInput):
    try:
        with connect() as connection:
            cursor = connection.execute(
                "INSERT INTO bahan_baku (nama, jumlah, satuan) VALUES (?, ?, ?)",
                (item.nama.strip(), item.jumlah, item.satuan.strip()),
            )
            row = connection.execute(
                "SELECT id, nama, jumlah, satuan FROM bahan_baku WHERE id = ?",
                (cursor.lastrowid,),
            ).fetchone()
    except sqlite3.IntegrityError as error:
        raise HTTPException(409, "Nama bahan baku sudah terdaftar") from error
    return envelope(dict(row))


@app.put("/bahan-baku/{item_id}")
def update_bahan_baku(item_id: int, item: BahanBakuInput):
    try:
        with connect() as connection:
            cursor = connection.execute(
                "UPDATE bahan_baku SET nama = ?, jumlah = ?, satuan = ? WHERE id = ?",
                (item.nama.strip(), item.jumlah, item.satuan.strip(), item_id),
            )
            if cursor.rowcount == 0:
                raise HTTPException(404, "Bahan baku tidak ditemukan")
            row = connection.execute(
                "SELECT id, nama, jumlah, satuan FROM bahan_baku WHERE id = ?",
                (item_id,),
            ).fetchone()
    except sqlite3.IntegrityError as error:
        raise HTTPException(409, "Nama bahan baku sudah terdaftar") from error
    return envelope(dict(row))


@app.delete("/bahan-baku/{item_id}", status_code=204)
def delete_bahan_baku(item_id: int):
    try:
        with connect() as connection:
            cursor = connection.execute(
                "DELETE FROM bahan_baku WHERE id = ?", (item_id,)
            )
            if cursor.rowcount == 0:
                raise HTTPException(404, "Bahan baku tidak ditemukan")
    except sqlite3.IntegrityError as error:
        raise HTTPException(
            409, "Bahan baku masih digunakan dalam resep menu"
        ) from error
    return Response(status_code=204)


@app.get("/menu")
def get_menu():
    with connect() as connection:
        return envelope(menu_rows(connection))


@app.post("/pesanan", status_code=201)
def create_pesanan(order: PesananInput):
    with connect() as connection:
        connection.execute("BEGIN IMMEDIATE")
        menu = connection.execute(
            "SELECT id, nama, harga FROM menu WHERE id = ? AND aktif = 1",
            (order.menu_id,),
        ).fetchone()
        if menu is None:
            raise HTTPException(404, "Menu tidak ditemukan")
        available = menu_availability(connection, order.menu_id)
        if order.jumlah > available:
            raise HTTPException(
                409,
                f"Stok tidak mencukupi. Maksimal tersedia {available} porsi.",
            )
        recipe = connection.execute(
            """
            SELECT b.id, b.jumlah AS stok, b.satuan AS satuan_stok,
                   r.jumlah AS jumlah_resep, r.satuan AS satuan_resep
            FROM resep r
            JOIN bahan_baku b ON b.id = r.bahan_baku_id
            WHERE r.menu_id = ?
            """,
            (order.menu_id,),
        ).fetchall()
        if not recipe:
            raise HTTPException(409, "Resep menu belum dikonfigurasi")
        for ingredient in recipe:
            if ingredient["satuan_stok"].strip().casefold() != ingredient[
                "satuan_resep"
            ].strip().casefold():
                raise HTTPException(
                    409, "Satuan resep tidak cocok dengan satuan stok bahan baku"
                )
            remaining = max(
                0,
                ingredient["stok"] - ingredient["jumlah_resep"] * order.jumlah,
            )
            connection.execute(
                "UPDATE bahan_baku SET jumlah = ? WHERE id = ?",
                (remaining, ingredient["id"]),
            )
        total_harga = menu["harga"] * order.jumlah
        cursor = connection.execute(
            """
            INSERT INTO transaksi
                (nama_menu, jumlah, total_harga, tanggal, metode_pembayaran,
                 status_pembayaran, sumber)
            VALUES (?, ?, ?, ?, 'cash', 'pending', 'pelanggan')
            """,
            (menu["nama"], order.jumlah, total_harga, date.today().isoformat()),
        )
        transaction = connection.execute(
            "SELECT id, nama_menu, jumlah, total_harga, tanggal, "
            "metode_pembayaran, qris_payload, sumber, status_pembayaran "
            "FROM transaksi WHERE id = ?",
            (cursor.lastrowid,),
        ).fetchone()
    return envelope(
        {
            **dict(transaction),
            "porsi_tersedia": menu_availability_after_order(order.menu_id),
        }
    )


def menu_availability_after_order(menu_id: int) -> int:
    with connect() as connection:
        return menu_availability(connection, menu_id)


@app.get("/transaksi")
def get_transaksi():
    with connect() as connection:
        rows = connection.execute(
            "SELECT id, nama_menu, jumlah, total_harga, tanggal, "
            "metode_pembayaran, qris_payload, sumber, status_pembayaran "
            "FROM transaksi ORDER BY id DESC"
        ).fetchall()
    return envelope([dict(row) for row in rows])


@app.post("/transaksi", status_code=201)
def create_transaksi(item: TransaksiInput):
    with connect() as connection:
        cursor = connection.execute(
            """
            INSERT INTO transaksi
                (nama_menu, jumlah, total_harga, tanggal, metode_pembayaran,
                 qris_payload, status_pembayaran)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            (
                item.nama_menu.strip(),
                item.jumlah,
                item.total_harga,
                item.tanggal.isoformat(),
                item.metode_pembayaran,
                item.qris_payload,
                item.status_pembayaran,
            ),
        )
        row = connection.execute(
            "SELECT id, nama_menu, jumlah, total_harga, tanggal, "
            "metode_pembayaran, qris_payload, sumber, status_pembayaran "
            "FROM transaksi WHERE id = ?",
            (cursor.lastrowid,),
        ).fetchone()
    return envelope(dict(row))


@app.post("/transaksi/{transaction_id}/konfirmasi")
def confirm_transaksi_payment(transaction_id: int):
    with connect() as connection:
        existing = connection.execute(
            "SELECT id FROM transaksi WHERE id = ?", (transaction_id,)
        ).fetchone()
        if existing is None:
            raise HTTPException(404, "Transaksi tidak ditemukan")
        connection.execute(
            "UPDATE transaksi SET status_pembayaran = 'lunas' WHERE id = ?",
            (transaction_id,),
        )
        row = connection.execute(
            "SELECT id, nama_menu, jumlah, total_harga, tanggal, "
            "metode_pembayaran, qris_payload, sumber, status_pembayaran "
            "FROM transaksi WHERE id = ?",
            (transaction_id,),
        ).fetchone()
    return envelope(dict(row))


@app.put("/transaksi/{transaction_id}")
def update_transaksi(transaction_id: int, item: TransaksiInput):
    with connect() as connection:
        existing = connection.execute(
            "SELECT sumber FROM transaksi WHERE id = ?", (transaction_id,)
        ).fetchone()
        if existing is None:
            raise HTTPException(404, "Transaksi tidak ditemukan")
        if existing["sumber"] == "pelanggan":
            raise HTTPException(
                409, "Pesanan pelanggan tidak dapat diubah dari halaman transaksi"
            )
        connection.execute(
            """
            UPDATE transaksi SET nama_menu = ?, jumlah = ?, total_harga = ?,
                tanggal = ?, metode_pembayaran = ?, qris_payload = ?,
                status_pembayaran = ?
            WHERE id = ?
            """,
            (
                item.nama_menu.strip(),
                item.jumlah,
                item.total_harga,
                item.tanggal.isoformat(),
                item.metode_pembayaran,
                item.qris_payload,
                item.status_pembayaran,
                transaction_id,
            ),
        )
        row = connection.execute(
            "SELECT id, nama_menu, jumlah, total_harga, tanggal, "
            "metode_pembayaran, qris_payload, sumber, status_pembayaran "
            "FROM transaksi WHERE id = ?",
            (transaction_id,),
        ).fetchone()
    return envelope(dict(row))


@app.delete("/transaksi/{transaction_id}", status_code=204)
def delete_transaksi(transaction_id: int):
    with connect() as connection:
        existing = connection.execute(
            "SELECT sumber FROM transaksi WHERE id = ?", (transaction_id,)
        ).fetchone()
        if existing is None:
            raise HTTPException(404, "Transaksi tidak ditemukan")
        if existing["sumber"] == "pelanggan":
            raise HTTPException(
                409, "Pesanan pelanggan tidak dapat dihapus dari halaman transaksi"
            )
        connection.execute("DELETE FROM transaksi WHERE id = ?", (transaction_id,))
    return Response(status_code=204)
