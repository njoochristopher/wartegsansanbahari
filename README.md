# Warteg Sansan Bahari

Aplikasi Flutter untuk Warteg Sansan Bahari. Prioritas pertama adalah pengelolaan stok bahan makanan dan minuman melalui REST API; aplikasi juga menyediakan ringkasan operasional dan pencatatan transaksi.

## Dasar kebutuhan mitra

Wawancara dengan Eka Murni (Koordinator) mengidentifikasi kendala pemantauan stok makanan/minuman dan kebutuhan membeli persediaan ke pasar. Mitra membutuhkan database untuk mengelola stok dan aplikasi pemesanan. Usaha menerima pembayaran tunai dan QRIS, sementara pelanggan membutuhkan proses pemilihan/pemesanan makanan yang lebih mudah.

Prioritas pengerjaan proyek UAS:

1. **Mendesak — aplikasi stok barang:** melihat jumlah persediaan, mengenali stok habis/menipis, dan mencatat tambahan jumlah setelah belanja.
2. **Lanjutan — transaksi dan pemesanan:** menyempurnakan alur pemesanan pelanggan serta pencatatan transaksi tunai/QRIS setelah kebutuhan stok inti terpenuhi.

Proyek ini memprioritaskan inventaris dan memakai REST API sebagai penghubung ke database server. Data stok tetap menggunakan field `id`, `nama`, `jumlah`, dan `satuan`; pencatatan belanja menggunakan endpoint update stok yang sudah ada, sehingga tidak memerlukan perubahan skema database. Batas stok menipis sebesar 5 masih nilai sementara dari implementasi aplikasi, bukan angka yang telah dikonfirmasi mitra, dan perlu disepakati berdasarkan satuan tiap barang.

## Menjalankan dan menguji

```powershell
flutter pub get
flutter test
flutter run
```

Server API yang digunakan aplikasi berjalan pada `http://127.0.0.1:8000`. Untuk Android Emulator, alamat host komputer biasanya `http://10.0.2.2:8000`; untuk perangkat fisik, gunakan alamat IP LAN komputer dan pastikan perangkat dapat mengakses server. Sesuaikan `ApiService.baseUrl` di `lib/services/api_services.dart` jika targetnya bukan Windows/desktop lokal.

## Rancangan data dan kontrak API

Skema berikut merupakan rancangan berdasarkan field yang dipakai aplikasi, bukan migrasi database yang sudah diterapkan pada server. Sesuaikan tipe ID, autentikasi, dan aturan relasi dengan implementasi backend.

```sql
CREATE TABLE bahan_baku (
    id       INTEGER PRIMARY KEY,
    nama     VARCHAR(120) NOT NULL,
    jumlah   INTEGER NOT NULL CHECK (jumlah >= 0),
    satuan   VARCHAR(30) NOT NULL
);

CREATE TABLE transaksi (
    id          INTEGER PRIMARY KEY,
    nama_menu   VARCHAR(120) NOT NULL,
    jumlah      INTEGER NOT NULL CHECK (jumlah > 0),
    total_harga DECIMAL(12, 2) NOT NULL CHECK (total_harga >= 0),
    tanggal     DATE NOT NULL
);
```

| Operasi | Endpoint | JSON utama |
| --- | --- | --- |
| Login | `POST /login` | `{ "email": "pemilik@example.com", "password": "..." }` |
| Daftar stok | `GET /bahan-baku` | `{ "data": [{ "id": 1, "nama": "Beras", "jumlah": 5, "satuan": "kg" }] }` |
| Tambah stok | `POST /bahan-baku` | `{ "nama": "Beras", "jumlah": 5, "satuan": "kg" }` |
| Ubah stok | `PUT /bahan-baku/{id}` | field bahan baku yang diperbarui |
| Hapus stok | `DELETE /bahan-baku/{id}` | respons sukses, termasuk respons kosong |
| Daftar transaksi | `GET /transaksi` | `{ "data": [{ "id": 1, "nama_menu": "Nasi Ayam", "jumlah": 2, "total_harga": 30000, "tanggal": "2026-12-14" }] }` |
| Tambah transaksi | `POST /transaksi` | `{ "nama_menu": "Nasi Ayam", "jumlah": 2, "total_harga": 30000, "tanggal": "2026-12-14" }` |
| Ubah transaksi | `PUT /transaksi/{id}` | field transaksi yang diperbarui |
| Hapus transaksi | `DELETE /transaksi/{id}` | respons sukses, termasuk respons kosong |

Respons daftar dapat menggunakan key `data`, `items`, atau `results`. Jika login mengembalikan token, permintaan data mengirimkannya sebagai `Authorization: Bearer <token>`. JSON transaksi menggunakan `nama_menu`, `jumlah`, `total_harga`, dan `tanggal`.

## Wireframe dan navigasi

```text
+-------------------------+     berhasil login
| LOGIN                   | ------------------------+
| Logo / nama warteg      |                         v
| Email                   |     +---------------------------+
| Password                |     | RINGKASAN OPERASIONAL     |
| [ Masuk ]               |     | stok | stok kritis       |
+-------------------------+     | transaksi | omzet        |
                                +---------------------------+
                                | Ringkasan | Stok | Transaksi |
                                +---------------------------+
                                      |          |
                                      v          v
                                +----------+  +--------------+
                                | Daftar   |  | Daftar       |
                                | bahan    |  | transaksi    |
                                | [+ Tambah]| | [+ Tambah]  |
                                +----+-----+  +------+-------+
                                     v               v
                                Form bahan      Form transaksi
                                tambah/ubah     tambah/ubah
```

Navigasi utama memakai tiga tab bawah: **Ringkasan**, **Stok**, dan **Transaksi**. Login sukses membuka dashboard; tombol keluar meminta konfirmasi lalu kembali ke login. Setiap daftar mendukung refresh, tambah, ubah, dan hapus dengan konfirmasi sebelum penghapusan.

## Pengujian black-box

Pengujian terotomasi memakai widget test dan `MockClient`, sehingga menguji tampilan serta kontrak permintaan tanpa bergantung pada server API sungguhan.

| Skenario | Hasil yang diharapkan | Cara verifikasi |
| --- | --- | --- |
| Membuka aplikasi | Form login, email, password, tombol login tampil | `test/widget_test.dart` |
| Membaca daftar bahan | Token Bearer dikirim dan JSON dipetakan ke model | `test/api_services_test.dart` |
| Login ditolak dengan HTTP 200 | Pesan kegagalan API tetap ditampilkan sebagai error | `test/api_services_test.dart` |
| Menambah dan mengubah stok | Metode, endpoint, payload JSON, dan token sesuai kontrak | `test/api_services_test.dart` |
| Menghapus stok | `DELETE /bahan-baku/{id}` dikirim dengan token | `test/api_services_test.dart` |
| Jumlah stok nol | Form menampilkan status “Stok habis” | `test/stock_form_test.dart` |

Uji alur end-to-end dengan server nyata, pemeriksaan screenshot emulator/perangkat, dan umpan balik stakeholder belum dilakukan. Jangan menganggap rancangan skema atau kontrak di atas sebagai hasil konfirmasi stakeholder; validasikan endpoint dan wireframe bersama pemilik warteg sebelum rilis.
