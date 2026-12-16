# Warteg Sansan Bahari

Aplikasi proyek UAS Warteg Sansan Bahari: frontend Flutter terhubung ke backend FastAPI dengan database SQLite. Pelanggan melihat jumlah porsi yang dapat dijual berdasarkan stok resep, sedangkan pengelola dapat memperbarui stok dan melihat transaksi.

## Dasar kebutuhan mitra

Wawancara dengan Eka Murni (Koordinator) mengidentifikasi kendala pemantauan stok makanan/minuman dan kebutuhan membeli persediaan ke pasar. Mitra membutuhkan database untuk mengelola stok dan aplikasi pemesanan. Usaha menerima pembayaran tunai dan QRIS, sementara pelanggan membutuhkan proses pemilihan/pemesanan makanan yang lebih mudah.

Menu awal adalah **Nasi**, harga Rp10.000, dengan resep 0,1 kg beras per porsi. Backend memulai stok beras pada 0 kg agar jumlah porsi tidak mengklaim stok yang belum dicatat. Tambahkan stok Beras pada tab **Stok** untuk mengaktifkan pemesanan. Takaran dan harga ini adalah data awal proyek, bukan konfirmasi mitra.

## Menjalankan dan menguji

Jalankan backend dari root repository:

```powershell
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r backend\requirements.txt
.\.venv\Scripts\python.exe -m uvicorn backend.main:app --reload --host 0.0.0.0 --port 8000
```

Database dibuat otomatis di `backend\wartegsansan.db`. Set `DATABASE_PATH` untuk memakai lokasi database lain. API docs tersedia di `http://127.0.0.1:8000/docs`.

Di terminal lain, jalankan Flutter:

```powershell
flutter pub get
flutter test
flutter run
```

Alamat API default adalah `http://127.0.0.1:8000`. Untuk Android Emulator, jalankan `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`; untuk perangkat fisik, ganti alamat tersebut dengan IP LAN komputer. HTTP tanpa TLS dan API tanpa autentikasi hanya untuk demo lokal/UAS; gunakan HTTPS dan kontrol akses sebelum dipakai di jaringan publik.

Tes backend: `.\.venv\Scripts\python.exe -m unittest backend.test_main`. Tes Flutter: `flutter test`.

## Rancangan data dan kontrak API

FastAPI membuat tabel `bahan_baku`, `menu`, `resep`, dan `transaksi` saat pertama dijalankan. Stok menggunakan bilangan desimal agar bahan dalam kg/liter dapat dipakai dalam takaran resep; satuan resep harus sama dengan satuan stok. Pemesanan dan pengurangan stok dijalankan dalam satu transaksi SQLite, sehingga pesanan yang melebihi stok ditolak tanpa mengubah stok.

```sql
CREATE TABLE bahan_baku (
    id       INTEGER PRIMARY KEY AUTOINCREMENT,
    nama     TEXT NOT NULL UNIQUE,
    jumlah   REAL NOT NULL CHECK (jumlah >= 0),
    satuan   TEXT NOT NULL
);

CREATE TABLE menu (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nama TEXT NOT NULL UNIQUE,
    harga REAL NOT NULL CHECK (harga >= 0),
    aktif INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE resep (
    menu_id INTEGER NOT NULL REFERENCES menu(id),
    bahan_baku_id INTEGER NOT NULL REFERENCES bahan_baku(id),
    jumlah REAL NOT NULL CHECK (jumlah > 0),
    satuan TEXT NOT NULL,
    PRIMARY KEY (menu_id, bahan_baku_id)
);

CREATE TABLE transaksi (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nama_menu TEXT NOT NULL,
    jumlah INTEGER NOT NULL CHECK (jumlah > 0),
    total_harga REAL NOT NULL CHECK (total_harga >= 0),
    tanggal TEXT NOT NULL,
    metode_pembayaran TEXT NOT NULL DEFAULT 'cash',
    qris_payload TEXT NULL
);
```

| Operasi | Endpoint | JSON utama |
| --- | --- | --- |
| Daftar stok | `GET /bahan-baku` | `{ "data": [{ "id": 1, "nama": "Beras", "jumlah": 5, "satuan": "kg" }] }` |
| Tambah stok | `POST /bahan-baku` | `{ "nama": "Beras", "jumlah": 5, "satuan": "kg" }` |
| Ubah stok | `PUT /bahan-baku/{id}` | field bahan baku yang diperbarui |
| Hapus stok | `DELETE /bahan-baku/{id}` | respons sukses, termasuk respons kosong |
| Daftar menu & porsi tersedia | `GET /menu` | `{ "data": [{ "id": 1, "nama": "Nasi", "harga": 10000, "porsi_tersedia": 0, "bahan": [{ "nama": "Beras", "jumlah_per_porsi": 0.1, "satuan": "kg" }] }] }` |
| Buat pesanan pelanggan | `POST /pesanan` | `{ "menu_id": 1, "jumlah": 1 }`; backend memvalidasi dan mengurangi stok |
| Daftar transaksi | `GET /transaksi` | `{ "data": [{ "id": 1, "nama_menu": "Nasi Ayam", "jumlah": 2, "total_harga": 30000, "tanggal": "2026-12-14" }] }` |
| Tambah transaksi | `POST /transaksi` | `{ "nama_menu": "Nasi Ayam", "jumlah": 2, "total_harga": 30000, "tanggal": "2026-12-14", "metode_pembayaran": "qris", "qris_payload": "payload-qriserver-merchant" }` |
| Ubah transaksi | `PUT /transaksi/{id}` | field transaksi yang diperbarui |
| Hapus transaksi | `DELETE /transaksi/{id}` | respons sukses, termasuk respons kosong |

Backend membungkus respons daftar/objek dengan key `data`; respons error menyertakan `detail`. Pesanan pelanggan dicatat sebagai transaksi tunai. Transaksi yang dibuat pelanggan tidak dapat diubah atau dihapus lewat endpoint transaksi, karena perubahan tersebut akan membuat pencatatan stok tidak sesuai.
Pencatatan manual melalui `POST /transaksi` hanya mencatat transaksi; endpoint tersebut tidak mengurangi stok. Gunakan `POST /pesanan` untuk penjualan pelanggan yang harus tervalidasi terhadap resep dan stok.

## Wireframe dan navigasi

```text
+---------------------------+
| RINGKASAN OPERASIONAL     |
| stok | stok kritis        |
| transaksi | omzet         |
+---------------------------+
| Ringkasan | Stok | Menu | Transaksi |
+---------------------------+
       |           |
       v           v
  Daftar bahan   Daftar transaksi
  [+ Tambah]     [+ Tambah]
       |           |
       v           v
  Form stok      Form transaksi
  tambah/ubah    tambah/ubah
```

Navigasi utama memakai empat tab bawah: **Ringkasan**, **Stok**, **Menu**, dan **Transaksi**. Menu hanya mengaktifkan tombol pesan untuk porsi yang tersedia; backend tetap memeriksa ulang stok saat pesanan dikirim agar dua pesanan bersamaan tidak menjual stok yang sama. Aplikasi langsung membuka dashboard tanpa formulir login.

## Pengujian black-box

Pengujian Flutter memakai widget test dan `MockClient`; pengujian backend memakai database SQLite sementara. Keduanya tidak memerlukan database atau server produksi.

| Skenario | Hasil yang diharapkan | Cara verifikasi |
| --- | --- | --- |
| Membuka aplikasi | Dashboard tampil langsung tanpa login | `test/widget_test.dart` |
| Menampilkan menu dan mencegah pemesanan menu habis | Porsi tersedia ditampilkan dan tombol menu habis nonaktif | `test/menu_pelanggan_test.dart` |
| Mengirim pesanan | Payload berisi ID menu dan jumlah porsi | `test/api_services_test.dart` |
| Validasi stok backend | Stok terpotong sesuai resep; pesanan berlebih ditolak tanpa potong stok | `backend/test_main.py` |
| Membaca daftar bahan | JSON dipetakan ke model tanpa token autentikasi | `test/api_services_test.dart` |
| Menambah dan mengubah stok | Metode, endpoint, dan payload JSON sesuai kontrak | `test/api_services_test.dart` |
| Menghapus stok | `DELETE /bahan-baku/{id}` dikirim tanpa autentikasi | `test/api_services_test.dart` |
| Membaca, menambah, mengubah, dan menghapus transaksi | Metode, endpoint, payload, dan respons sukses sesuai kontrak | `test/api_services_test.dart` |
| Jumlah stok nol | Form menampilkan status “Stok habis” | `test/stock_form_test.dart` |

Tes lokal belum memvalidasi alur terhadap perangkat/database produksi ataupun umpan balik stakeholder. Pastikan resep, harga, satuan stok, serta proses pembayaran dikonfirmasi kepada pemilik warteg sebelum rilis.
