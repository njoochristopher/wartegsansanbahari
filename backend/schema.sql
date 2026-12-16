CREATE TABLE IF NOT EXISTS bahan_baku (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nama TEXT NOT NULL COLLATE NOCASE UNIQUE,
    jumlah REAL NOT NULL DEFAULT 0 CHECK (jumlah >= 0),
    satuan TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS menu (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nama TEXT NOT NULL UNIQUE,
    harga REAL NOT NULL CHECK (harga >= 0),
    aktif INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS resep (
    menu_id INTEGER NOT NULL REFERENCES menu(id) ON DELETE CASCADE,
    bahan_baku_id INTEGER NOT NULL REFERENCES bahan_baku(id) ON DELETE RESTRICT,
    jumlah REAL NOT NULL CHECK (jumlah > 0),
    satuan TEXT NOT NULL,
    PRIMARY KEY (menu_id, bahan_baku_id)
);

CREATE TABLE IF NOT EXISTS transaksi (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nama_menu TEXT NOT NULL,
    jumlah INTEGER NOT NULL CHECK (jumlah > 0),
    total_harga REAL NOT NULL CHECK (total_harga >= 0),
    tanggal TEXT NOT NULL,
    metode_pembayaran TEXT NOT NULL DEFAULT 'cash',
    qris_payload TEXT,
    sumber TEXT NOT NULL DEFAULT 'manual',
    status_pembayaran TEXT NOT NULL DEFAULT 'lunas'
        CHECK (status_pembayaran IN ('pending', 'lunas'))
);

INSERT OR IGNORE INTO bahan_baku (nama, jumlah, satuan)
VALUES ('Beras', 0, 'kg');

INSERT OR IGNORE INTO menu (nama, harga)
VALUES ('Nasi', 10000);

INSERT OR IGNORE INTO resep (menu_id, bahan_baku_id, jumlah, satuan)
SELECT menu.id, bahan_baku.id, 0.1, 'kg'
FROM menu
CROSS JOIN bahan_baku
WHERE menu.nama = 'Nasi' AND bahan_baku.nama = 'Beras';
