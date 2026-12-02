# Limielle — Prototipe Web App

Prototipe web untuk database Limielle (FastAPI + PostgreSQL). Semua aturan bisnis dijaga trigger di database; aplikasi hanya menampilkan hasil dan pesan errornya.

**Situs pelanggan** (`/`)
- Beranda: layanan & harga, jam buka, royalty card & referral.
- `/pesan`: pilih layanan + tanggal, lalu pilih jam yang masih kosong (cukup untuk total durasi), isi nama & nomor WhatsApp. Booking masuk sebagai *Menunggu Konfirmasi*.
- `/cek`: dengan nomor WhatsApp, lihat booking, royalty card, kode referral, voucher, dan batalkan booking.

**Admin** (`/admin`): Beranda, Jadwal (time slot), Booking, Invoice (booking & walk-in, pembayaran, voucher), Pelanggan, Voucher, Layanan, Stok Barang, Laporan.

Prototipe: belum ada login. Pelanggan dikenali dari nomor telepon saja, dan halaman admin terbuka untuk siapa pun.

## Menjalankan (Windows, dari folder `webapp`)

```
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
copy .env.example .env          # lalu isi DB_PASSWORD
.venv\Scripts\python setup_db.py
.venv\Scripts\uvicorn app:app --reload
```

Buka http://localhost:8000

- `setup_db.py` membuat database `DB_NAME` (default `limielle_app`), menjalankan `database/01_skema.sql`, `02_fungsi_trigger.sql`, `03_view.sql`, lalu mengisi 1 pengguna (Ci Dessy), 13 layanan, dan time slot 30 hari ke depan.
- `setup_db.py --reset` **menghapus semua data** lalu membuat ulang dari nol.
- `python test_app.py` menguji alur lengkap di database terpisah `limielle_app_test`.

File `.env` berisi password dan tidak ikut ke Git.
