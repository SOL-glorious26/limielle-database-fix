---
title: Dokumentasi Aplikasi
nav_order: 2
---

## 1. Ringkasan

Aplikasi ini adalah prototipe web untuk basis data Limielle Nail Art. Tujuannya membuktikan bahwa rancangan basis data pada [Laporan Project](index.md) bekerja dalam alur nyata, mulai dari booking oleh pelanggan, konfirmasi oleh Ci Dessy, pembuatan invoice, pembayaran bertahap, sampai voucher dan kode referral. Seluruh aturan bisnis dijaga oleh trigger dan function di PostgreSQL. Aplikasi hanya mengirim perintah ke database dan menampilkan hasil atau pesan penolakannya apa adanya.

### Tech stack

| Komponen | Teknologi |
|---|---|
| Basis data | PostgreSQL 18 (schema `limielle`), dikelola dengan pgAdmin 4 |
| Backend | Python 3.10 atau lebih baru dengan FastAPI dan Uvicorn |
| Akses database | psycopg 3 (`psycopg[binary]`), satu koneksi satu transaksi |
| Tampilan | Template Jinja2 (HTML) dan satu file CSS |
| Konfigurasi | `python-dotenv` (file `.env`) |
| Pengujian | `fastapi.testclient` dengan `httpx` pada database terpisah |

### Arsitektur

```
Browser  --->  FastAPI (app.py)  --->  PostgreSQL (schema limielle)
(HTML)          rute + Jinja2           tabel, view, function, trigger
                tanpa logika bisnis     <- semua aturan bisnis dijaga di sini
```

Setiap aksi dijalankan dalam satu transaksi: commit bila berhasil dan rollback bila database menolak (misalnya `RAISE EXCEPTION` dari trigger), sehingga booking yang gagal tidak meninggalkan data setengah jadi. Pesan dari trigger sudah berbahasa Indonesia dan ditampilkan langsung ke pengguna. Untuk constraint bawaan PostgreSQL, aplikasi menerjemahkannya menjadi pesan yang ramah.

### Fitur

**Situs pelanggan** (`/`)

- Beranda: daftar layanan dan harga, jam buka, serta penjelasan royalty card dan referral.
- `/pesan`: pilih layanan dan tanggal, lalu pilih jam yang masih kosong dan cukup untuk total durasi, isi nama dan nomor WhatsApp, dan opsional kode referral teman. Booking masuk sebagai *Menunggu Konfirmasi*.
- `/cek`: dengan nomor WhatsApp, pelanggan melihat booking, royalty card, kode referral, dan voucher, serta dapat membatalkan booking miliknya.

**Halaman admin** (`/admin`, untuk Ci Dessy)

| Menu | Fungsi |
|---|---|
| Beranda | Ringkasan dan daftar booking yang perlu dikonfirmasi. |
| Jadwal | Melihat time slot per hari, membuka time slot baru, dan memilih slot kosong untuk booking. |
| Booking | Membuat booking, mengonfirmasi, menyelesaikan (invoice otomatis), membatalkan, atau menandai tidak hadir. |
| Invoice | Daftar invoice, invoice walk-in, pencatatan dan pembatalan pembayaran, serta penerapan voucher. |
| Pelanggan | Menambah pelanggan (termasuk kode referral teman) dan melihat detail kartu royalti. |
| Voucher | Melihat voucher dan menandai voucher kedaluwarsa. |
| Layanan | Mengubah harga acuan dan menambah layanan. |
| Stok Barang | Menambah barang dan mencatat mutasi masuk, keluar, atau penyesuaian. |
| Laporan | Pendapatan bulanan dan per metode, layanan terlaris, royalty card, referral, dan pemeriksaan integritas data. |

**Batasan prototipe:** belum ada login. Halaman admin terbuka bagi siapa saja yang dapat mengakses alamat server, dan pelanggan dikenali hanya dari nomor telepon. Jangan menjalankan aplikasi ini di jaringan publik tanpa menambahkan autentikasi.

## 2. Instalasi

Langkah berikut untuk lingkungan pengembangan di Windows (PowerShell). Instalasi cukup dilakukan sekali.

### 2.1 Prasyarat

1. **PostgreSQL 18 dan pgAdmin 4** sudah terpasang. Pastikan service `postgresql-x64-18` berstatus *Running* (buka aplikasi Services). Catat password user `postgres` yang dibuat saat instalasi.
2. **Python 3.10 atau lebih baru.** Cek dengan `python --version`. Bila belum ada, unduh dari python.org dan centang *Add python.exe to PATH* saat instalasi.
3. Folder project (hasil `git clone` atau Download ZIP dari repository) yang berisi folder `Code/database` (skrip SQL) dan `webapp`.

> Catatan: `setup_db.py` membaca skrip SQL dari `Code/database` yang berada di sebelah folder `webapp` (konstanta `SQL_DIR`). Pertahankan struktur folder repository agar skrip ditemukan; bila struktur diubah, sesuaikan `SQL_DIR` di `setup_db.py`.

### 2.2 Memasang library

Buka PowerShell di folder `webapp` (pada File Explorer, ketik `powershell` di address bar lalu Enter), kemudian jalankan:

```powershell
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
```

`requirements.txt` berisi `fastapi`, `uvicorn`, `psycopg[binary]`, `python-multipart`, `python-dotenv`, `jinja2`, dan `httpx`.

### 2.3 Mengatur koneksi database

Salin file contoh dan isi password:

```powershell
copy .env.example .env
notepad .env
```

```ini
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=isi_password_postgres_kamu
DB_NAME=limielle_app
```

Ganti `isi_password_postgres_kamu` dengan password user `postgres` tanpa spasi atau tanda kutip. `DB_NAME` adalah nama database khusus web yang akan dibuat. File `.env` sudah dikecualikan dari Git lewat `.gitignore`, jadi jangan dikirim atau di-commit.

### 2.4 Membuat database dan data awal

```powershell
.venv\Scripts\python setup_db.py
```

Perintah ini membuat database `limielle_app`, menjalankan `01_skema.sql`, `02_fungsi_trigger.sql`, dan `03_view.sql` berurutan, lalu mengisi data awal: 1 pengguna (Ci Dessy), 13 layanan sesuai pricelist, dan time slot 30 menit untuk hari ini sampai 30 hari ke depan. Data pelanggan, booking, dan invoice sengaja dikosongkan agar dibuat lewat web dan setiap trigger benar-benar terpicu.

Bila dijalankan lagi saat schema sudah ada, skrip berhenti dengan pesan peringatan untuk melindungi data. Untuk menghapus semua data dan mengulang dari nol, gunakan `python setup_db.py --reset`.

> Jangan menjalankan `04_data_dummy.sql` pada database web ini. Skrip tersebut hanya untuk database yang dijalankan manual lewat pgAdmin dan akan berhenti sendiri bila schema sudah berisi data.

## 3. Menjalankan Aplikasi

### 3.1 Mode pengembangan

Dari folder `webapp`:

```powershell
.venv\Scripts\uvicorn app:app --reload
```

Server berjalan di `http://127.0.0.1:8000`. Biarkan jendela PowerShell tetap terbuka selama aplikasi dipakai dan tekan `Ctrl+C` untuk menghentikannya. Opsi `--reload` memuat ulang server otomatis saat kode berubah.

| Alamat | Halaman |
|---|---|
| `http://localhost:8000/` | Situs pelanggan |
| `http://localhost:8000/admin` | Halaman admin Ci Dessy |

Untuk menyalakan kembali di lain waktu, cukup buka PowerShell di folder `webapp` dan jalankan perintah `uvicorn` di atas. Pastikan service PostgreSQL berstatus *Running*.

### 3.2 Menjalankan uji otomatis

```powershell
.venv\Scripts\python test_app.py
```

Skrip ini membuat ulang database terpisah `limielle_app_test`, menjalankan alur lengkap lewat `TestClient` (booking, konfirmasi, invoice, pembayaran, voucher, stok, laporan, dan banyak skenario penolakan), dan mencetak `PASS` atau `FAIL` per uji. Database aplikasi (`DB_NAME`) tidak disentuh. Hasil yang diharapkan adalah 70 baris `PASS` dan penutup `SEMUA LULUS`.

### 3.3 Mode production

Aplikasi ini masih prototipe dan belum disiapkan untuk production karena belum memiliki autentikasi. Bila ingin dijalankan di server, minimal lakukan hal berikut sebelum membuka akses ke pengguna:

1. Tambahkan login untuk rute admin (lihat pengembangan lanjutan pada laporan).
2. Jalankan tanpa `--reload` dan atur host/port, misalnya `uvicorn app:app --host 0.0.0.0 --port 8000`, di belakang reverse proxy yang memakai HTTPS.
3. Gunakan user database khusus dengan hak terbatas, bukan `postgres`, dan simpan kredensial hanya di `.env` server.
4. Jadwalkan `SELECT tandai_voucher_kedaluwarsa();` secara berkala dan buat cadangan database secara rutin.

## 4. Panduan Penggunaan

### 4.1 Pelanggan membuat booking

1. Buka `http://localhost:8000` lalu klik **Booking sekarang** (atau buka `/pesan`).
2. Centang satu atau lebih layanan dan pilih tanggal (hanya 30 hari ke depan yang sudah punya time slot), lalu klik **Lihat jam tersedia**. Ringkasan menampilkan total durasi dan estimasi harga. Jam yang sudah terpakai booking lain tidak muncul.
3. Pilih jam mulai, isi nama dan nomor WhatsApp. Isi kode referral teman bila ada (hanya berlaku untuk pelanggan baru, dan kode hanya dimiliki pelanggan yang sudah pernah transaksi lunas).
4. Klik **Kirim booking**. Booking tersimpan berstatus *Menunggu Konfirmasi* dan pelanggan dialihkan ke halaman **Cek booking**.

Pelanggan lama dikenali dari nomor teleponnya sehingga tidak dibuat ganda. Pada halaman **Cek booking** (`/cek`), pelanggan melihat booking, royalty card, kode referral (tertulis *Belum ada* sebelum transaksi pertama lunas), dan voucher, serta dapat membatalkan booking sendiri (slot dilepas otomatis).

### 4.2 Ci Dessy mengelola booking sampai lunas

1. Buka `/admin`. Pada bagian **Perlu dikonfirmasi**, klik **Konfirmasi** pada booking baru (status menjadi *Terkonfirmasi*).
2. Setelah layanan dikerjakan, buka booking tersebut dan klik **Selesai & buat invoice**. Invoice dibuat otomatis oleh trigger dengan rincian layanan dan harga kesepakatan.
3. Pada halaman invoice, isi bagian **Catat pembayaran** (jumlah dan metode). Satu invoice boleh dibayar beberapa kali. Pembayaran yang melebihi tagihan ditolak. Pembayaran yang salah input dibatalkan lewat tombol **Batalkan**, bukan dihapus.
4. Ketika total pembayaran sama dengan tagihan, invoice berubah menjadi *Lunas*, kunjungan royalty card bertambah, kode referral diberikan pada transaksi lunas pertama pelanggan, dan voucher hadiah diterbitkan bila syaratnya terpenuhi (kunjungan ke-2, ke-6, ke-10, atau teman yang diajak belanja lebih dari Rp100.000 untuk pertama kali).
5. Bila pelanggan tidak datang, ubah status booking menjadi **Tidak hadir** (tidak ada invoice yang dibuat). Bila dibatalkan, slot dilepas.

### 4.3 Invoice walk-in dan voucher

1. Pada menu **Invoice**, klik **+ Invoice walk-in**, pilih pelanggan, centang layanan, lalu atur harga kesepakatan dan jumlah.
2. Pada invoice yang belum lunas, pilih voucher milik pelanggan di kotak **Voucher** lalu klik **Terapkan**. Potongan 10% otomatis mengurangi total tagihan dan voucher menjadi *Terpakai*. Voucher kedaluwarsa, sudah terpakai, atau milik pelanggan lain akan ditolak.

### 4.4 Jadwal, pelanggan, layanan, stok, dan laporan

- **Jadwal:** lihat slot per hari dan klik slot kosong untuk membuat booking di jam tersebut. Bagian **Buka jadwal** membuat time slot baru untuk rentang tanggal tertentu (slot yang sudah ada tidak digandakan).
- **Pelanggan:** tambah pelanggan baru dan lihat detail kartu royalti serta siapa yang mengajak.
- **Layanan:** ubah harga acuan; harga baru langsung dipakai pada situs pelanggan.
- **Stok Barang:** tambah barang dan catat mutasi. Mutasi keluar yang melebihi stok ditolak.
- **Laporan:** pendapatan bulanan, pendapatan per metode, layanan terlaris, royalty card, referral, dan **Pemeriksaan integritas** yang harus menampilkan *Semua data konsisten*.

### 4.5 Memeriksa database di pgAdmin 4

Setelah mencoba aplikasi, buktikan bahwa data benar-benar tersimpan di database:

1. Di pgAdmin, buka **Servers > PostgreSQL 18 > Databases > limielle_app > Schemas > limielle**. Terlihat Tables (13), Views (11), Functions (5), dan Trigger Functions (15).
2. Klik kanan tabel (misalnya `pelanggan`) lalu **View/Edit Data > All Rows**, atau buka **Tools > Query Tool** dan jalankan:

```sql
SET search_path TO limielle;
SELECT * FROM v_invoice_ringkas;
SELECT * FROM v_royalty_card;
SELECT * FROM v_cek_integritas;   -- harus kosong
```

### 4.6 Mengatasi masalah umum

| Masalah | Penyebab dan solusi |
|---|---|
| `password authentication failed` saat `setup_db.py` | Password di `.env` salah. Isi dengan password user `postgres` Anda. |
| `connection refused` | Service PostgreSQL belum berjalan. Nyalakan `postgresql-x64-18` di Services. |
| Pesan schema `limielle` sudah ada | Normal; melindungi data. Gunakan `python setup_db.py --reset` bila ingin mengulang dari nol (menghapus semua data). |
| Jam yang dipilih tidak muncul | Tanggal di luar rentang time slot atau slot sudah terisi. Buka jadwal baru lewat menu **Jadwal** di admin. |
