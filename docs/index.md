---
title: Laporan Project
nav_order: 1
---

**Kelompok:** Kelompok 1  
**Organisasi/Bisnis:** Limielle Nail Art (usaha jasa nail art milik Ci Dessy)  

## Anggota Kelompok

| Nama | NIM |
|---|---|
| Salomo Putra Glorious Hokoyoku | 622024022 |
| Nabila Puspa Annastasya | 622024008 |
| Grace | 622024010 |

---

## 1. Pendahuluan

### 1.1 Latar Belakang

Limielle adalah usaha jasa nail art milik Ci Dessy yang menawarkan layanan manicure, pedicure, extension, dan berbagai tingkat nail art. Usaha ini sudah berjalan, tetapi seluruh prosesnya dikerjakan secara manual. Pelanggan membuat janji lewat WhatsApp, waktu pengerjaan disepakati lewat percakapan, harga dinegosiasikan sesuai desain, dan transaksi berjalan tanpa nota. Ci Dessy berperan sebagai pemilik sekaligus satu-satunya pelaksana layanan, sehingga belum ada karyawan maupun pembedaan akun.

Limielle juga memiliki dua program untuk menjaga pelanggan, yaitu kartu royalti (royalty card) yang mencatat jumlah kunjungan dan kode referral untuk mengajak teman. Kedua program ini dihitung dan dicatat secara manual sehingga rawan terlewat dan sulit ditelusuri. Pembayaran pun belum tercatat dalam sistem, padahal semua metode pembayaran diterima dan satu tagihan dapat dibayar lebih dari sekali.

Kondisi tersebut membuat jadwal berpotensi bentrok, pembayaran tidak dapat dilacak, dan hadiah loyalitas bergantung pada ingatan pemilik. Karena itu dibutuhkan basis data yang menyimpan data pelanggan, layanan, jadwal, transaksi, voucher, dan kunjungan secara terstruktur serta menjaga aturan usaha secara otomatis. Basis data ini kemudian dipakai oleh prototipe web yang dijelaskan pada [Dokumentasi Aplikasi](aplikasi.md).

### 1.2 Rumusan Masalah

1. Bagaimana merancang basis data yang dapat mencatat pelanggan, layanan, booking, invoice, pembayaran, voucher, royalty card, referral, dan stok milik Limielle?
2. Bagaimana mengatur jadwal berbasis time slot agar satu booking dapat memuat beberapa layanan dan tidak ada dua booking yang menempati waktu yang sama?
3. Bagaimana mengalirkan data dari booking sampai pembayaran, yaitu invoice dibuat otomatis, dapat dibayar bertahap, dan berstatus Lunas secara otomatis, padahal Limielle tidak menerima DP?
4. Bagaimana menjalankan program royalty card, voucher, dan referral secara otomatis sesuai aturan yang disepakati dengan pemilik?
5. Bagaimana memastikan aturan usaha benar-benar dijaga oleh basis data dan dapat dibuktikan lewat pengujian?

### 1.3 Tujuan

1. Menghasilkan rancangan basis data relasional (ERD dan skema) yang bersumber dari wawancara dengan Ci Dessy.
2. Mengimplementasikan rancangan tersebut di PostgreSQL lengkap dengan constraint, function, trigger, dan view.
3. Mengubah aturan usaha menjadi business rule yang spesifik dan dapat diuji, lalu menguji setiap aturan dengan skenario berhasil maupun skenario penolakan.
4. Menyediakan data contoh dan prototipe web yang menunjukkan basis data bekerja dalam alur nyata (booking, konfirmasi, invoice, pembayaran, voucher).

### 1.4 Scope

**Termasuk dalam project:**

- Basis data PostgreSQL dalam schema `limielle` (13 tabel, 18 trigger, 5 function pendukung, 11 view).
- Pencatatan pelanggan, layanan dan harga acuan, booking dengan banyak layanan, time slot 30 menit, invoice (booking dan walk-in), pembayaran bertahap, voucher, royalty card, kode referral, serta stok barang (prioritas rendah).
- Alur booking tanpa DP: booking baru berstatus *Menunggu Konfirmasi* dan dikonfirmasi oleh Ci Dessy.
- Data contoh fiktif dan 46 uji SQL otomatis untuk business rule.
- Prototipe web (situs booking pelanggan dan halaman admin) sebagai bukti basis data bekerja.

**Tidak termasuk dalam project:**

- Penerimaan DP atau pembayaran online (payment gateway). Limielle tidak menerima DP.
- Login dan pembedaan peran pengguna. Saat ini hanya ada satu pengguna, yaitu Ci Dessy.
- Penyimpanan katalog desain dan portofolio di basis data (kebutuhan website informasi, belum dimodelkan sebagai tabel).
- Pencegahan satu orang yang mendaftar dengan dua nomor telepon (diperiksa langsung oleh pemilik saat transaksi).
- Notifikasi otomatis (misalnya WhatsApp), aplikasi mobile, dan penjadwal otomatis untuk menandai voucher kedaluwarsa.

## 2. Pengumpulan Data

Data dikumpulkan lewat wawancara langsung dengan Ci Dessy sebagai pemilik sekaligus pelaksana layanan. Catatan ditulis secara real-time saat percakapan, lalu dirapikan menjadi dokumen *Hasil Wawancara dan Business Rule*. Bagian yang belum jelas ditandai *Perlu Konfirmasi* dan ditanyakan ulang pada wawancara lanjutan, sehingga seluruh business rule akhirnya berstatus *Terkonfirmasi*.

**Waktu dan tempat wawancara:** wawancara awal dilakukan pada 1 Oktober 2026, dan wawancara lanjutan untuk mengonfirmasi bagian yang belum jelas dilakukan sekitar 12 November 2026. Keduanya dilakukan langsung dengan Ci Dessy di kediamannya, yang sekaligus menjadi tempat usaha Limielle Nail Art. Grace, yang mengenal Ci Dessy secara dekat, menjadi penghubung kelompok dengan narasumber.

**Alur proses saat ini (as-is).** Pelanggan mengenal Limielle dari iklan atau karena sudah kenal dengan Ci Dessy, lalu membuat janji lewat WhatsApp untuk menentukan waktu. Pelanggan menyampaikan desain yang diinginkan, Ci Dessy menilai apakah bisa dikerjakan, lalu harga dinegosiasikan. Lokasi dibagikan lewat WhatsApp, pelanggan datang pada waktu yang disepakati, dan nail art dikerjakan. Setelah itu pelanggan mendapat kartu royalti, serta kode referral bila mengajak orang lain. Nota tidak dibuat karena belum ada sistem.

**Temuan utama:**

1. Booking, penjadwalan, pembayaran, dan program loyalitas semuanya manual lewat WhatsApp. Format booking sudah ada, tetapi pengisiannya manual.
2. Harga di daftar harga hanya harga acuan. Harga akhir dinegosiasikan, sehingga harga kesepakatan harus disimpan terpisah.
3. Satu booking dapat berisi lebih dari satu layanan dan memakai time slot yang lama pengerjaannya ditentukan pihak usaha. Booking tidak wajib: pelanggan boleh datang langsung (walk-in) bila jadwal kosong.
4. Kartu royalti memiliki penghargaan pada kunjungan ke-2, ke-6, dan ke-10. Kode referral membuat pengajak mendapat voucher 10% bila transaksi teman melebihi nilai tertentu.
5. Semua metode pembayaran diterima. Belum ada pembedaan akun dan belum ada target pendapatan. Stok belum krusial.
6. Narasumber menekankan bahwa data di sistem harus selalu sama dengan kondisi sebenarnya, misalnya stok online harus sama dengan stok di tempat usaha.

**Hasil wawancara lanjutan.** Pada wawancara awal booking online disebut wajib DP. Pada wawancara lanjutan Ci Dessy menegaskan bahwa Limielle tidak menerima DP, sehingga semua hal yang berkaitan dengan DP dihapus dari rancangan dan digantikan oleh konfirmasi booking oleh pemilik. Setelah itu, bentuk hadiah royalty card (voucher 10% pada kunjungan ke-2, ke-6, dan ke-10, tanpa penghargaan setelah ke-10), masa berlaku voucher selama 1 tahun, dan pemberian kode referral setelah transaksi pertama lunas ditanyakan langsung kepada Ci Dessy dan dikonfirmasi olehnya, lalu dicatat sebagai *Terkonfirmasi* pada business rule versi 1.1.

**Dokumentasi.**

![Dokumentasi usaha Limielle 1](img/dokumentasi-1.jpeg)
![Dokumentasi usaha Limielle 2](img/dokumentasi-2.jpeg)

*Gambar 2.1 dan 2.2. Contoh hasil karya nail art Limielle yang dikumpulkan sebagai dokumentasi usaha. Catatan wawancara lengkap tersedia di [`Materi/Documents/Wawancara_Business/`](https://github.com/SOL-glorious26/limielle-database-fix/tree/main/Materi/Documents/Wawancara_Business).*

## 3. Perancangan

### 3.1 Business Rule

Hasil wawancara dirumuskan menjadi 61 business rule yang dikelompokkan berdasarkan topik dan diberi kode `BR-<topik>-<nomor>`. Kolom *Implikasi ke Database* menjelaskan bagaimana tiap aturan diterapkan. Beberapa aturan tidak dapat dipaksakan oleh basis data (misalnya isi website atau penilaian desain oleh pemilik) dan ditandai sebagai proses di luar database. Pengujian aturan yang berupa constraint atau trigger ada di [bagian 4.4](#44-pengujian).

#### Layanan dan Katalog

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-LAY-01 | Setiap layanan memiliki nama, deskripsi, harga acuan, dan perkiraan lama pengerjaan. | Tabel `layanan`: `nama_layanan` UNIQUE NOT NULL, `harga_acuan` CHECK >= 0, `durasi_estimasi` CHECK > 0 (menit). Durasi dipakai `pesan_slot` untuk menghitung jumlah time slot. |
| BR-LAY-02 | Website menampilkan lokasi, kontak, daftar harga, katalog desain, dan portofolio. | Di luar database untuk lokasi, katalog, dan portofolio. Daftar layanan dan harga tampil di beranda web dari tabel `layanan`. |
| BR-LAY-03 | Harga di daftar harga hanya harga acuan; harga akhir boleh berbeda sesuai kesepakatan. | Harga acuan di `layanan.harga_acuan` dipisah dari `detail_booking.harga_kesepakatan` dan `detail_invoice.harga`. |
| BR-LAY-04 | Pelanggan boleh meminta desain sendiri dan pemilik menilai apakah bisa dikerjakan. | Proses bisnis di luar database (dibicarakan lewat WhatsApp). Hasilnya tercermin di harga kesepakatan. |

#### Pelanggan

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-PEL-01 | Setiap pelanggan memiliki ID unik, nama, dan nomor telepon. | `pelanggan.id_pelanggan` PRIMARY KEY (identity), `nama` NOT NULL, `no_telepon` NOT NULL dengan CHECK `^[0-9+]{8,20}$`. |
| BR-PEL-02 | Satu pelanggan boleh melakukan banyak booking dan transaksi. | Foreign key `booking.id_pelanggan` dan `invoice.id_pelanggan` (relasi 1:N). |
| BR-PEL-03 | Pelanggan walk-in tetap dicatat sebagai pelanggan. | `buat_invoice_walkin()` membuat invoice tanpa booking untuk pelanggan yang tetap ada di tabel `pelanggan`, sehingga kunjungannya masuk royalty card. |
| BR-PEL-04 | Satu nomor telepon hanya boleh dimiliki satu pelanggan. | UNIQUE constraint `pelanggan_no_telepon_key`. |

#### Booking dan Penjadwalan

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-BOK-01 | Booking tidak wajib; pelanggan boleh walk-in jika jadwal kosong. | `invoice.id_booking` boleh NULL (NULL berarti walk-in). Invoice walk-in dibuat lewat `buat_invoice_walkin()`. |
| BR-BOK-02 | Setiap booking mencatat pelanggan, waktu pemesanan, layanan, dan biaya yang disepakati. | `booking(id_pelanggan, waktu_pemesanan)` dan `detail_booking.harga_kesepakatan`. `pesan_slot` menolak booking yang belum punya layanan. |
| BR-BOK-03 | Satu booking boleh berisi lebih dari satu layanan. | Tabel `detail_booking` dengan PRIMARY KEY gabungan `(id_booking, id_layanan)` (relasi M:N). |
| BR-BOK-04 | Jadwal memakai time slot; total waktu adalah gabungan durasi semua layanan. | `time_slot` 30 menit dibuat `buat_time_slot()` (Senin sampai Jumat 10.00-20.00, Sabtu dan Minggu 10.00-21.00). `pesan_slot()` memesan CEIL(total durasi / 30) slot berurutan dan menolak yang melewati jam tutup. |
| BR-BOK-05 | Slot yang terisi tidak bisa dipesan orang lain; slot kosong tetap bisa dipesan. | `time_slot.id_booking` NULL berarti kosong. UNIQUE `(tanggal, jam_mulai)`, EXCLUDE gist mencegah slot tumpang tindih, `pesan_slot()` memeriksa slot kosong, dan trigger `trg_slot_tidak_direbut` menolak perebutan slot. |
| BR-BOK-06 | Sistem hanya menampilkan time slot yang masih tersedia. | View `v_slot_kosong` (slot tanpa booking dan belum lewat). `pesan_slot()` menolak jadwal yang lebih awal dari `waktu_pemesanan`. |
| BR-BOK-07 | Booking berstatus Menunggu Konfirmasi, Terkonfirmasi, Selesai, Dibatalkan, atau Tidak Hadir. | CHECK pada `booking.status` dengan default `Menunggu Konfirmasi`. |
| BR-BOK-08 | Booking lewat WhatsApp tetap diterima selama masa transisi. | `booking.kanal_booking` CHECK `('Online','WhatsApp')`. |

#### Konfirmasi Booking (Tanpa DP)

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-KNF-01 | Limielle tidak menerima DP. | Tidak ada kolom atau tabel DP di skema; seluruh biaya ada di `invoice` dan `pembayaran`. |
| BR-KNF-02 | Booking baru berstatus Menunggu Konfirmasi dan pasti setelah dikonfirmasi pemilik. | Default `booking.status = 'Menunggu Konfirmasi'`; perubahan status diatur trigger `trg_booking_status`. |
| BR-KNF-03 | Menunggu Konfirmasi hanya menjadi Terkonfirmasi atau Dibatalkan; Terkonfirmasi hanya menjadi Selesai, Dibatalkan, atau Tidak Hadir. | `trg_booking_status` (`fn_booking_status`) memeriksa transisi dan menjalankan RAISE EXCEPTION bila tidak sah. |
| BR-KNF-04 | Booking dibatalkan melepas time slot. | `fn_booking_status`: saat status menjadi Dibatalkan, `UPDATE time_slot SET id_booking = NULL`. |
| BR-KNF-05 | Pelanggan yang tidak datang ditandai Tidak Hadir. | Status `Tidak Hadir` hanya dapat dicapai dari Terkonfirmasi; slot tetap tercatat dan tidak ada invoice yang dibuat. |
| BR-KNF-06 | Seluruh pembayaran dilakukan lewat invoice saat atau setelah layanan selesai. | `fn_booking_status` membuat invoice dan `detail_invoice` otomatis saat booking menjadi Selesai. |

#### Invoice dan Transaksi Walk-in

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-INV-01 | Proses booking dan invoice berdiri sendiri. | `invoice.id_booking` UNIQUE dan nullable, sehingga invoice dapat ada tanpa booking. |
| BR-INV-02 | Invoice booking dibuat otomatis dari data booking. | `fn_booking_status` menyalin layanan dan `harga_kesepakatan` ke `detail_invoice` saat booking Selesai. |
| BR-INV-03 | Invoice walk-in dibuat langsung tanpa booking. | Function `buat_invoice_walkin(pelanggan, tanggal, layanan[], harga[], jumlah[])`. |
| BR-INV-04 | Invoice memiliki nomor unik, tanggal, pelanggan, daftar layanan, harga, potongan voucher, dan total. | `invoice.no_invoice` PRIMARY KEY berformat `INV-YYYYMM-0001` (sequence `seq_invoice`). `trg_invoice_hitung` menghitung `potongan_voucher` dan `total_tagihan`. |
| BR-INV-05 | Invoice memakai harga kesepakatan, bukan harga acuan. | `detail_invoice.harga` diisi dari `detail_booking.harga_kesepakatan`. |
| BR-INV-06 | Satu invoice dimiliki satu pelanggan. | `invoice.id_pelanggan` NOT NULL REFERENCES `pelanggan`. |

#### Pembayaran

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-BYR-01 | Semua metode pembayaran diterima. | CHECK `metode_pembayaran IN ('Tunai','Transfer Bank','QRIS','E-Wallet','Lainnya')`. |
| BR-BYR-02 | Setiap pembayaran mencatat tanggal, jumlah, metode, dan invoice. | `pembayaran(tanggal_bayar, jumlah_bayar CHECK > 0, metode_pembayaran, no_invoice NOT NULL FK)`. |
| BR-BYR-03 | Satu invoice boleh dibayar lebih dari sekali. | Relasi 1:N `pembayaran` ke `invoice` tanpa UNIQUE pada `no_invoice`. |
| BR-BYR-04 | Invoice Lunas ketika total pembayaran sama dengan total tagihan. | `trg_pembayaran_cek` menolak total pembayaran yang melebihi tagihan, `trg_pembayaran_lunas` mengubah status menjadi Lunas otomatis, dan `fn_invoice_lunas` membuat status Lunas final. |

#### Voucher

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-VOU-01 | Voucher diperoleh pelanggan, salah satunya lewat referral. | Voucher terbit otomatis oleh `fn_invoice_lunas`: kode `REF-<no_invoice>` untuk referral dan `LOY-<no_invoice>` untuk royalty card. |
| BR-VOU-02 | Pelanggan dapat melihat voucher miliknya secara digital. | View `v_voucher_pelanggan` dan halaman `/cek` pada web. |
| BR-VOU-03 | Voucher diterapkan pemilik pada invoice dan memotong total tagihan. | `invoice.kode_voucher`; `trg_invoice_hitung` menghitung potongan (subtotal x persen, dibulatkan); `trg_invoice_pakai_voucher` mengubah status voucher menjadi Terpakai. |
| BR-VOU-04 | Voucher memiliki kode, pemilik, nilai potongan, tanggal berlaku, dan status; berlaku 1 tahun. | Tabel `voucher`: `kode_voucher` PK, `id_pelanggan` FK, `nilai_potongan` CHECK (0, 100], `dibuat_pada`, `berlaku_sampai` (default 1 tahun), `status` CHECK. `trg_invoice_hitung` menolak voucher milik pelanggan lain. |
| BR-VOU-05 | Satu voucher hanya dapat dipakai satu kali. | `invoice.kode_voucher` UNIQUE dan status berubah menjadi Terpakai. |
| BR-VOU-06 | Voucher Terpakai atau Kedaluwarsa tidak dapat dipakai lagi. | `trg_invoice_hitung` menolak status selain Tersedia dan tanggal invoice yang melewati `berlaku_sampai`. `tandai_voucher_kedaluwarsa()` menandai voucher yang lewat masa berlaku. |
| BR-VOU-07 | Satu invoice hanya boleh memakai satu voucher. | `invoice.kode_voucher` hanya satu kolom (maksimal satu voucher per invoice). |

#### Kartu Royalti

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-LOY-01 | Pelanggan mendapat kartu royalti fisik dan digital. | Tabel `royalty_card` 1:1 dengan `pelanggan` (`id_pelanggan` UNIQUE), dibuat otomatis oleh `trg_pelanggan_buat_kartu`. Kartu fisik hanya cetakan dari data yang sama. |
| BR-LOY-02 | Kartu mencatat jumlah kunjungan; satu kunjungan dihitung saat transaksi lunas. | `fn_invoice_lunas` menambah `jumlah_kunjungan` 1 saat invoice menjadi Lunas (walk-in juga dihitung). |
| BR-LOY-03 | Penghargaan pada kunjungan ke-2, ke-6, dan ke-10 berupa voucher 10% yang berlaku 1 tahun. | `fn_invoice_lunas` menerbitkan voucher `LOY-<no_invoice>` bila `jumlah_kunjungan IN (2, 6, 10)`. |
| BR-LOY-04 | Kartu fisik dan digital menunjukkan jumlah kunjungan yang sama. | Satu sumber data `royalty_card.jumlah_kunjungan`. View `v_cek_integritas` membandingkannya dengan jumlah invoice Lunas. |
| BR-LOY-05 | Setelah kunjungan ke-10 tidak ada penghargaan, tetapi kunjungan tetap dicatat. | Kondisi `IN (2, 6, 10)` pada `fn_invoice_lunas`; jumlah kunjungan terus bertambah. View `v_royalty_card` menampilkan posisi penghargaan. |

#### Kode Referral

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-REF-01 | Pelanggan mendapat kode referral unik setelah invoice pertamanya lunas. | `pelanggan.kode_referral` UNIQUE, dibuat `fn_invoice_lunas` (format `LIM` + ID 4 digit). `trg_pelanggan_kode_referral` menolak kode pada pelanggan baru atau pelanggan yang belum pernah lunas. |
| BR-REF-02 | Pengajak mendapat satu voucher per teman, yaitu saat transaksi pertama teman yang memenuhi syarat. | `fn_invoice_lunas` menerbitkan `REF-<no_invoice>` hanya bila belum ada voucher referral dari invoice teman tersebut. `voucher.no_invoice_pemicu` UNIQUE. |
| BR-REF-03 | Transaksi teman harus lebih dari 100 (diartikan Rp100.000) agar pengajak mendapat voucher 10%. | Kondisi `total_tagihan > 100000` pada `fn_invoice_lunas`; `nilai_potongan` voucher bernilai 10. |
| BR-REF-04 | Sistem mencatat siapa yang mengajak dan siapa yang diajak. | Relasi rekursif `pelanggan.id_pengajak` REFERENCES `pelanggan`; ditampilkan oleh view `v_referral`. |
| BR-REF-05 | Pelanggan tidak dapat memakai kode miliknya sendiri. | CHECK `ck_pelanggan_tidak_mengajak_diri` (`id_pengajak <> id_pelanggan`). |
| BR-REF-06 | Seorang teman hanya terhubung dengan satu pengajak. | `id_pengajak` hanya satu kolom, dikunci oleh `trg_pelanggan_kunci_pengajak` setelah terisi. |
| BR-REF-07 | Kode hanya dapat dipakai bila pemiliknya sudah punya kode; kode yang diberikan tidak dapat diubah. | `trg_pelanggan_kode_referral`: pengajak harus sudah punya `kode_referral` dan kode lama tidak boleh diubah. |
| BR-REF-08 | Sistem tidak mengenali satu orang dengan dua nomor telepon; pemilik memeriksa langsung. | Tidak dicegah oleh database (keputusan bersama pemilik); hanya nomor yang sama yang dicegah oleh BR-PEL-04. |

#### Stok Nail Art

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-STK-01 | Pencatatan stok berprioritas rendah. | Tabel `barang` dan `mutasi_stok` berdiri sendiri, tidak terhubung ke tabel transaksi, dan dikerjakan paling akhir. |
| BR-STK-02 | Jumlah stok di sistem harus sama dengan barang sebenarnya. | `barang.jumlah_stok` CHECK >= 0 (stok tidak boleh minus), dihitung `trg_mutasi_stok`. View `v_stok_barang` memeriksa selisih stok dan hasil mutasi (harus 0). |
| BR-STK-03 | Setiap perubahan stok dicatat dengan tanggal dan jumlah. | `mutasi_stok(tanggal, jenis CHECK ('Masuk','Keluar','Penyesuaian'), jumlah)` dengan CHECK `ck_mutasi_jumlah`. |

#### Pengguna dan Hak Akses

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-AKS-01 | Saat ini sistem dipakai satu pengguna, yaitu Ci Dessy. | Tabel `pengguna`; `booking.id_pengguna` dan `invoice.id_pengguna` NOT NULL FK. |
| BR-AKS-02 | Pelanggan dapat melihat data miliknya (booking, voucher, kartu royalti). | Diterapkan di aplikasi: halaman `/cek` membaca `v_jadwal_booking`, `v_voucher_pelanggan`, dan `v_royalty_card` berdasarkan nomor telepon. |
| BR-AKS-03 | Struktur disiapkan agar peran karyawan dapat ditambahkan kelak. | Pencatat dipisah menjadi tabel `pengguna` yang direferensikan lewat FK, sehingga kolom peran dapat ditambahkan tanpa mengubah tabel lain. |

#### Integritas Data

| No. | Business Rule | Implikasi ke Database |
|-----|---------------|-----------------------|
| BR-DAT-01 | Data di sistem wajib sama dengan kondisi sebenarnya. | View `v_cek_integritas` memeriksa stok, kunjungan royalty card, dan invoice Lunas; trigger menjaga konsistensi saat data berubah. Hasil yang benar adalah view kosong. |
| BR-DAT-02 | Booking, invoice, dan pembayaran tidak dihapus permanen; pembatalan lewat status. | Trigger `trg_larang_hapus_*` pada `booking`, `invoice`, `pembayaran`, dan `mutasi_stok` memakai `fn_larang_hapus()`. |
| BR-DAT-03 | Data penting mencatat waktu dibuat. | Kolom `booking.waktu_pemesanan`, `invoice.dibuat_pada`, `voucher.dibuat_pada`, dan `pembayaran.tanggal_bayar`. |

### 3.2 Skema Database

#### Entity Relationship Diagram

ERD dibuat dengan notasi crow's foot di draw.io (file sumber `ERD_Limielle.drawio` ada di repository). Pembagian pengerjaan ERD mengikuti topik business rule: Nabila (bagian 1 dan 3), Salomo (bagian 2 dan 5), dan Grace (bagian 4 dan 6), kemudian digabung menjadi satu diagram.

![ERD Basis Data Limielle Nail Art](img/ERD_Limielle.png)

#### Penjelasan Skema

Basis data terdiri dari 13 tabel dalam schema `limielle`, dikelompokkan menurut fungsinya:

| Kelompok | Tabel | Penjelasan |
|---|---|---|
| Pelanggan dan loyalitas | `pelanggan`, `royalty_card`, `voucher` | `pelanggan` memiliki relasi rekursif lewat `id_pengajak` untuk referral dan relasi 1:1 dengan `royalty_card`. `voucher` dimiliki pelanggan dan dapat dipicu oleh sebuah invoice lewat `no_invoice_pemicu` (UNIQUE). |
| Layanan dan booking | `layanan`, `booking`, `detail_booking`, `time_slot` | `detail_booking` adalah composite entity untuk relasi M:N booking dan layanan, menyimpan `harga_kesepakatan`. `time_slot` memotong waktu per 30 menit; `id_booking` NULL berarti slot kosong. |
| Transaksi | `invoice`, `detail_invoice`, `pembayaran` | `invoice` bisa berasal dari booking atau walk-in (`id_booking` NULL). `detail_invoice` adalah composite entity invoice dan layanan. Satu invoice dapat memiliki banyak `pembayaran`. |
| Stok | `barang`, `mutasi_stok` | Satu barang memiliki banyak mutasi (Masuk, Keluar, Penyesuaian). Modul ini berprioritas rendah. |
| Pengguna | `pengguna` | Mencatat siapa yang membuat booking dan invoice (saat ini hanya Ci Dessy). |

Beberapa keputusan desain penting: nomor invoice dibuat otomatis berformat `INV-YYYYMM-0001`; kunci `EXCLUDE USING gist` pada `time_slot` mencegah dua slot tumpang tindih pada tanggal yang sama; dan `voucher` memiliki dua jalur ke `invoice`, yaitu `no_invoice_pemicu` (invoice yang menerbitkan voucher referral) dan `invoice.kode_voucher` (invoice yang memakai voucher).

#### Normalisasi

Normalisasi dijelaskan dari data awal, yaitu satu formulir gabungan yang meniru catatan booking di WhatsApp dan nota yang ingin dibuat.

**Data awal (belum normal / UNF).** Satu baris memuat semua informasi dan memiliki tiga kelompok berulang (tanda `*`):

```
NOTA_BOOKING(no_invoice, tanggal, id_pelanggan, nama_pelanggan, no_telepon,
  kode_referral, id_pengajak, nama_pengajak, id_booking, waktu_pemesanan,
  status_booking, kanal_booking,
  {tanggal_slot, jam_mulai, jam_selesai}*,
  {id_layanan, nama_layanan, harga_acuan, durasi_estimasi, harga_kesepakatan, jumlah}*,
  kode_voucher, nilai_potongan, status_voucher, berlaku_sampai,
  {tanggal_bayar, jumlah_bayar, metode_pembayaran}*,
  total_tagihan, status_invoice, jumlah_kunjungan)
```

**Bentuk normal pertama (1NF).** Kelompok berulang dipisahkan menjadi tabel sendiri agar setiap kolom bernilai tunggal: jadwal menjadi `time_slot(id_slot, id_booking, tanggal, jam_mulai, jam_selesai)`, layanan menjadi `rincian(no_invoice, id_layanan, nama_layanan, harga_acuan, durasi_estimasi, harga, jumlah)` dengan kunci gabungan `(no_invoice, id_layanan)`, dan pembayaran menjadi `pembayaran(id_pembayaran, no_invoice, tanggal_bayar, jumlah_bayar, metode_pembayaran)`.

**Bentuk normal kedua (2NF).** Pada `rincian`, atribut `nama_layanan`, `harga_acuan`, dan `durasi_estimasi` hanya bergantung pada sebagian kunci (`id_layanan`). Atribut itu dipindahkan ke `layanan`, sehingga tersisa `detail_invoice(no_invoice, id_layanan, harga, jumlah)`. Dengan cara yang sama, layanan pada booking menjadi `detail_booking(id_booking, id_layanan, harga_kesepakatan)`.

**Bentuk normal ketiga (3NF).** Ketergantungan transitif dihilangkan, yaitu atribut yang bergantung pada atribut non-kunci:

- `nama_pelanggan`, `no_telepon`, `kode_referral`, dan `id_pengajak` bergantung pada `id_pelanggan`, bukan pada `no_invoice`, sehingga masuk ke `pelanggan`. `nama_pengajak` tidak disimpan karena dapat dibaca dari `pelanggan` lewat `id_pengajak` (relasi rekursif).
- `waktu_pemesanan`, `status_booking`, dan `kanal_booking` bergantung pada `id_booking`, sehingga masuk ke `booking`.
- `nilai_potongan`, `status_voucher`, dan `berlaku_sampai` bergantung pada `kode_voucher`, sehingga masuk ke `voucher`.
- `jumlah_kunjungan` bergantung pada `id_pelanggan` dan dipisahkan ke `royalty_card` (1:1) karena merupakan konsep tersendiri dengan aturan penghargaan (BR-LOY).
- Pencatat transaksi dipisahkan menjadi `pengguna`.

Hasil akhirnya adalah 13 tabel pada ERD di atas, dan setiap atribut non-kunci bergantung pada kunci, seluruh kunci, dan tidak ada yang lain.

**Redundansi yang disengaja.** Beberapa kolom adalah hasil turunan, tetapi dipertahankan karena alasan bisnis dan dijaga trigger:

- `invoice.total_tagihan` dan `invoice.potongan_voucher` tetap disimpan agar nilai tagihan menjadi catatan transaksi yang tidak berubah walau harga acuan atau voucher berubah. Nilainya dihitung `trg_invoice_hitung`.
- `detail_invoice.harga` adalah salinan `harga_kesepakatan` pada saat invoice dibuat (BR-INV-05), bukan duplikasi harga acuan.
- `royalty_card.jumlah_kunjungan` dan `barang.jumlah_stok` diperbarui trigger dan diverifikasi oleh `v_cek_integritas` agar selalu sama dengan hasil hitung dari invoice Lunas dan seluruh mutasi stok.

## 4. Implementasi Database

### 4.1 DDL dan sample data

Seluruh skrip berada di folder [`database/`](https://github.com/SOL-glorious26/limielle-database-fix/tree/main/database) pada repository ini dan dijalankan berurutan di pgAdmin 4 (Query Tool) atau `psql`:

| File | Isi |
|---|---|
| [01_skema.sql](https://github.com/SOL-glorious26/limielle-database-fix/blob/main/database/01_skema.sql) | Membuat schema `limielle`, 13 tabel, primary key, foreign key, dan constraint (skrip dapat dijalankan ulang karena menghapus dan membuat ulang schema). |
| [02_fungsi_trigger.sql](https://github.com/SOL-glorious26/limielle-database-fix/blob/main/database/02_fungsi_trigger.sql) | 15 trigger function, 18 trigger, dan 5 function pendukung. |
| [03_view.sql](https://github.com/SOL-glorious26/limielle-database-fix/blob/main/database/03_view.sql) | 11 view untuk laporan dan pemeriksaan. |
| [04_data_dummy.sql](https://github.com/SOL-glorious26/limielle-database-fix/blob/main/database/04_data_dummy.sql) | Data contoh fiktif (hanya untuk schema yang masih kosong). |
| [05_uji.sql](https://github.com/SOL-glorious26/limielle-database-fix/blob/main/database/05_uji.sql) | 46 uji business rule dengan hasil PASS atau FAIL. |

Berikut cuplikan DDL yang mewakili beberapa konsep penting.

```sql
-- Relasi rekursif referral dan validasi nomor telepon
CREATE TABLE pelanggan (
    id_pelanggan  INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    nama          VARCHAR(100) NOT NULL,
    no_telepon    VARCHAR(20)  NOT NULL UNIQUE,
    kode_referral VARCHAR(20)  UNIQUE,
    id_pengajak   INTEGER REFERENCES pelanggan (id_pelanggan),
    CONSTRAINT ck_pelanggan_tidak_mengajak_diri CHECK (id_pengajak <> id_pelanggan),
    CONSTRAINT ck_pelanggan_telepon CHECK (no_telepon ~ '^[0-9+]{8,20}$')
);

-- Time slot 30 menit; dua slot tidak boleh tumpang tindih
CREATE TABLE time_slot (
    id_slot     INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    id_booking  INTEGER REFERENCES booking (id_booking),   -- NULL = slot kosong
    tanggal     DATE NOT NULL,
    jam_mulai   TIME NOT NULL,
    jam_selesai TIME NOT NULL,
    CONSTRAINT ck_slot_jam CHECK (jam_selesai > jam_mulai),
    CONSTRAINT uq_slot UNIQUE (tanggal, jam_mulai),
    CONSTRAINT ex_slot_tidak_tumpang_tindih
        EXCLUDE USING gist (tsrange(tanggal + jam_mulai, tanggal + jam_selesai) WITH &&)
);

-- Pembayaran: satu invoice dapat dibayar beberapa kali
CREATE TABLE pembayaran (
    id_pembayaran      INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    no_invoice         VARCHAR(20) NOT NULL REFERENCES invoice (no_invoice),
    tanggal_bayar      TIMESTAMP NOT NULL DEFAULT now(),
    jumlah_bayar       NUMERIC(12,2) NOT NULL CHECK (jumlah_bayar > 0),
    metode_pembayaran  VARCHAR(20) NOT NULL
                       CHECK (metode_pembayaran IN ('Tunai','Transfer Bank','QRIS','E-Wallet','Lainnya')),
    status             VARCHAR(10) NOT NULL DEFAULT 'Diterima'
                       CHECK (status IN ('Diterima','Dibatalkan'))
);
```

**Sample data.** `04_data_dummy.sql` mengisi data fiktif (nama dan nomor telepon rekaan, tidak ada informasi sensitif). Data transaksi tidak diketik manual, melainkan dibuat lewat alur yang sama dengan aplikasi (booking, konfirmasi, selesai, bayar), sehingga invoice, royalty card, kode referral, dan voucher diisi oleh trigger. Tanggalnya dihitung dari `current_date` sehingga skrip dapat dijalankan kapan saja.

| Tabel | Jumlah baris | Keterangan |
|---|---|---|
| `pelanggan` | 9 | Anisa, Bella, Citra, Dinda, Hana, Eka, Fani, Gita, Indah |
| `layanan` | 13 | Pricelist Limielle (Basic Manicure sampai Lumiere Art) |
| `booking` | 11 | Berbagai status: Selesai, Tidak Hadir, Dibatalkan, Terkonfirmasi, Menunggu Konfirmasi |
| `invoice` | 8 | 7 Lunas dan 1 Belum Lunas (termasuk 1 walk-in) |
| `pembayaran` | 10 | Termasuk invoice yang dibayar dua kali dan satu pembayaran yang dibatalkan |
| `voucher` | 2 | 1 voucher royalty card (sudah terpakai) dan 1 voucher referral (tersedia) |
| `barang` / `mutasi_stok` | 4 / 8 | Stok dihitung trigger dari mutasi |
| `time_slot` | bergantung tanggal | 60 hari ke belakang sampai 14 hari ke depan |

Skenario yang dicakup antara lain: Anisa berkunjung tiga kali dan memakai voucher royalty card di kunjungan ketiga; Eka (diajak Anisa) belanja lebih dari Rp100.000 sehingga Anisa mendapat voucher referral, sedangkan Fani (diajak Anisa) hanya Rp70.000 sehingga tidak; Bella membayar dua kali (tunai dan QRIS); Dinda baru membayar sebagian; dan Hana adalah pelanggan walk-in.

### 4.2 Stored Procedures & Triggers

Seluruh aturan bisnis yang bersifat dinamis ditulis dalam PL/pgSQL. Terdapat **5 function pendukung** (dipanggil langsung) dan **18 trigger** yang memakai **15 trigger function**. Jumlahnya berbeda karena `fn_larang_hapus()` dipakai bersama oleh empat trigger larangan hapus. Jika salah satu `RAISE EXCEPTION` dijalankan, seluruh perintah dibatalkan dan data tidak berubah.

**Function pendukung**

| Function | Fungsi |
|---|---|
| `buat_time_slot(dari, sampai)` | Membuat time slot kosong 30 menit sesuai jam buka (Senin sampai Jumat 10.00-20.00, Sabtu dan Minggu 10.00-21.00). |
| `pesan_slot(id_booking, tanggal, jam_mulai)` | Menghitung total durasi layanan, lalu memesan slot berurutan. Menolak booking tanpa layanan, jadwal yang sudah lewat, jadwal melewati jam tutup, dan slot yang sudah terisi. |
| `buat_invoice_walkin(pelanggan, tanggal, layanan[], harga[], jumlah[])` | Membuat invoice beserta rinciannya untuk pelanggan walk-in. |
| `tandai_voucher_kedaluwarsa(tanggal)` | Mengubah voucher Tersedia yang lewat masa berlaku menjadi Kedaluwarsa. |
| `invoice_booking(id_booking)` | Fungsi bantu untuk mengambil nomor invoice dari sebuah booking. |

**Trigger**

| Tabel | Trigger | Waktu | Tugas | Aturan |
|---|---|---|---|---|
| `pelanggan` | `trg_pelanggan_kode_referral` | BEFORE INSERT/UPDATE | Menolak kode referral pada pelanggan baru atau yang belum lunas, kode yang diubah, dan pengajak yang belum punya kode. | REF-01, REF-07 |
| `pelanggan` | `trg_pelanggan_buat_kartu` | AFTER INSERT | Membuat royalty card (0 kunjungan) untuk pelanggan baru. | LOY-01 |
| `pelanggan` | `trg_pelanggan_kunci_pengajak` | BEFORE UPDATE | Mengunci `id_pengajak` agar tidak berganti. | REF-06 |
| `time_slot` | `trg_slot_tidak_direbut` | BEFORE UPDATE | Menolak slot yang sudah terisi diambil booking lain. | BOK-05 |
| `booking` | `trg_booking_status` | AFTER UPDATE | Mengatur transisi status, melepas slot saat batal, dan membuat invoice saat Selesai. | KNF-02 s.d. KNF-06, INV-02 |
| `booking` | `trg_larang_hapus_booking` | BEFORE DELETE | Melarang penghapusan booking. | DAT-02 |
| `detail_booking` | `trg_detail_booking_kunci` | BEFORE INSERT/UPDATE/DELETE | Mengunci layanan booking yang sudah Selesai, Dibatalkan, atau Tidak Hadir. | DAT-01 |
| `invoice` | `trg_invoice_hitung` | BEFORE INSERT/UPDATE | Menghitung potongan voucher dan total tagihan; memeriksa pemilik, status, dan masa berlaku voucher. | INV-04, VOU-03 s.d. VOU-06 |
| `invoice` | `trg_invoice_pakai_voucher` | AFTER INSERT/UPDATE | Mengubah voucher yang dipakai menjadi Terpakai. | VOU-05 |
| `invoice` | `trg_invoice_lunas` | AFTER UPDATE | Saat Lunas: menambah kunjungan, menerbitkan voucher LOY dan REF, memberi kode referral; membuat status Lunas final. | LOY-02/03/05, REF-01/02/03 |
| `invoice` | `trg_larang_hapus_invoice` | BEFORE DELETE | Melarang penghapusan invoice. | DAT-02 |
| `detail_invoice` | `trg_detail_invoice_ubah` | AFTER INSERT/UPDATE/DELETE | Menghitung ulang total; menolak perubahan rincian invoice yang Lunas atau Dibatalkan. | INV-04 |
| `pembayaran` | `trg_pembayaran_cek` | BEFORE INSERT | Menolak pembayaran yang melebihi tagihan atau pada invoice yang sudah Lunas. | BYR-04 |
| `pembayaran` | `trg_pembayaran_lunas` | AFTER INSERT | Mengubah invoice menjadi Lunas bila total pembayaran sama dengan tagihan. | BYR-04 |
| `pembayaran` | `trg_pembayaran_ubah` | BEFORE UPDATE | Melarang pengubahan isi pembayaran; hanya boleh dibatalkan, dan tidak pada invoice Lunas. | DAT-02 |
| `pembayaran` | `trg_larang_hapus_pembayaran` | BEFORE DELETE | Melarang penghapusan pembayaran. | DAT-02 |
| `mutasi_stok` | `trg_mutasi_stok` | AFTER INSERT | Memperbarui `barang.jumlah_stok` sesuai jenis mutasi. | STK-02, STK-03 |
| `mutasi_stok` | `trg_larang_hapus_mutasi` | BEFORE DELETE | Melarang penghapusan mutasi stok. | DAT-02 |

**Alur otomatis dari booking sampai hadiah.** Rangkaian trigger ini bekerja berantai. Ketika Ci Dessy mengubah status booking menjadi *Selesai*, `trg_booking_status` membuat invoice dan rinciannya, lalu `trg_invoice_hitung` menghitung total. Setiap pembayaran melewati `trg_pembayaran_cek` dan `trg_pembayaran_lunas`. Begitu total pembayaran pas, invoice menjadi Lunas dan `trg_invoice_lunas` menambah kunjungan royalty card, memberi kode referral bila ini invoice lunas pertama, menerbitkan voucher LOY pada kunjungan ke-2, ke-6, dan ke-10, serta menerbitkan voucher REF untuk pengajak bila syaratnya terpenuhi.

Cuplikan pemeriksaan transisi status booking pada `fn_booking_status`:

```sql
IF NOT (
    (OLD.status = 'Menunggu Konfirmasi' AND NEW.status IN ('Terkonfirmasi','Dibatalkan')) OR
    (OLD.status = 'Terkonfirmasi'       AND NEW.status IN ('Selesai','Dibatalkan','Tidak Hadir'))
) THEN
    RAISE EXCEPTION 'Status booking % tidak boleh berubah dari "%" ke "%"',
        OLD.id_booking, OLD.status, NEW.status;
END IF;
```

### 4.3 Query

Query untuk kebutuhan laporan dan pemantauan dikemas sebagai 11 view dalam `03_view.sql`, sehingga Ci Dessy cukup menjalankan `SELECT` sederhana.

| View | Kegunaan |
|---|---|
| `v_slot_kosong` | Time slot yang masih bisa dipesan (tanpa booking dan belum lewat). |
| `v_jadwal_booking` | Jadwal tiap booking sebagai satu baris: rentang jam, layanan, dan total harga. |
| `v_invoice_ringkas` | Status penagihan: subtotal, potongan, total, sudah dibayar, sisa tagihan. |
| `v_pendapatan_bulanan` | Pendapatan per bulan dari invoice Lunas (kotor, potongan voucher, bersih). |
| `v_pendapatan_metode` | Pendapatan per metode pembayaran. |
| `v_layanan_terlaris` | Layanan paling sering dipakai pada invoice Lunas. |
| `v_royalty_card` | Posisi kartu royalti dan penghargaan berikutnya. |
| `v_voucher_pelanggan` | Voucher beserta status sebenarnya hari ini. |
| `v_referral` | Siapa mengajak siapa dan voucher yang dihasilkan. |
| `v_stok_barang` | Stok sistem dibandingkan hasil seluruh mutasi (selisih harus 0). |
| `v_cek_integritas` | Pemeriksaan konsistensi data (kosong berarti konsisten). |

Contoh hasil berikut dijalankan pada data dummy `04_data_dummy.sql`. Nomor invoice dan tanggal mengikuti waktu skrip dijalankan.

**Q1. Status penagihan setiap invoice** (kebutuhan: mengetahui siapa yang masih punya sisa tagihan).

```sql
SELECT no_invoice, nama_pelanggan, asal, status, subtotal, potongan_voucher,
       total_tagihan, sudah_dibayar, sisa_tagihan
FROM v_invoice_ringkas ORDER BY no_invoice;
```

| no_invoice | nama_pelanggan | asal | status | subtotal | potongan_voucher | total_tagihan | sudah_dibayar | sisa_tagihan |
|---|---|---|---|---|---|---|---|---|
| INV-202612-0001 | Anisa Putri | Booking | Lunas | 150000 | 0 | 150000 | 150000 | 0 |
| INV-202612-0002 | Bella Kurnia | Booking | Lunas | 90000 | 0 | 90000 | 90000 | 0 |
| INV-202612-0003 | Anisa Putri | Booking | Lunas | 80000 | 0 | 80000 | 80000 | 0 |
| INV-202612-0004 | Eka Saputri | Booking | Lunas | 230000 | 0 | 230000 | 230000 | 0 |
| INV-202612-0005 | Fani Oktavia | Booking | Lunas | 70000 | 0 | 70000 | 70000 | 0 |
| INV-202612-0006 | Anisa Putri | Booking | Lunas | 130000 | 13000 | 117000 | 117000 | 0 |
| INV-202612-0007 | Hana Safitri | Walk-in | Lunas | 100000 | 0 | 100000 | 100000 | 0 |
| INV-202612-0008 | Dinda Maharani | Booking | Belum Lunas | 150000 | 0 | 150000 | 50000 | 100000 |

Invoice 0006 memperlihatkan voucher royalty card 10% yang memotong Rp13.000, dan invoice 0008 masih memiliki sisa tagihan Rp100.000.

**Q2. Posisi kartu royalti pelanggan.**

```sql
SELECT nama, kode_referral, jumlah_kunjungan, penghargaan_tercapai,
       penghargaan_berikutnya, kunjungan_lagi
FROM v_royalty_card;
```

| nama | kode_referral | jumlah_kunjungan | penghargaan_tercapai | penghargaan_berikutnya | kunjungan_lagi |
|---|---|---|---|---|---|
| Anisa Putri | LIM0001 | 3 | 2 | 6 | 3 |
| Bella Kurnia | LIM0002 | 1 | | 2 | 1 |
| Eka Saputri | LIM0006 | 1 | | 2 | 1 |
| Fani Oktavia | LIM0007 | 1 | | 2 | 1 |
| Hana Safitri | LIM0005 | 1 | | 2 | 1 |
| Citra Lestari | | 0 | | 2 | 2 |
| Dinda Maharani | | 0 | | 2 | 2 |
| Gita Ramadhani | | 0 | | 2 | 2 |
| Indah Permata | | 0 | | 2 | 2 |

Hanya pelanggan yang sudah pernah lunas yang memiliki kode referral (BR-REF-01).

**Q3. Voucher dan statusnya hari ini.**

```sql
SELECT kode_voucher, pemilik, nilai_potongan, status_hari_ini,
       pelanggan_pemicu, dipakai_di_invoice
FROM v_voucher_pelanggan;
```

| kode_voucher | pemilik | nilai_potongan | status_hari_ini | pelanggan_pemicu | dipakai_di_invoice |
|---|---|---|---|---|---|
| LOY-INV-202612-0003 | Anisa Putri | 10.00 | Terpakai | | INV-202612-0006 |
| REF-INV-202612-0004 | Anisa Putri | 10.00 | Tersedia | Eka Saputri | |

**Q4. Siapa mengajak siapa dan voucher yang dihasilkan.**

```sql
SELECT * FROM v_referral;
```

| id_pengajak | nama_pengajak | id_diajak | nama_diajak | invoice_lunas_diajak | voucher_dihasilkan |
|---|---|---|---|---|---|
| 1 | Anisa Putri | 6 | Eka Saputri | 1 | 1 |
| 1 | Anisa Putri | 7 | Fani Oktavia | 1 | 0 |
| 2 | Bella Kurnia | 8 | Gita Ramadhani | 0 | 0 |

Eka menghasilkan voucher karena transaksinya Rp230.000 (lebih dari Rp100.000), sedangkan Fani hanya Rp70.000.

**Q5. Laporan pendapatan per bulan dan per metode pembayaran.**

```sql
SELECT * FROM v_pendapatan_bulanan;
SELECT * FROM v_pendapatan_metode;
```

| bulan | jumlah_invoice_lunas | dari_walkin | dari_booking | pendapatan_kotor | total_potongan_voucher | pendapatan_bersih |
|---|---|---|---|---|---|---|
| 2026-11 | 5 | 1 | 4 | 610000 | 13000 | 597000 |
| 2026-10 | 2 | 0 | 2 | 240000 | 0 | 240000 |

| metode_pembayaran | jumlah_transaksi | total_diterima |
|---|---|---|
| Transfer Bank | 3 | 317000 |
| E-Wallet | 1 | 230000 |
| Tunai | 3 | 220000 |
| QRIS | 2 | 120000 |

Pembayaran yang dibatalkan tidak dihitung karena hanya yang berstatus Diterima yang dijumlahkan.

**Q6. Jadwal booking yang belum selesai.**

```sql
SELECT id_booking, status, nama_pelanggan, jam_mulai, jam_selesai,
       jumlah_slot, daftar_layanan
FROM v_jadwal_booking
WHERE status IN ('Menunggu Konfirmasi','Terkonfirmasi','Dibatalkan')
ORDER BY id_booking;
```

| id_booking | status | nama_pelanggan | jam_mulai | jam_selesai | jumlah_slot | daftar_layanan |
|---|---|---|---|---|---|---|
| 9 | Menunggu Konfirmasi | Indah Permata | 13:00 | 14:30 | 3 | Blink Manicure |
| 10 | Terkonfirmasi | Gita Ramadhani | 10:00 | 11:30 | 3 | Accessories, Basic Pedicure |
| 11 | Dibatalkan | Citra Lestari | | | | Lumiere Art |

Booking yang dibatalkan tidak lagi menempati slot (jam kosong), sesuai BR-KNF-04.

**Q7. Pemeriksaan integritas data.**

```sql
SELECT count(*) AS pelanggaran FROM v_cek_integritas;
```

| pelanggaran |
|---|
| 0 |

Nilai 0 berarti stok sesuai mutasi, kunjungan royalty card sesuai jumlah invoice Lunas, dan setiap invoice Lunas dibayar pas (BR-DAT-01).

### 4.4 Pengujian

Pengujian dilakukan dengan `05_uji.sql`. Setiap uji berjalan di dalam blok `DO` dan selalu dibatalkan di akhir (rollback), sehingga data dummy tidak berubah dan skrip dapat dijalankan berulang. Ada dua jenis uji: *berhasil* (aksi dijalankan, lalu kondisinya diperiksa) dan *ditolak* (aksi melanggar aturan dan harus gagal dengan pesan error yang diharapkan). Hasil akhirnya satu tabel PASS atau FAIL per uji, dengan baris terakhir berisi total.

**Hasil keseluruhan: 46 dari 46 uji PASS** (18 uji berhasil dan 28 uji penolakan).

![Hasil akhir 05_uji.sql: 46 dari 46 uji PASS](img/uji-00-total.png)

*Tangkapan hasil aktual menjalankan `05_uji.sql` di Query Tool pgAdmin 4 pada database `limielle` (PostgreSQL 18). Pesan yang terpotong di layar tercantum lengkap pada tabel ringkasan di bawah.*

#### Ringkasan seluruh uji

| No | Business Rule | Skenario | Jenis | Hasil | Pesan penolakan dari database |
|---|---|---|---|---|---|
| 1 | BR-DAT-01 | Data dummy lengkap dan konsisten (v_cek_integritas kosong) | Berhasil | PASS | - |
| 2 | BR-LOY-03 | Kunjungan ke-2 menerbitkan voucher LOY 10%, dipakai di kunjungan ke-3 | Berhasil | PASS | - |
| 3 | BR-REF-03 | Voucher referral hanya untuk transaksi teman > Rp100.000 | Berhasil | PASS | - |
| 4 | BR-BYR-03 | Satu invoice boleh dibayar lebih dari sekali | Berhasil | PASS | - |
| 5 | BR-LOY-01 | Pelanggan baru otomatis mendapat royalty card (0 kunjungan) | Berhasil | PASS | - |
| 6 | BR-REF-01 | Pelanggan baru tidak boleh langsung punya kode referral | Ditolak | PASS | Pelanggan baru belum mendapat kode referral; kode diberikan setelah transaksi pertama lunas |
| 7 | BR-REF-01 | Kode referral ditolak jika pelanggan belum punya invoice Lunas | Ditolak | PASS | Pelanggan 3 belum punya transaksi lunas, belum bisa mendapat kode referral |
| 8 | BR-REF-07 | Kode referral yang sudah diberikan tidak dapat diubah | Ditolak | PASS | Kode referral LIM0001 tidak dapat diubah |
| 9 | BR-REF-07 | Pengajak yang belum punya kode referral tidak bisa mengajak teman | Ditolak | PASS | Pelanggan 3 belum punya kode referral (belum pernah transaksi lunas), sehingga belum bisa mengajak teman |
| 10 | BR-REF-06 | Teman yang sudah punya pengajak tidak bisa diganti pengajaknya | Ditolak | PASS | Pelanggan 6 sudah terhubung dengan pengajak 1 |
| 11 | BR-REF-05 | Pelanggan tidak boleh mengajak dirinya sendiri | Ditolak | PASS | new row for relation "pelanggan" violates check constraint "ck_pelanggan_tidak_mengajak_diri" |
| 12 | BR-PEL-04 | Nomor telepon pelanggan harus unik | Ditolak | PASS | duplicate key value violates unique constraint "pelanggan_no_telepon_key" |
| 13 | BR-PEL-01 | Nomor telepon hanya angka/+ dan 8-20 digit | Ditolak | PASS | new row for relation "pelanggan" violates check constraint "ck_pelanggan_telepon" |
| 14 | BR-BOK-05 | Time slot yang sudah terisi tidak bisa dipesan lagi | Ditolak | PASS | Time slot 2026-12-04 mulai 13:00:00 sudah terisi booking lain |
| 15 | BR-BOK-04 | Booking tidak boleh melewati jam tutup studio | Ditolak | PASS | Jadwal 2026-12-08 20:30:00 melewati jam buka studio (butuh 3 slot) |
| 16 | BR-BOK-06 | Booking tidak boleh dijadwalkan ke waktu yang sudah lewat | Ditolak | PASS | Jadwal 2026-12-01 10:00:00 sudah lewat saat booking 14 dibuat |
| 17 | BR-BOK-02 | Booking harus punya minimal satu layanan sebelum memesan slot | Ditolak | PASS | Booking 15 belum memiliki layanan (BR: minimal satu DETAIL_BOOKING) |
| 18 | BR-BOK-04 | Booking memakai slot 30 menit sesuai total durasi layanan | Berhasil | PASS | - |
| 19 | BR-KNF-03 | Booking harus dikonfirmasi dulu sebelum Selesai | Ditolak | PASS | Status booking 9 tidak boleh berubah dari "Menunggu Konfirmasi" ke "Selesai" |
| 20 | BR-KNF-03 | Booking Selesai tidak bisa diubah statusnya | Ditolak | PASS | Status booking 1 tidak boleh berubah dari "Selesai" ke "Dibatalkan" |
| 21 | BR-KNF-02 | Ci Dessy mengonfirmasi booking (Menunggu Konfirmasi -> Terkonfirmasi) | Berhasil | PASS | - |
| 22 | BR-KNF-04 | Booking dibatalkan melepas slot agar bisa dipesan orang lain | Berhasil | PASS | - |
| 23 | BR-INV-02 | Booking Selesai otomatis membuat invoice dari layanan booking | Berhasil | PASS | - |
| 24 | BR-DAT-01 | Layanan pada booking Selesai tidak bisa diubah | Ditolak | PASS | Layanan pada booking berstatus Selesai tidak dapat diubah |
| 25 | BR-BOK-05 | Slot milik booking lain tidak bisa direbut | Ditolak | PASS | Slot 1283 sudah ditempati booking 9 |
| 26 | BR-BYR-04 | Total pembayaran tidak boleh melebihi tagihan | Ditolak | PASS | Pembayaran melebihi tagihan invoice INV-202612-0008 (tagihan 150000.00, sudah dibayar 50000.00, dibayar sekarang 150000.00) |
| 27 | BR-BYR-04 | Lunas otomatis: kunjungan +1 dan kode referral pertama keluar | Berhasil | PASS | - |
| 28 | BR-BYR-04 | Invoice Lunas tidak menerima pembayaran lagi | Ditolak | PASS | Invoice INV-202612-0001 berstatus Lunas, tidak menerima pembayaran |
| 29 | BR-DAT-02 | Jumlah pembayaran yang sudah tercatat tidak bisa diubah | Ditolak | PASS | Pembayaran 9 tidak boleh diubah; batalkan lalu catat pembayaran baru |
| 30 | BR-DAT-02 | Pembayaran invoice Lunas tidak bisa dibatalkan | Ditolak | PASS | Invoice INV-202612-0001 sudah Lunas, pembayarannya tidak dapat dibatalkan |
| 31 | BR-BYR-04 | Status invoice Lunas bersifat final | Ditolak | PASS | Invoice INV-202612-0001 sudah lunas dan tidak dapat diubah statusnya |
| 32 | BR-INV-04 | Rincian invoice Lunas tidak bisa diubah | Ditolak | PASS | Rincian invoice INV-202612-0001 (status Lunas) tidak dapat diubah |
| 33 | BR-INV-03 | Invoice walk-in (tanpa booking) dihitung dari harga x jumlah | Berhasil | PASS | - |
| 34 | BR-DAT-02 | Invoice tidak boleh dihapus | Ditolak | PASS | Data invoice tidak boleh dihapus; ubah statusnya menjadi Dibatalkan |
| 35 | BR-DAT-02 | Booking (walau Dibatalkan) tidak boleh dihapus | Ditolak | PASS | Data booking tidak boleh dihapus; ubah statusnya menjadi Dibatalkan |
| 36 | BR-VOU-04 | Voucher hanya bisa dipakai pemiliknya | Ditolak | PASS | Voucher REF-INV-202612-0004 bukan milik pelanggan 4 |
| 37 | BR-VOU-05 | Voucher yang sudah Terpakai tidak bisa dipakai lagi | Ditolak | PASS | Voucher LOY-INV-202612-0003 berstatus Terpakai dan tidak dapat dipakai |
| 38 | BR-VOU-03 | Voucher 10% memotong tagihan dan berubah jadi Terpakai | Berhasil | PASS | - |
| 39 | BR-VOU-06 | Voucher lewat 1 tahun ditolak saat dipakai | Ditolak | PASS | Voucher REF-INV-202612-0004 sudah kedaluwarsa (berlaku sampai 2026-12-01) |
| 40 | BR-VOU-04 | tandai_voucher_kedaluwarsa() menandai voucher lewat masa berlaku | Berhasil | PASS | - |
| 41 | BR-REF-02 | Teman lunas > Rp100.000: pengajak dapat voucher 10% berlaku 1 tahun | Berhasil | PASS | - |
| 42 | BR-REF-02 | Voucher referral hanya 1 kali per teman yang diajak | Berhasil | PASS | - |
| 43 | BR-LOY-02 | Walk-in juga dihitung kunjungan; kunjungan ke-2 dapat voucher | Berhasil | PASS | - |
| 44 | BR-LOY-05 | Voucher di kunjungan 2, 6, 10; setelah ke-10 tidak ada hadiah lagi | Berhasil | PASS | - |
| 45 | BR-STK-03 | Mutasi stok otomatis memperbarui jumlah stok | Berhasil | PASS | - |
| 46 | BR-STK-02 | Stok tidak boleh minus | Ditolak | PASS | new row for relation "barang" violates check constraint "barang_jumlah_stok_check" |

#### Skenario uji rinci

Lima skenario penolakan dan satu skenario berhasil berikut dijalankan langsung di Query Tool pgAdmin 4 pada database `limielle`, diawali `SET search_path TO limielle;`. Tangkapan di bawah setiap skenario adalah hasil aktualnya di pgAdmin. Kode `BR-...` mengacu pada [bagian 3.1](#31-business-rule).

**Skenario 1 (negatif): pembayaran melebihi tagihan, BR-BYR-04.** Invoice milik Dinda (tagihan Rp150.000, sudah dibayar Rp50.000) dibayar Rp999.999.999.

```sql
INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran)
VALUES (invoice_booking(8), 999999999, 'Tunai');
```

Hasil aktual: ditolak dengan pesan `Pembayaran melebihi tagihan invoice INV-202612-0008 (tagihan 150000.00, sudah dibayar 50000.00, dibayar sekarang 999999999.00)`. Kesimpulan: **berhasil sesuai ekspektasi**, pembayaran berlebih ditolak oleh `trg_pembayaran_cek`.

![Hasil skenario 1](img/uji-01-bayar-melebihi.png)

**Skenario 2 (negatif): time slot yang sudah terisi, BR-BOK-05.** Pelanggan lain memesan jam 13.00 pada tanggal yang sudah dipesan booking 9.

```sql
DO $$ DECLARE b int; BEGIN
  INSERT INTO booking (id_pelanggan, id_pengguna) VALUES (5, 1) RETURNING id_booking INTO b;
  INSERT INTO detail_booking VALUES (b, 1, 70000);
  PERFORM pesan_slot(b, current_date + 2, '13:00');
END $$;
```

Hasil aktual: ditolak dengan pesan `Time slot <tanggal> mulai 13:00:00 sudah terisi booking lain`. Kesimpulan: **berhasil sesuai ekspektasi**, `pesan_slot` mencegah double booking.

![Hasil skenario 2](img/uji-02-slot-terisi.png)

**Skenario 3 (negatif): menghapus invoice, BR-DAT-02.**

```sql
DELETE FROM invoice WHERE no_invoice = 'INV-202612-0001';
```

Hasil aktual: ditolak dengan pesan `Data invoice tidak boleh dihapus; ubah statusnya menjadi Dibatalkan`. Kesimpulan: **berhasil sesuai ekspektasi**, `trg_larang_hapus_invoice` melindungi data transaksi.

![Hasil skenario 3](img/uji-03-hapus-invoice.png)

**Skenario 4 (negatif): status booking meloncat, BR-KNF-03.** Booking 9 (Menunggu Konfirmasi) langsung diubah menjadi Selesai tanpa dikonfirmasi.

```sql
UPDATE booking SET status = 'Selesai' WHERE id_booking = 9;
```

Hasil aktual: ditolak dengan pesan `Status booking 9 tidak boleh berubah dari "Menunggu Konfirmasi" ke "Selesai"`. Kesimpulan: **berhasil sesuai ekspektasi**, transisi status dijaga `trg_booking_status`.

![Hasil skenario 4](img/uji-04-status-loncat.png)

**Skenario 5 (negatif): nomor telepon ganda, BR-PEL-04.**

```sql
INSERT INTO pelanggan (nama, no_telepon) VALUES ('X', '081234567801');
```

Hasil aktual: ditolak dengan pesan `duplicate key value violates unique constraint "pelanggan_no_telepon_key"`. Kesimpulan: **berhasil sesuai ekspektasi**, UNIQUE constraint menolak nomor yang sudah dipakai.

![Hasil skenario 5](img/uji-05-telepon-ganda.png)

**Skenario 6 (positif): pelunasan memicu kunjungan dan kode referral, BR-BYR-04, BR-LOY-02, BR-REF-01.** Dinda membayar sisa tagihan Rp100.000. Skenario dibungkus `BEGIN ... ROLLBACK` agar data dummy tidak berubah.

```sql
-- sebelum pembayaran
SELECT i.no_invoice, i.status, p.nama, p.kode_referral, rc.jumlah_kunjungan
FROM invoice i JOIN pelanggan p USING (id_pelanggan)
JOIN royalty_card rc USING (id_pelanggan)
WHERE i.id_booking = 8;

-- pelunasan, lalu query yang sama dijalankan ulang
BEGIN;
INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran)
VALUES (invoice_booking(8), 100000, 'QRIS');
SELECT i.no_invoice, i.status, p.nama, p.kode_referral, rc.jumlah_kunjungan
FROM invoice i JOIN pelanggan p USING (id_pelanggan)
JOIN royalty_card rc USING (id_pelanggan)
WHERE i.id_booking = 8;

ROLLBACK;  -- data dummy dikembalikan
```

| Kondisi | Status invoice | kode_referral Dinda | jumlah_kunjungan |
|---|---|---|---|
| Sebelum | Belum Lunas | (kosong) | 0 |
| Sesudah | Lunas | LIM0004 | 1 |

Kesimpulan: **berhasil sesuai ekspektasi**. Invoice menjadi Lunas otomatis, kunjungan bertambah satu, dan kode referral pertama diterbitkan.

![Hasil skenario 6 sebelum pembayaran](img/uji-06a-sebelum.png)

![Hasil skenario 6 sesudah pembayaran](img/uji-06b-sesudah.png)

---

## 5. Evaluasi

### 5.1 Kendala dan Penyelesaian

| Kendala | Penyelesaian |
|---|---|
| Pada wawancara awal booking online disebut wajib DP, tetapi wawancara lanjutan menegaskan Limielle tidak menerima DP. | Semua hal terkait DP dihapus dari business rule, ERD (atribut `jumlah_dp`), dan skema. Fungsinya digantikan konfirmasi booking: status awal *Menunggu Konfirmasi* dan baru pasti setelah dikonfirmasi pemilik (BR-KNF). |
| Hadiah royalty card tidak dijelaskan pada wawancara awal. | Ditanyakan ulang dan disepakati voucher 10% pada kunjungan ke-2, ke-6, dan ke-10, berlaku 1 tahun, tanpa penghargaan setelah kunjungan ke-10. Diterapkan di `fn_invoice_lunas`. |
| Waktu pemberian kode referral berubah: semula saat booking, lalu disepakati setelah invoice pertama lunas. | `trg_pelanggan_kode_referral` dan `fn_invoice_lunas` direvisi; kode dibuat setelah invoice Lunas pertama dan tidak dapat diubah (BR-REF-01, BR-REF-07). |
| Voucher referral semula dapat terbit berulang dari teman yang sama. | Ditegaskan hanya satu kali per teman (BR-REF-02), dengan memeriksa voucher yang sudah dipicu invoice teman tersebut. Ditambahkan uji khusus. |
| Satu orang dapat mendaftar dengan dua nomor telepon untuk mengakali voucher referral. | Tidak dicegah di database (tidak meminta NIK/KTP). Dijadikan BR-REF-08: pemilik memeriksa langsung saat transaksi. |
| Pembayaran yang salah input tidak boleh dihapus (BR-DAT-02) tetapi harus bisa dikoreksi. | Pembayaran tidak boleh diubah isinya; koreksi dengan membatalkan (status Dibatalkan) lalu mencatat ulang, dan hanya selama invoice belum Lunas (`trg_pembayaran_ubah`). |
| Data dummy bergantung pada tanggal, padahal trigger menolak booking ke masa lalu. | Tanggal dihitung dari `current_date`, dan fungsi bantu sementara mengisi `waktu_pemesanan` tiga hari sebelum jadwal sehingga riwayat dapat dibuat lewat alur yang sama dengan aplikasi. |
| Kode view dari anggota memakai nama hari yang bergantung locale dan belum memiliki kolom `id_pelanggan` pada dua view. | `03_view.sql` disesuaikan: nama hari Indonesia lewat array, dan kolom `id_pelanggan` ditambahkan pada `v_invoice_ringkas` dan `v_voucher_pelanggan`. |
| Di pgAdmin tertulis 15 Trigger Functions padahal ada 18 trigger. | Dijelaskan bahwa satu `fn_larang_hapus()` dipakai bersama empat trigger (18 - 4 + 1 = 15). |

### 5.2 Keterbatasan dan Pengembangan Lanjutan

**Keterbatasan.**

1. Belum ada login. Halaman admin terbuka dan pelanggan hanya dikenali dari nomor telepon.
2. Katalog desain dan portofolio (BR-LAY-02) belum dimodelkan di database.
3. Durasi layanan selain Basic Manicure dan Basic Pedicure masih perkiraan tim dan perlu dikonfirmasi ke Ci Dessy. Syarat referral "lebih dari 100" diartikan Rp100.000.
4. Voucher yang lewat masa berlaku tetap ditolak saat dipakai, tetapi status tercatatnya baru menjadi Kedaluwarsa bila `tandai_voucher_kedaluwarsa()` dijalankan; belum ada penjadwal otomatis. View `v_voucher_pelanggan` sudah menampilkan status sebenarnya hari ini.
5. Stok barang belum terhubung dengan layanan (pemakaian bahan per layanan tidak dihitung otomatis).
6. Satu orang dengan dua nomor telepon tidak dapat dikenali sistem (BR-REF-08).

**Pengembangan lanjutan.**

1. Menambahkan autentikasi dan peran (pemilik dan karyawan) memakai tabel `pengguna` yang sudah disiapkan (BR-AKS-03).
2. Menambahkan tabel katalog dan portofolio untuk website informasi.
3. Menjalankan `tandai_voucher_kedaluwarsa()` terjadwal (misalnya dengan penjadwal di server).
4. Notifikasi konfirmasi booking lewat WhatsApp dan kolom catatan desain pada booking.
5. Menghubungkan pemakaian bahan dengan layanan agar stok berkurang otomatis, serta menyiapkan deployment web ke server.

---

## 6. Pembagian Tugas

| Anggota | Tanggung Jawab |
|---|---|
| Salomo Putra Glorious Hokoyoku (Team Lead) | Memimpin dan membagi tugas tim; menyusun business rule; ERD bagian 2 (booking dan time slot) dan 5 (stok dan pengguna); menulis skrip SQL `01_skema.sql` (tabel dan constraint) dan `02_fungsi_trigger.sql` (trigger dan function), serta menyesuaikan dan melengkapi `03_view.sql`; membuat prototipe web; menyusun dan merapikan laporan akhir sesuai template |
| Nabila Puspa Annastasya (Fullstack Developer) | ERD bagian 1 (pelanggan dan layanan) dan 3 (invoice dan pembayaran); menulis sebagian kode `03_view.sql` (view untuk laporan dan slot kosong) |
| Grace (Fullstack Developer) | ERD bagian 4 (voucher, referral, royalty card) dan 6 (integritas data); menulis `04_data_dummy.sql` (data contoh) dan `05_uji.sql` (pengujian business rule); menjadi komunikator kelompok dengan Ci Dessy karena mengenalnya secara dekat; menyusun draft awal laporan, termasuk uraian implementasi trigger dan skenario pengujian |

Pekerjaan yang dikerjakan bersama: penyusunan presentasi (PPT) dan pemeriksaan laporan.
