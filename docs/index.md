
# LAPORAN PROJECT DATABASE LIMIELLE NAIL ART

**Kelompok:** 1

**Organisasi/Bisnis:** Limielle Nail Art

**Mata Kuliah:** CE613 Database System

**Universitas:** Universitas Kristen Satya Wacana

**Tahun Akademik:** 2026/2027

## Anggota Kelompok

| Nama | NIM |
|---|---|
| Salomo Putra Glorious Hokoyoku | 622024022 |
| Grace | 622024010 |
| Nabila Puspa Anastasia | 622024008 |

---

## 1. Pendahuluan

### 1.1 Latar Belakang

Limielle Nail Art merupakan usaha yang bergerak
di bidang jasa kecantikan dan perawatan kuku.
Usaha ini dimiliki oleh Ci Dessy dan menyediakan
berbagai layanan nail art kepada pelanggan.

Berdasarkan hasil wawancara yang dilakukan oleh
kelompok kami, terdapat beberapa kegiatan
operasional yang masih dilakukan secara manual.

Proses pemesanan layanan sebelumnya dilakukan
melalui WhatsApp. Pelanggan dan pemilik usaha
harus menyepakati jadwal secara langsung.
Cara tersebut berisiko menyebabkan bentrokan
jadwal apabila terdapat pelanggan yang ingin
memesan pada waktu yang sama.

Selain itu, proses pembayaran belum menggunakan
sistem invoice yang terstruktur. Pencatatan
transaksi menjadi kurang praktis, terutama
apabila pelanggan melakukan pembayaran
secara bertahap.

Limielle Nail Art juga memiliki program
Royalty Card dan referral sebagai bentuk
penghargaan kepada pelanggan. Namun,
perhitungan jumlah kunjungan dan pemberian
voucher sebelumnya masih dilakukan secara manual.

Berdasarkan permasalahan tersebut, kelompok
kami mengembangkan sistem basis data untuk
membantu mengelola pemesanan, jadwal,
pembayaran, serta program loyalitas pelanggan.

Sistem dikembangkan menggunakan PostgreSQL
dan diintegrasikan dengan aplikasi berbasis
web agar proses pengelolaan data dapat
dilakukan secara lebih terstruktur.

### 1.2 Rumusan Masalah

Berdasarkan latar belakang tersebut,
rumusan masalah dalam proyek ini adalah:

1. Bagaimana merancang database yang mampu
   mengelola data pelanggan, layanan, dan
   pemesanan pada Limielle Nail Art?

2. Bagaimana mengatur jadwal pemesanan agar
   tidak terjadi bentrokan antara pelanggan?

3. Bagaimana membuat sistem pencatatan invoice
   dan pembayaran yang mendukung pembayaran
   secara bertahap?

4. Bagaimana menerapkan aturan Royalty Card
   dan referral agar pemberian voucher dapat
   dilakukan secara otomatis?

5. Bagaimana mengintegrasikan database dengan
   aplikasi web untuk mendukung kegiatan
   operasional Limielle Nail Art?

### 1.3 Tujuan

Tujuan dari pengembangan proyek database
Limielle Nail Art adalah sebagai berikut:

1. Merancang sistem basis data yang dapat
   menyimpan dan mengelola informasi pelanggan,
   layanan, reservasi, serta transaksi.

2. Mengembangkan sistem pengaturan jadwal
   menggunakan time slot untuk mencegah
   pemesanan pada waktu yang bertabrakan.

3. Membuat sistem invoice otomatis yang
   mendukung pencatatan pembayaran bertahap.

4. Menerapkan aturan bisnis Royalty Card,
   referral, dan penggunaan voucher
   secara otomatis melalui database.

5. Mengintegrasikan sistem database dengan
   aplikasi web untuk mempermudah pengelolaan
   informasi dan transaksi.

6. Melakukan pengujian untuk memastikan
   sistem berjalan sesuai aturan bisnis
   yang telah ditentukan.

### 1.4 Scope

Ruang lingkup proyek ini mencakup perancangan,
implementasi, dan pengujian database untuk
mendukung operasional Limielle Nail Art.

Sistem mencakup pengelolaan data pelanggan,
layanan, booking, time slot, invoice,
pembayaran, Royalty Card, referral,
voucher, dan data stok barang.

Database dikembangkan menggunakan PostgreSQL 18
dan diintegrasikan dengan aplikasi web
berbasis Python FastAPI.

Aplikasi terdiri dari situs pelanggan
untuk melakukan booking dan halaman admin
untuk mengelola kegiatan operasional.

Proyek ini masih berada pada tahap prototipe.
Aplikasi dijalankan melalui localhost
dan belum memiliki fitur login admin,
verifikasi nomor WhatsApp, maupun
notifikasi WhatsApp otomatis.

---

## 2. Pengumpulan Data

### 2.1 Metode Pengumpulan Data

Dalam proses pengerjaan proyek ini,
kelompok kami melakukan pengumpulan data
melalui wawancara dengan Ci Dessy
selaku pemilik Limielle Nail Art.

Wawancara dilakukan untuk memperoleh
informasi mengenai proses bisnis yang
berjalan pada usaha tersebut.

Beberapa hal yang kami tanyakan meliputi
cara pelanggan melakukan pemesanan,
proses pembayaran, serta sistem penggunaan
voucher, Royalty Card, dan referral.

Informasi hasil wawancara digunakan
untuk mengidentifikasi permasalahan
dan menentukan kebutuhan sistem database.

### 2.2 Hasil Wawancara

#### 2.2.1 Proses Pemesanan

Berdasarkan hasil wawancara, pemesanan
layanan di Limielle Nail Art sebelumnya
dilakukan melalui WhatsApp.

Pelanggan menghubungi pihak studio,
kemudian menanyakan ketersediaan jadwal
dan menentukan waktu layanan yang diinginkan.

Karena proses tersebut masih dilakukan
secara manual, terdapat risiko bentrokan
jadwal antara pelanggan.

Oleh karena itu, sistem database dirancang
menggunakan time slot dengan interval
30 menit untuk mengatur ketersediaan jadwal.

Jadwal yang sudah terisi tidak dapat
dipesan kembali untuk waktu yang sama.

#### 2.2.2 Proses Pembayaran

Berdasarkan wawancara, proses pembayaran
sebelumnya belum menggunakan pencatatan
invoice yang terstruktur.

Dalam pengembangan sistem, setiap transaksi
dapat menghasilkan invoice yang mencatat
layanan, harga, potongan voucher, dan
total tagihan.

Satu invoice dapat dibayar melalui
beberapa kali pembayaran.

Ketika jumlah pembayaran yang diterima
mencapai total tagihan, status invoice
akan berubah menjadi Lunas secara otomatis.

Sistem juga menolak pembayaran yang
melebihi total tagihan.

#### 2.2.3 Program Royalty Card

Limielle Nail Art menerapkan program
Royalty Card untuk memberikan penghargaan
kepada pelanggan yang melakukan
kunjungan berulang.

Berdasarkan aturan yang telah dikonfirmasi
dengan Ci Dessy, pelanggan memperoleh
voucher diskon sebesar 10% pada
kunjungan ke-2, ke-6, dan ke-10.

Voucher tersebut diperuntukkan bagi
kunjungan berikutnya.

Dalam sistem database, jumlah kunjungan
dicatat dan diperbarui secara otomatis
sesuai aturan bisnis yang berlaku.

#### 2.2.4 Program Referral

Program referral memungkinkan pelanggan
mengajak teman untuk menggunakan
layanan Limielle Nail Art.

Kode referral baru diberikan setelah
invoice pertama pelanggan berstatus Lunas.

Apabila teman yang diajak melakukan
transaksi pertamanya dengan nilai
lebih dari Rp100.000 dan memenuhi
ketentuan program, pelanggan pengajak
berhak memperoleh voucher referral.

Voucher referral hanya diberikan satu kali
untuk setiap teman yang berhasil diajak.

Aturan tersebut diterapkan melalui database
untuk mencegah pemberian voucher berulang
yang tidak sesuai ketentuan.

### 2.3 Identifikasi Kebutuhan Data

Berdasarkan hasil wawancara dan analisis
proses bisnis, kelompok kami menentukan
beberapa jenis informasi yang perlu disimpan.

| No. | Data | Keterangan |
|---|---|---|
| 1 | Pelanggan | Identitas dan informasi pelanggan |
| 2 | Layanan | Jenis layanan, harga, dan durasi |
| 3 | Booking | Data pemesanan layanan |
| 4 | Time Slot | Jadwal dan ketersediaan waktu |
| 5 | Invoice | Tagihan transaksi pelanggan |
| 6 | Pembayaran | Riwayat pembayaran invoice |
| 7 | Voucher | Data voucher dan status penggunaan |
| 8 | Royalty Card | Jumlah kunjungan pelanggan |
| 9 | Pengguna | Data pengguna dalam sistem |
| 10 | Barang | Data barang dan jumlah stok |
| 11 | Mutasi Stok | Riwayat perubahan stok barang |

Selain data tersebut, digunakan
detail booking dan detail invoice
untuk mencatat rincian layanan
yang berkaitan dengan transaksi.

### 2.4 Hasil Analisis Pengumpulan Data

Hasil wawancara digunakan sebagai dasar
untuk menyusun aturan bisnis pada
sistem Limielle Nail Art.

Dalam pengembangan proyek ini,
kelompok kami telah mengonfirmasi
61 business rule yang digunakan
untuk mendukung proses operasional.

Aturan tersebut menjadi acuan
dalam perancangan tabel, relasi,
constraint, trigger, dan function.

Dengan demikian, sistem yang dikembangkan
dapat menyesuaikan kebutuhan
pengelolaan data Limielle Nail Art.

---

## 3. Analisis dan Perancangan Database

### 3.1 Analisis Kebutuhan Sistem

Berdasarkan hasil pengumpulan data,
sistem database Limielle Nail Art
dirancang untuk menangani tiga
kebutuhan utama.

Pertama, sistem harus mampu mengelola
jadwal pelanggan agar pemesanan
dapat dilakukan tanpa bentrokan waktu.

Kedua, sistem harus mampu mencatat
transaksi melalui invoice dan
mendukung pembayaran secara bertahap.

Ketiga, sistem harus mampu mengelola
program loyalitas pelanggan melalui
Royalty Card, referral, dan voucher.

Selain itu, sistem juga mendukung
pengelolaan layanan, pelanggan,
pengguna, dan stok barang.

### 3.2 Identifikasi Entitas

Berdasarkan hasil analisis,
database Limielle Nail Art
terdiri dari 13 tabel utama.

| No. | Tabel | Fungsi |
|---|---|---|
| 1 | PELANGGAN | Menyimpan informasi pelanggan |
| 2 | PENGGUNA | Menyimpan data pengguna sistem |
| 3 | LAYANAN | Menyimpan informasi layanan |
| 4 | BOOKING | Mencatat pemesanan pelanggan |
| 5 | DETAIL_BOOKING | Mencatat layanan dalam booking |
| 6 | TIME_SLOT | Mengatur jadwal layanan |
| 7 | INVOICE | Mencatat tagihan transaksi |
| 8 | DETAIL_INVOICE | Mencatat rincian tagihan |
| 9 | PEMBAYARAN | Menyimpan riwayat pembayaran |
| 10 | VOUCHER | Menyimpan informasi voucher |
| 11 | ROYALTY_CARD | Mencatat jumlah kunjungan |
| 12 | BARANG | Menyimpan data stok barang |
| 13 | MUTASI_STOK | Mencatat perubahan stok |

### 3.3 Perancangan Relasi Antarentitas


![ERD Database Limielle Nail Art](erd-limielle.png)

*Gambar 3.1. Entity Relationship Diagram (ERD)
Database Limielle Nail Art menggunakan notasi Crow's Foot.*


Perancangan database menggunakan
Entity Relationship Diagram (ERD)
untuk menggambarkan hubungan
antarentitas.

Tabel PELANGGAN berhubungan dengan
BOOKING karena satu pelanggan
dapat melakukan beberapa pemesanan.

Tabel BOOKING berhubungan dengan
DETAIL_BOOKING untuk mencatat
layanan yang dipilih pelanggan.

DETAIL_BOOKING berhubungan dengan
LAYANAN yang menyimpan informasi
jenis dan harga layanan.

Tabel TIME_SLOT digunakan untuk
mengatur waktu yang tersedia
dan waktu yang sudah dipesan.

Tabel INVOICE digunakan untuk
mencatat tagihan yang berkaitan
dengan pelanggan dan transaksi.

DETAIL_INVOICE menyimpan rincian
layanan yang ditagihkan,
sedangkan PEMBAYARAN menyimpan
setiap pembayaran terhadap invoice.

Tabel ROYALTY_CARD menyimpan
jumlah kunjungan pelanggan,
sedangkan VOUCHER menyimpan
informasi potongan harga.

Untuk pengelolaan stok,
tabel BARANG berhubungan dengan
MUTASI_STOK yang mencatat
perubahan jumlah barang.

### 3.4 Primary Key dan Foreign Key

Setiap tabel menggunakan primary key
untuk mengidentifikasi data secara unik.

Foreign key digunakan untuk
menghubungkan tabel yang saling
berkaitan dan menjaga integritas data.

Sebagai contoh, id_pelanggan pada
tabel BOOKING mengacu pada
data pelanggan dalam tabel PELANGGAN.

Tabel DETAIL_BOOKING menggunakan
id_booking dan id_layanan sebagai
kunci gabungan yang menghubungkan
pemesanan dengan layanan.

Dengan penerapan primary key,
foreign key, dan constraint,
database dapat menjaga hubungan
antarentitas serta mengurangi
risiko data yang tidak konsisten.

### 3.5 Business Rule

Business rule merupakan aturan
yang mengatur proses bisnis
dan pengelolaan data dalam sistem.

Berdasarkan hasil konfirmasi
dengan Ci Dessy, terdapat 61
business rule dalam proyek ini.

Beberapa aturan bisnis utama
yang diterapkan adalah:

1. Jadwal menggunakan time slot
   dengan interval 30 menit.

2. Jadwal yang telah terisi tidak
   boleh dipesan secara bertabrakan.

3. Booking dapat digunakan sebagai
   dasar pencatatan transaksi.

4. Invoice dapat dibuat secara
   otomatis melalui proses sistem.

5. Satu invoice dapat memiliki
   lebih dari satu pembayaran.

6. Pembayaran yang melebihi
   total tagihan harus ditolak.

7. Status invoice berubah menjadi
   Lunas ketika pembayaran yang sah
   sudah memenuhi total tagihan.

8. Pelanggan memperoleh voucher
   Royalty Card pada kunjungan
   ke-2, ke-6, dan ke-10.

9. Kode referral baru diberikan
   setelah invoice pertama lunas.

10. Voucher referral diberikan
    berdasarkan ketentuan transaksi
    pertama pelanggan yang diajak.

11. Voucher referral untuk pengajak
    hanya diberikan satu kali
    untuk setiap teman yang diajak.

12. Penggunaan voucher harus
    mengikuti status dan ketentuan
    voucher yang berlaku.

Aturan bisnis tersebut diterapkan
melalui constraint, trigger,
dan function pada database.

---

## 4. Implementasi Database

### 4.1 Teknologi yang Digunakan

Dalam pengembangan sistem
database Limielle Nail Art,
kelompok kami menggunakan
beberapa teknologi berikut:

| Teknologi | Fungsi |
|---|---|
| PostgreSQL 18 | Database Management System |
| Python FastAPI | Backend aplikasi web |
| SQL | Pembuatan dan pengelolaan database |
| Trigger dan Function | Menjalankan aturan bisnis |
| View | Menyediakan informasi dan laporan |

Aplikasi web digunakan sebagai
antarmuka antara pengguna
dan database.

Pelanggan dapat melakukan
pemesanan melalui situs,
sedangkan pihak studio
mengelola kegiatan operasional
melalui halaman admin.

### 4.2 Implementasi Tabel

#### Contoh Implementasi Tabel Pelanggan

Salah satu tabel yang diimplementasikan dalam database Limielle Nail Art adalah tabel `pelanggan`. Tabel ini digunakan untuk menyimpan informasi pelanggan, seperti identitas, nomor telepon, dan kode referral.

Pada tabel tersebut, `id_pelanggan` digunakan sebagai Primary Key untuk membedakan setiap pelanggan. Kolom `no_telepon` memiliki constraint `UNIQUE` agar nomor telepon tidak dapat digunakan oleh lebih dari satu pelanggan.

Selain itu, terdapat kolom `id_pengajak` sebagai Foreign Key yang menghubungkan pelanggan dengan pelanggan lain dalam program referral. Database juga menerapkan constraint `CHECK` untuk mencegah pelanggan menggunakan dirinya sendiri sebagai pengajak.

Penerapan Primary Key, Foreign Key, dan constraint tersebut bertujuan menjaga integritas serta konsistensi data pelanggan.

Database diimplementasikan
menggunakan 13 tabel yang
sudah dirancang berdasarkan ERD.

Setiap tabel memiliki atribut,
primary key, foreign key,
dan constraint sesuai dengan
kebutuhan sistem.

Relasi antartabel dibuat
untuk mendukung pengelolaan
data secara terstruktur
dan menjaga integritas informasi.

### 4.3 Implementasi Trigger dan Function


#### 4.3.1 Pembuatan Royalty Card Otomatis

Pada sistem Limielle Nail Art, setiap pelanggan
baru akan mendapatkan Royalty Card secara otomatis
ketika datanya dimasukkan ke database.

Proses ini menggunakan function
`fn_pelanggan_buat_kartu()` dan trigger
`trg_pelanggan_buat_kartu`.

Berikut merupakan kode SQL yang digunakan:

```sql
CREATE FUNCTION fn_pelanggan_buat_kartu()
RETURNS trigger AS $$
BEGIN
    INSERT INTO royalty_card (id_pelanggan)
    VALUES (NEW.id_pelanggan);
    RETURN NEW;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_pelanggan_buat_kartu
AFTER INSERT ON pelanggan
FOR EACH ROW
EXECUTE FUNCTION fn_pelanggan_buat_kartu();
```

**Penjelasan:**

Function tersebut digunakan untuk menambahkan
data Royalty Card berdasarkan ID pelanggan baru.

Trigger `AFTER INSERT` akan menjalankan function
secara otomatis setelah data pelanggan berhasil
ditambahkan ke tabel `pelanggan`.

Dengan demikian, pembuatan Royalty Card tidak
perlu dilakukan secara manual.

#### 4.3.2 Pengaturan Jadwal Menggunakan Time Slot

Sistem Limielle Nail Art menerapkan pengaturan
jadwal menggunakan interval waktu 30 menit.

Pengaturan tersebut dilakukan melalui function
`buat_time_slot()` yang menghasilkan slot
berdasarkan tanggal dan jam operasional studio.

Bagian utama kode yang digunakan adalah:

```sql
v_tutup := CASE
    WHEN extract(isodow FROM v_tgl) >= 6
    THEN TIME '21:00'
    ELSE TIME '20:00'
END;

v_jam := TIME '10:00';

WHILE v_jam < v_tutup LOOP
    INSERT INTO time_slot
        (tanggal, jam_mulai, jam_selesai)
    VALUES (
        v_tgl,
        v_jam,
        v_jam + interval '30 minutes'
    )
    ON CONFLICT (tanggal, jam_mulai)
    DO NOTHING;

    IF FOUND THEN
        v_n := v_n + 1;
    END IF;

    v_jam := v_jam + interval '30 minutes';
END LOOP;
```

**Penjelasan:**

Kode tersebut merupakan bagian dari function
`buat_time_slot()` yang digunakan untuk membuat
jadwal layanan secara otomatis.

Jam operasional yang diterapkan dalam kode adalah:

- Senin–Jumat: 10.00–20.00
- Sabtu–Minggu: 10.00–21.00

Setiap slot memiliki durasi 30 menit.

Perintah `ON CONFLICT DO NOTHING` digunakan
untuk menghindari pembuatan slot dengan
tanggal dan jam mulai yang sama.

Selain itu, terdapat function `pesan_slot()`
dan trigger `trg_slot_tidak_direbut` untuk
memastikan jadwal yang sudah ditempati
tidak diambil oleh booking lain.

#### 4.3.3 Pembayaran dan Status Invoice Otomatis

Dalam sistem Limielle Nail Art, pembayaran
pelanggan dapat dilakukan secara bertahap.

Untuk mengatur proses tersebut, digunakan
function `fn_pembayaran_lunas()` dan trigger
`trg_pembayaran_lunas`.

Berikut kode SQL yang diterapkan:

```sql
CREATE FUNCTION fn_pembayaran_lunas()
RETURNS trigger AS $$
DECLARE
    v_total NUMERIC(12,2);
    v_sudah NUMERIC(12,2);
BEGIN
    SELECT total_tagihan INTO v_total
    FROM invoice
    WHERE no_invoice = NEW.no_invoice;

    SELECT COALESCE(SUM(jumlah_bayar), 0)
    INTO v_sudah
    FROM pembayaran
    WHERE no_invoice = NEW.no_invoice
      AND status = 'Diterima';

    IF v_sudah = v_total AND v_total > 0 THEN
        UPDATE invoice
        SET status = 'Lunas'
        WHERE no_invoice = NEW.no_invoice;
    END IF;

    RETURN NULL;
END $$ LANGUAGE plpgsql;

CREATE TRIGGER trg_pembayaran_lunas
AFTER INSERT ON pembayaran
FOR EACH ROW
EXECUTE FUNCTION fn_pembayaran_lunas();
```

**Penjelasan:**

Function `fn_pembayaran_lunas()` menghitung
jumlah pembayaran berstatus Diterima untuk
suatu invoice.

Jumlah tersebut dibandingkan dengan
total tagihan yang tercatat.

Apabila total pembayaran sudah sama dengan
total tagihan dan nilainya lebih dari nol,
status invoice diperbarui menjadi Lunas.

Trigger `trg_pembayaran_lunas` menjalankan
function tersebut setelah data pembayaran
baru dimasukkan.

Selain itu, sistem menggunakan function
`fn_pembayaran_cek()` untuk menolak pembayaran
yang menyebabkan jumlah pembayaran diterima
melebihi total tagihan.

Dengan penerapan trigger dan function ini,
pencatatan pembayaran dapat dilakukan secara
bertahap serta menjaga konsistensi status
invoice.

Untuk menerapkan aturan bisnis,
kelompok kami mengembangkan
18 trigger dan 5 function.

Trigger dan function digunakan
untuk menjalankan proses otomatis
serta melakukan validasi
ketika terjadi perubahan data.

Contoh penerapannya meliputi
pencegahan jadwal bentrok,
validasi jumlah pembayaran,
perubahan status invoice,
dan pemberian voucher
berdasarkan ketentuan.

Dengan menerapkan aturan
pada database, validasi
tetap berlaku meskipun data
diakses melalui aplikasi
atau perangkat pengelolaan
database yang berbeda.

### 4.4 Implementasi View

Database juga menggunakan
11 view untuk membantu
menampilkan informasi
yang diperlukan oleh sistem.

View digunakan untuk
mempermudah pengambilan data,
termasuk informasi laporan
dan ketersediaan jadwal.

Penggunaan view membantu
menyederhanakan proses query
terhadap beberapa tabel
yang saling berhubungan.

### 4.5 Implementasi Data Dummy

Untuk mendukung proses
pengujian dan demonstrasi,
kelompok kami menyiapkan
data dummy.

Berdasarkan rekap pada
presentasi akhir, data
dummy yang digunakan mencakup:

- 9 pelanggan
- 11 booking
- 8 invoice

Data dummy digunakan untuk
mensimulasikan berbagai
kondisi pada aplikasi
sebelum digunakan
dalam lingkungan nyata.

### 4.6 Integrasi Database dengan Web

Setelah implementasi database,
kelompok kami mengembangkan
aplikasi web menggunakan
Python FastAPI.

Aplikasi terdiri dari dua
bagian utama.

**Situs Pelanggan**

Situs pelanggan menyediakan
fitur pemesanan layanan,
pemilihan jadwal, pengecekan
booking, serta informasi
Royalty Card dan voucher.

**Halaman Admin**

Halaman admin digunakan
untuk mengelola jadwal,
booking, invoice,
pembayaran, pelanggan,
voucher, layanan, dan stok.

Aplikasi web meneruskan
permintaan pengguna ke
database dan menampilkan
hasil atau pesan validasi.

---

## 5. Pengujian Sistem


## 5. Pengujian Sistem

### 5.1 Tujuan Pengujian

Pengujian sistem dilakukan untuk memastikan
bahwa implementasi database Limielle Nail Art
telah sesuai dengan kebutuhan dan aturan bisnis
yang diperoleh melalui wawancara.

Pengujian berfokus pada integritas data,
validasi transaksi, pengelolaan jadwal,
penggunaan voucher, serta otomatisasi
proses melalui function dan trigger.

Pengujian dilakukan menggunakan skrip SQL
yang terdapat pada file `database/05_uji.sql`.

### 5.2 Metode Pengujian

Metode yang digunakan adalah pengujian
fungsional terhadap aturan bisnis database.

Setiap skenario memiliki kondisi yang
diharapkan, baik berupa operasi yang harus
berhasil maupun operasi yang harus ditolak.

Pengujian dilakukan menggunakan blok
PL/pgSQL `DO` dan mekanisme penanganan
exception untuk memeriksa hasilnya.

Skrip mencatat hasil ke tabel sementara
`hasil_uji`, dengan status PASS atau FAIL.

Perubahan data selama masing-masing skenario
dibatalkan melalui mekanisme exception,
sehingga data dummy utama tidak berubah
akibat pengujian.

### 5.3 Skenario Pengujian Database

Dalam file pengujian terdapat 46 skenario
yang dibagi menjadi enam kelompok.

| No. | Kelompok Pengujian | Jumlah |
|---|---|---:|
| 1 | Data Dummy | 4 |
| 2 | Pelanggan dan Referral | 9 |
| 3 | Booking dan Time Slot | 12 |
| 4 | Invoice dan Pembayaran | 10 |
| 5 | Voucher dan Royalty Card | 9 |
| 6 | Stok Barang | 2 |
| | **Total** | **46** |

Berikut beberapa contoh skenario
pengujian yang terdapat dalam skrip.

| Kode | Skenario | Hasil yang Diharapkan |
|---|---|---|
| LOY-01 | Pelanggan baru didaftarkan | Royalty Card otomatis dibuat |
| REF-01 | Pelanggan baru langsung memiliki kode referral | Operasi ditolak |
| REF-05 | Pelanggan mengajak dirinya sendiri | Operasi ditolak |
| PEL-04 | Nomor telepon digunakan dua pelanggan | Operasi ditolak |
| BOK-05 | Pelanggan memesan jadwal yang sudah terisi | Operasi ditolak |
| BOK-04 | Booking melebihi jam operasional | Operasi ditolak |
| BOK-06 | Booking dibuat untuk jadwal yang telah lewat | Operasi ditolak |
| KNF-04 | Booking dibatalkan | Slot kembali tersedia |
| INV-02 | Booking selesai | Invoice otomatis dibuat |
| BYR-04 | Pembayaran melebihi total tagihan | Operasi ditolak |
| BYR-04 | Pembayaran memenuhi total tagihan | Invoice menjadi Lunas |
| VOU-03 | Voucher 10% digunakan | Tagihan berkurang 10% |
| VOU-05 | Voucher yang sudah digunakan dipakai kembali | Operasi ditolak |
| REF-02 | Referral memenuhi ketentuan | Pengajak memperoleh voucher |
| LOY-05 | Kunjungan mencapai ke-2, ke-6, dan ke-10 | Voucher diberikan sesuai aturan |
| STK-02 | Pengurangan stok melebihi persediaan | Operasi ditolak |
| STK-03 | Terjadi mutasi stok | Jumlah stok diperbarui |

### 5.4 Contoh Implementasi Pengujian

#### 5.4.1 Pengujian Booking Melebihi Jam Operasional

Pengujian ini dilakukan untuk memastikan
bahwa pelanggan tidak dapat memesan layanan
yang melebihi jam operasional studio.

Berikut contoh kode dari file pengujian:

```sql
DO $$
DECLARE b INTEGER;
BEGIN
    INSERT INTO booking
        (id_pelanggan, id_pengguna)
    VALUES (5, 1)
    RETURNING id_booking INTO b;

    INSERT INTO detail_booking
    VALUES (b, 1, 70000);

    PERFORM pesan_slot(
        b, current_date + 6, '20:30'
    );

    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat(
        'BOK-04',
        'Booking tidak boleh melewati jam tutup studio',
        SQLERRM,
        'melewati jam buka'
    );
END $$;
```

**Penjelasan:**

Pengujian mencoba membuat pemesanan
layanan berdurasi 90 menit yang dimulai
pada pukul 20.30.

Sistem seharusnya menolak pemesanan
karena durasi layanan akan melewati
jam operasional studio.

Pengujian dinyatakan PASS apabila
database menghasilkan pesan penolakan
yang sesuai dengan aturan bisnis.

#### 5.4.2 Pengujian Pembayaran Melebihi Tagihan

Pengujian ini bertujuan memastikan
jumlah pembayaran tidak boleh
melebihi total tagihan invoice.

```sql
DO $$ BEGIN
    INSERT INTO pembayaran
        (no_invoice, jumlah_bayar,
         metode_pembayaran)
    VALUES (
        invoice_booking(8),
        150000,
        'Tunai'
    );

    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat(
        'BYR-04',
        'Total pembayaran tidak boleh melebihi tagihan',
        SQLERRM,
        'melebihi tagihan'
    );
END $$;
```

**Penjelasan:**

Pengujian mencoba memasukkan pembayaran
sebesar Rp150.000 pada invoice yang
memiliki sisa tagihan Rp100.000.

Sistem seharusnya menolak transaksi
karena jumlah pembayaran melebihi
sisa tagihan.

Pengujian dinyatakan PASS apabila
database menolak transaksi dengan
pesan kesalahan yang sesuai.

#### 5.4.3 Pengujian Voucher Diskon 10%

Pengujian berikut bertujuan memeriksa
perhitungan potongan harga voucher.

Pada skenario pengujian, pelanggan
memiliki transaksi sebesar Rp100.000.

Ketika voucher diskon 10% digunakan,
sistem seharusnya menghasilkan:

- Subtotal: Rp100.000
- Potongan voucher: Rp10.000
- Total tagihan: Rp90.000

Selain itu, status voucher harus
berubah menjadi Terpakai.

Pengujian memastikan bahwa perhitungan
diskon dan perubahan status voucher
berjalan sesuai aturan bisnis.

### 5.5 Hasil Pengujian Database

Berdasarkan rekap pengujian yang
dilaporkan dalam presentasi akhir
kelompok, seluruh 46 skenario
pengujian SQL memperoleh hasil PASS.

Pengujian tersebut mencakup
validasi data, proses booking,
pencatatan pembayaran, penggunaan
voucher, program referral,
serta pengelolaan stok.

Hasil tersebut menunjukkan bahwa
skenario pengujian database yang
telah disiapkan dapat memenuhi
kondisi yang diharapkan pada saat
pengujian kelompok dilakukan.

Hasil pengujian dapat ditampilkan
dengan menjalankan file `05_uji.sql`
dan melihat tabel ringkasan
PASS/FAIL yang dihasilkan.

### 5.6 Pengujian Aplikasi Web

Selain database, kelompok juga
melakukan demonstrasi aplikasi web
yang terintegrasi dengan PostgreSQL.

Demonstrasi meliputi:

1. Situs pelanggan untuk pemesanan layanan.
2. Pengelolaan invoice dan pembayaran.
3. Penggunaan voucher dan program referral.
4. Pengaturan jadwal dan status booking.
5. Pengelolaan data serta laporan.

Pengujian aplikasi digunakan untuk
memastikan bahwa interaksi pengguna
dapat diteruskan ke database
dan menghasilkan respons yang sesuai.

### 5.7 Kesimpulan Pengujian

Berdasarkan rekap pengujian akhir,
database Limielle Nail Art dilaporkan
berhasil melewati 46 skenario
pengujian SQL dengan status PASS.

Pengujian meliputi proses bisnis utama,
seperti pemesanan layanan, pembayaran,
voucher, referral, dan stok barang.

Dengan demikian, hasil pengujian
memberikan dasar bahwa prototipe
database telah memenuhi skenario
aturan bisnis yang diperiksa.

Namun, pengujian lanjutan tetap
diperlukan sebelum sistem digunakan
dalam kegiatan operasional nyata.

---

## 6. Kesimpulan dan Saran

### 6.1 Kesimpulan

Berdasarkan proses pengumpulan
data, perancangan, implementasi,
dan pengujian, kelompok kami
telah mengembangkan sistem
basis data Limielle Nail Art
sesuai kebutuhan utama
yang telah diidentifikasi.

Database terdiri dari
13 tabel, 18 trigger,
5 function, dan 11 view.

Sistem dirancang untuk
mengatasi tiga permasalahan
utama, yaitu pengelolaan
jadwal, pencatatan transaksi,
dan program loyalitas.

Pengaturan jadwal menggunakan
time slot membantu mencegah
bentrokan pemesanan.

Pencatatan invoice dan
pembayaran memungkinkan
transaksi dikelola secara
lebih terstruktur.

Selain itu, penerapan
Royalty Card dan referral
membantu mengotomatisasi
pemberian voucher berdasarkan
aturan bisnis.

Berdasarkan rekap pengujian,
46 pengujian SQL memperoleh
status PASS.

Dengan demikian, proyek
database Limielle Nail Art
telah mencapai tujuan
pengembangan prototipe
yang ditetapkan kelompok.

### 6.2 Saran

Meskipun sistem telah
dikembangkan dan diuji,
masih terdapat beberapa
hal yang dapat ditingkatkan.

Pengembangan selanjutnya
dapat mencakup:

1. Menambahkan login admin
   untuk meningkatkan
   keamanan akses sistem.

2. Menambahkan verifikasi
   nomor WhatsApp pelanggan.

3. Mengembangkan notifikasi
   WhatsApp otomatis untuk
   informasi pemesanan.

4. Melakukan deployment
   aplikasi secara online
   agar dapat diakses
   di luar jaringan lokal.

5. Melakukan pengujian
   lebih lanjut menggunakan
   data operasional nyata.

Dengan pengembangan tersebut,
sistem diharapkan dapat
membantu proses operasional
Limielle Nail Art secara
lebih optimal.

---

## 7. Referensi

1. Wawancara kelompok dengan
   Ci Dessy, pemilik
   Limielle Nail Art.

2. Repository Project Database
   Limielle Nail Art:
   https://github.com/SOL-glorious26/limielle-database-fix

3. Website Limielle:
   https://limielle.com/id

4. Dokumentasi PostgreSQL 18:
   https://www.postgresql.org/docs/18/

5. Presentasi Akhir Database
   Limielle Nail Art, Kelompok 1,
   Universitas Kristen Satya Wacana,
   Tahun Akademik 2026/2027.
