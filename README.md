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

Skema dan data awal database ada di `backend\schema.sql`; backend menjalankannya saat startup. Database SQLite runtime dibuat otomatis di `backend\wartegsansan.db`. Set `DATABASE_PATH` untuk memakai lokasi database lain. File `.db` runtime tidak dikumpulkan ke GitHub karena isinya berubah saat aplikasi digunakan; `backend\schema.sql` adalah berkas sumber skema dan data awal yang dapat dibuat ulang. Halaman admin tersedia di `http://10.40.28.94:8000/admin`, dan dokumentasi API/detail endpoint di `http://10.40.28.94:8000/docs`.

Di terminal lain, jalankan Flutter:

```powershell
flutter pub get
flutter test
flutter run
```

Alamat API default adalah `http://10.40.28.94:8000`. Untuk Android Emulator, jalankan `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`; untuk perangkat fisik lain, pastikan perangkat berada di jaringan yang sama dan ganti alamat tersebut dengan IP LAN komputer bila IP berubah. HTTP tanpa TLS dan API tanpa autentikasi hanya untuk demo lokal/UAS; gunakan HTTPS dan kontrol akses sebelum dipakai di jaringan publik.

Tes backend: `.\.venv\Scripts\python.exe -m unittest backend.test_main`. Tes Flutter: `flutter test`.

## Rancangan data dan kontrak API

FastAPI menjalankan [backend/schema.sql](backend/schema.sql) untuk membuat tabel `bahan_baku`, `menu`, `resep`, dan `transaksi`, serta menambahkan data awal Beras dan menu Nasi. Saat startup, backend juga menambahkan kolom status pembayaran untuk database lama tanpa menghapus datanya. Perintah `IF NOT EXISTS` dan `INSERT OR IGNORE` menjaga data runtime yang sudah ada. Stok menggunakan bilangan desimal agar bahan dalam kg/liter dapat dipakai dalam takaran resep; satuan resep harus sama dengan satuan stok. Pemesanan dan pengurangan stok dijalankan dalam satu transaksi SQLite, sehingga pesanan yang melebihi stok ditolak tanpa mengubah stok.

Website admin FastAPI menampilkan ringkasan omzet dan daftar transaksi dari database yang sama dengan aplikasi Flutter. Omzet hanya menjumlahkan transaksi berstatus `lunas`; transaksi `pending` ditampilkan terpisah dan tidak dihitung sebagai omzet. Pesanan pelanggan baru berstatus pending. Operator dapat mengonfirmasi pembayaran tunai/QRIS lewat tombol di halaman admin setelah menerima atau memeriksa pembayaran. Versi ini tidak memverifikasi QRIS otomatis melalui payment gateway.

| Operasi | Endpoint | JSON utama |
| --- | --- | --- |
| Daftar stok | `GET /bahan-baku` | `{ "data": [{ "id": 1, "nama": "Beras", "jumlah": 5, "satuan": "kg" }] }` |
| Tambah stok | `POST /bahan-baku` | `{ "nama": "Beras", "jumlah": 5, "satuan": "kg" }` |
| Ubah stok | `PUT /bahan-baku/{id}` | field bahan baku yang diperbarui |
| Hapus stok | `DELETE /bahan-baku/{id}` | respons sukses, termasuk respons kosong |
| Ringkasan pembayaran | `GET /ringkasan` | jumlah transaksi, jumlah lunas/pending, dan omzet transaksi lunas |
| Website admin | `GET /admin` | halaman ringkasan serta daftar transaksi |
| Daftar menu & porsi tersedia | `GET /menu` | `{ "data": [{ "id": 1, "nama": "Nasi", "harga": 10000, "porsi_tersedia": 0, "bahan": [{ "nama": "Beras", "jumlah_per_porsi": 0.1, "satuan": "kg" }] }] }` |
| Buat pesanan pelanggan | `POST /pesanan` | `{ "menu_id": 1, "jumlah": 1 }`; backend memvalidasi dan mengurangi stok |
| Daftar transaksi | `GET /transaksi` | transaksi termasuk `metode_pembayaran` dan `status_pembayaran` |
| Tambah transaksi | `POST /transaksi` | `{ "nama_menu": "Nasi Ayam", "jumlah": 2, "total_harga": 30000, "tanggal": "2026-12-14", "metode_pembayaran": "qris", "status_pembayaran": "pending", "qris_payload": "payload-qriserver-merchant" }` |
| Konfirmasi pembayaran | `POST /transaksi/{id}/konfirmasi` | mengubah status pembayaran menjadi `lunas` |
| Ubah transaksi | `PUT /transaksi/{id}` | field transaksi yang diperbarui |
| Hapus transaksi | `DELETE /transaksi/{id}` | respons sukses, termasuk respons kosong |

Backend membungkus respons daftar/objek dengan key `data`; respons error menyertakan `detail`. Transaksi memiliki `status_pembayaran` (`lunas` atau `pending`). Pesanan pelanggan dicatat sebagai transaksi tunai pending, lalu operator mengonfirmasi pembayaran melalui website admin atau endpoint konfirmasi. Transaksi pelanggan tetap tidak dapat diubah atau dihapus lewat endpoint transaksi, agar perubahan tidak membuat pencatatan stok tidak sesuai.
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
| Omzet dan pembayaran | Hanya transaksi lunas masuk omzet; transaksi pending tidak dihitung | `backend/test_main.py` |
| Website admin | Halaman ringkasan FastAPI tersaji dari `/admin` | `backend/test_main.py` |
| Konfirmasi pembayaran | Konfirmasi mengubah transaksi pending menjadi lunas | `backend/test_main.py` |
| Membaca daftar bahan | JSON dipetakan ke model tanpa token autentikasi | `test/api_services_test.dart` |
| Menambah dan mengubah stok | Metode, endpoint, dan payload JSON sesuai kontrak | `test/api_services_test.dart` |
| Menghapus stok | `DELETE /bahan-baku/{id}` dikirim tanpa autentikasi | `test/api_services_test.dart` |
| Membaca, menambah, mengubah, dan menghapus transaksi | Metode, endpoint, payload, dan respons sukses sesuai kontrak | `test/api_services_test.dart` |
| Jumlah stok nol | Form menampilkan status “Stok habis” | `test/stock_form_test.dart` |

Tes lokal belum memvalidasi alur terhadap perangkat/database produksi ataupun umpan balik stakeholder. Pastikan resep, harga, satuan stok, serta proses pembayaran dikonfirmasi kepada pemilik warteg sebelum rilis.
