# Basis Data Limielle Nail Art

Project CE613 Database System 2026/2027 — FTEK UKSW, **Kelompok 1**.

Basis data PostgreSQL untuk **Limielle**, usaha jasa nail art milik Ci Dessy. Basis data ini mengelola pelanggan, layanan, booking dengan time slot 30 menit, invoice, pembayaran, voucher referral, royalty card, dan stok. Business rule dijaga langsung di basis data lewat constraint dan trigger.

| Nama | NIM | Peran |
|---|---|---|
| Salomo Putra Glorious Hokoyoku | 622024022 | Team Lead |
| Nabila Puspa Annastasya | 622024008 | Fullstack Developer |
| Grace | 622024010 | Fullstack Developer |

## Laporan

Laporan akhir project (mengikuti template laporan mata kuliah) ada di [`docs/index.md`](docs/index.md). Dokumentasi prototipe web ada di [`docs/aplikasi.md`](docs/aplikasi.md).

## Progress

| Tahap | Isi | Status |
|---|---|---|
| 1. Wawancara & business rule | 61 business rule (semua terkonfirmasi) | ✅ Selesai |
| 2. ERD | 13 entitas, notasi Crow's Foot (draw.io) | ✅ Selesai |
| 3. Tabel | 13 tabel beserta primary key, foreign key, dan constraint | ✅ Selesai |
| 4. Trigger | 18 trigger (15 trigger function) dan 5 function pendukung | ✅ Selesai |
| 5. View | 11 view: slot kosong, jadwal booking, ringkasan invoice, laporan, cek integritas | ✅ Selesai |
| 6. Data dummy | 9 pelanggan, 11 booking, 8 invoice, 10 pembayaran (`04_data_dummy.sql`) | ✅ Selesai |
| 7. Pengujian | 46 uji business rule, semua PASS (`05_uji.sql`) | ✅ Selesai |
| 8. Web app | Prototipe situs booking dan halaman admin (FastAPI), 70 uji otomatis PASS | ✅ Selesai |

## Struktur Repository

```
├── docs/
│   ├── index.md                 laporan akhir (sesuai template)
│   ├── aplikasi.md              dokumentasi prototipe web
│   └── img/                     ERD, dokumentasi, dan tangkapan hasil uji
├── database/
│   ├── 01_skema.sql             13 tabel, PK, FK, constraint
│   ├── 02_fungsi_trigger.sql    18 trigger + 5 function pendukung
│   ├── 03_view.sql              11 view untuk laporan dan slot kosong
│   ├── 04_data_dummy.sql        data contoh untuk mencoba alur
│   ├── 05_uji.sql               46 uji business rule
│   └── gambar/                  tangkapan layar pgAdmin
├── Materi/
│   ├── Company Profile/         link website Limielle
│   ├── Developers Profile/      anggota tim
│   ├── Documents/
│   │   ├── ERD/                 ERD (.drawio dan .png)
│   │   └── Wawancara_Business/  hasil wawancara dan business rule (.docx)
│   └── Dokumentasi/             foto hasil karya Limielle
├── Presentasi/
│   ├── Alur_Status_Booking.drawio
│   ├── PPT_Presentasi_Akhir_Limielle.pptx
│   └── link ppt.txt
└── webapp/                      prototipe web (FastAPI), lihat webapp/README.md
```

## ERD

![ERD Limielle](Materi/Documents/ERD/ERD_Limielle.png)

## Cara Menjalankan

**Lewat pgAdmin 4**

1. Buat database baru bernama `limielle`.
2. Buka **Query Tool** pada database `limielle`.
3. Buka dan jalankan (F5) berurutan: `database/01_skema.sql`, `02_fungsi_trigger.sql`, `03_view.sql`, `04_data_dummy.sql`, lalu `05_uji.sql`.
4. Hasil `05_uji.sql` berupa tabel hasil tiap uji; baris TOTAL harus 46/46 PASS. Uji tidak mengubah data dan boleh dijalankan berulang.

**Lewat psql**

```sh
psql -U postgres -c "CREATE DATABASE limielle;"
cd database
psql -U postgres -d limielle -f 01_skema.sql
psql -U postgres -d limielle -f 02_fungsi_trigger.sql
psql -U postgres -d limielle -f 03_view.sql
psql -U postgres -d limielle -f 04_data_dummy.sql
psql -U postgres -d limielle -f 05_uji.sql
```

Semua objek dibuat di schema `limielle`. Hasilnya di pgAdmin: **Tables (13)**, **Views (11)**, **Trigger Functions (15)**, dan **Functions (5)**. Ada 18 trigger tetapi hanya 15 trigger function karena `fn_larang_hapus()` dipakai bersama oleh 4 trigger larangan hapus. Trigger-nya dapat dilihat di setiap tabel → *Triggers*.

## Contoh Aturan yang Dijaga Trigger

- Booking baru berstatus *Menunggu Konfirmasi* (Limielle tidak memakai DP); status tidak bisa dilompati.
- Booking yang dibatalkan otomatis melepas slot jadwalnya.
- Booking yang *Selesai* otomatis menghasilkan invoice dengan harga kesepakatan.
- Invoice otomatis *Lunas* saat total pembayaran sama dengan tagihan; pembayaran tidak boleh melebihi tagihan.
- Invoice lunas menambah kunjungan royalty card dan memberi voucher 10% kepada pengajak (transaksi > Rp100.000), hanya 1 kali per teman yang diajak.
- Kode referral baru diberikan setelah transaksi pertama pelanggan lunas, dan tidak dapat diubah.
- Kunjungan ke-2, ke-6, dan ke-10 memberi voucher 10% untuk kunjungan berikutnya.
- Data booking, invoice, dan pembayaran tidak boleh dihapus; pembatalan lewat status.

## Web App

Prototipe web ada di folder `webapp/` (situs booking pelanggan dan halaman admin). Cara menjalankannya ada di `webapp/README.md`. Web memakai database terpisah (`limielle_app`), bukan database `limielle` di atas.

Teknologi: PostgreSQL 18, pgAdmin 4, draw.io, Python FastAPI.
