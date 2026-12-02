-- =====================================================================
-- 04_data_dummy.sql : data contoh untuk mencoba dan menguji basis data
-- Jalankan setelah 01_skema.sql, 02_fungsi_trigger.sql, 03_view.sql
-- pada schema yang MASIH KOSONG (jalankan ulang 01-03 jika perlu).
--
-- Semua tanggal dihitung dari hari ini (current_date), jadi skrip ini
-- bisa dijalankan kapan saja. Data transaksi dibuat lewat alur yang
-- sama dengan aplikasi (booking -> konfirmasi -> selesai -> bayar),
-- sehingga invoice, royalty card, kode referral, dan voucher diisi
-- oleh trigger, bukan diketik manual.
--
-- Catatan: webapp/setup_db.py juga mengisi pengguna, layanan, dan
-- time slot. Skrip ini untuk database yang dijalankan lewat pgAdmin,
-- jangan dijalankan di database web app.
-- =====================================================================
SET search_path TO limielle;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pengguna) OR EXISTS (SELECT 1 FROM pelanggan) THEN
        RAISE EXCEPTION 'Schema limielle sudah berisi data. Jalankan ulang 01, 02, 03 lalu 04.';
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- 1. Data master
-- ---------------------------------------------------------------------
INSERT INTO pengguna (nama) VALUES ('Ci Dessy');                  -- id_pengguna 1

-- Pricelist limielle.com/id; durasi selain Basic Manicure/Pedicure masih perkiraan tim
INSERT INTO layanan (nama_layanan, deskripsi, harga_acuan, durasi_estimasi) VALUES
    ('Basic Manicure', 'Cuticle care, gel polish polos/glitter, vitamin oil, moisturizer', 70000, 90),   -- 1
    ('Basic Pedicure', 'Cuticle care, gel polish polos/glitter, vitamin oil, moisturizer', 80000, 60),   -- 2
    ('Blink Manicure', 'Cuticle care, gel polish cateye/glazed, vitamin oil, moisturizer', 90000, 90),   -- 3
    ('Accessories', 'Aksesori kuku, harga per buah (mulai dari)', 2000, 15),                             -- 4
    ('Soft Tip Extension', 'Perpanjangan kuku soft tip', 50000, 30),                                     -- 5
    ('Half Tip Extension', 'Perpanjangan kuku half tip', 120000, 60),                                    -- 6
    ('Remove Gel', 'Melepas gel polish (mulai dari)', 30000, 30),                                        -- 7
    ('Remove Extension', 'Melepas extension (mulai dari)', 50000, 30),                                   -- 8
    ('Extra Overlay', 'Lapisan tambahan (mulai dari)', 25000, 30),                                       -- 9
    ('Classic Art', 'Doting, lining, glitter, simple shape (mulai dari)', 80000, 60),                    -- 10
    ('Signature Art', 'French, gradation, easy marble, simple chrome (mulai dari)', 110000, 60),         -- 11
    ('Atelier Art', 'Emboss 3D chrome, simple 3D, simple painting (mulai dari)', 130000, 90),            -- 12
    ('Lumiere Art', 'Monet art, flower/character/cartoon painting, 3D character', 150000, 120);         -- 13

-- Time slot 60 hari ke belakang (riwayat) sampai 14 hari ke depan
SELECT buat_time_slot(current_date - 60, current_date + 14);

-- Pelanggan awal (belum punya kode referral; kode keluar setelah invoice pertama Lunas)
INSERT INTO pelanggan (nama, no_telepon) VALUES
    ('Anisa Putri',    '081234567801'),    -- 1  pelanggan setia (3 kunjungan)
    ('Bella Kurnia',   '081234567802'),    -- 2  bayar dua kali (Tunai + QRIS)
    ('Citra Lestari',  '081234567803'),    -- 3  pernah Tidak Hadir dan Dibatalkan
    ('Dinda Maharani', '081234567804'),    -- 4  invoice Belum Lunas (bayar sebagian)
    ('Hana Safitri',   '081234567805');    -- 5  walk-in (tanpa booking)

-- Barang dan mutasi stok (stok dihitung trigger dari mutasi)
INSERT INTO barang (nama_barang) VALUES
    ('Gel Polish'), ('Cuticle Oil'), ('Kapas'), ('Nail Tips');
INSERT INTO mutasi_stok (id_barang, tanggal, jenis, jumlah) VALUES
    (1, current_date - 55, 'Masuk', 40),
    (2, current_date - 55, 'Masuk', 10),
    (3, current_date - 55, 'Masuk', 20),
    (4, current_date - 55, 'Masuk', 300),
    (1, current_date - 30, 'Keluar', 6),
    (3, current_date - 30, 'Keluar', 8),
    (4, current_date - 20, 'Keluar', 40),
    (2, current_date - 10, 'Penyesuaian', -1);     -- 1 botol tumpah

-- ---------------------------------------------------------------------
-- 2. Fungsi bantu sementara (hilang otomatis saat koneksi ditutup)
--    Membuat satu booking lengkap sampai status yang diminta:
--    booking -> detail_booking -> pesan_slot -> Terkonfirmasi -> status akhir.
--    Untuk booking Selesai, tanggal invoice disamakan dengan tanggal layanan.
-- ---------------------------------------------------------------------
CREATE FUNCTION pg_temp.booking_dummy(p_pelanggan INTEGER, p_tanggal DATE, p_jam TIME,
                                      p_layanan INTEGER[], p_status TEXT,
                                      p_kanal TEXT DEFAULT 'Online')
RETURNS INTEGER AS $$
DECLARE
    v_id INTEGER;
BEGIN
    INSERT INTO limielle.booking (id_pelanggan, id_pengguna, waktu_pemesanan, kanal_booking)
    VALUES (p_pelanggan, 1, least(p_tanggal + p_jam - interval '3 days', now()), p_kanal)
    RETURNING id_booking INTO v_id;

    INSERT INTO limielle.detail_booking (id_booking, id_layanan, harga_kesepakatan)
    SELECT v_id, id_layanan, harga_acuan FROM limielle.layanan WHERE id_layanan = ANY (p_layanan);

    PERFORM limielle.pesan_slot(v_id, p_tanggal, p_jam);

    IF p_status = 'Dibatalkan' THEN
        UPDATE limielle.booking SET status = 'Dibatalkan' WHERE id_booking = v_id;
    ELSIF p_status <> 'Menunggu Konfirmasi' THEN
        UPDATE limielle.booking SET status = 'Terkonfirmasi' WHERE id_booking = v_id;
        IF p_status IN ('Selesai', 'Tidak Hadir') THEN
            UPDATE limielle.booking SET status = p_status WHERE id_booking = v_id;
        END IF;
    END IF;

    IF p_status = 'Selesai' THEN
        UPDATE limielle.invoice SET tanggal = p_tanggal, dibuat_pada = p_tanggal + p_jam
        WHERE id_booking = v_id;
    END IF;
    RETURN v_id;
END $$ LANGUAGE plpgsql;

-- Membayar lunas sebuah invoice pada tanggal invoice tersebut
CREATE FUNCTION pg_temp.lunasi(p_no VARCHAR, p_metode TEXT) RETURNS VOID AS $$
    INSERT INTO limielle.pembayaran (no_invoice, tanggal_bayar, jumlah_bayar, metode_pembayaran)
    SELECT no_invoice, tanggal + TIME '17:00', total_tagihan, p_metode
    FROM limielle.invoice WHERE no_invoice = p_no;
$$ LANGUAGE sql;

-- ---------------------------------------------------------------------
-- 3. Transaksi (urutan penting: pengajak harus sudah punya kode referral)
-- ---------------------------------------------------------------------
DO $$
DECLARE
    d  DATE := current_date;
    b  INTEGER;
    v_no VARCHAR(20);
BEGIN
    -- Anisa kunjungan 1: Basic Manicure + Classic Art, lunas -> dapat kode LIM0001
    b := pg_temp.booking_dummy(1, d - 50, '10:00', ARRAY[1, 10], 'Selesai');
    PERFORM pg_temp.lunasi(invoice_booking(b), 'Transfer Bank');

    -- Bella kunjungan 1: Blink Manicure, dibayar dua kali (Tunai + QRIS) -> dapat LIM0002
    b := pg_temp.booking_dummy(2, d - 40, '13:00', ARRAY[3], 'Selesai', 'WhatsApp');
    v_no := invoice_booking(b);
    INSERT INTO pembayaran (no_invoice, tanggal_bayar, jumlah_bayar, metode_pembayaran)
    VALUES (v_no, (d - 40) + TIME '15:00', 50000, 'Tunai'),
           (v_no, (d - 40) + TIME '15:05', 40000, 'QRIS');

    -- Anisa kunjungan 2: Basic Pedicure, lunas -> kunjungan ke-2, terbit voucher LOY-
    b := pg_temp.booking_dummy(1, d - 30, '11:00', ARRAY[2], 'Selesai');
    PERFORM pg_temp.lunasi(invoice_booking(b), 'QRIS');

    -- Teman yang diajak (pengajak sudah punya kode referral)
    INSERT INTO pelanggan (nama, no_telepon, id_pengajak) VALUES
        ('Eka Saputri',  '081234567806', 1),   -- 6  diajak Anisa
        ('Fani Oktavia', '081234567807', 1),   -- 7  diajak Anisa
        ('Gita Ramadhani','081234567808', 2);  -- 8  diajak Bella
    INSERT INTO pelanggan (nama, no_telepon) VALUES
        ('Indah Permata', '081234567809');     -- 9  booking baru, belum dikonfirmasi

    -- Citra: booking Tidak Hadir (slot tetap tercatat, tidak ada invoice)
    PERFORM pg_temp.booking_dummy(3, d - 25, '14:00', ARRAY[1], 'Tidak Hadir');

    -- Eka: Half Tip Extension + Signature Art = 230.000 (> 100.000) -> Anisa dapat voucher REF-
    b := pg_temp.booking_dummy(6, d - 20, '10:00', ARRAY[6, 11], 'Selesai');
    PERFORM pg_temp.lunasi(invoice_booking(b), 'E-Wallet');

    -- Fani: Basic Manicure = 70.000 (tidak > 100.000) -> tidak ada voucher referral
    b := pg_temp.booking_dummy(7, d - 15, '16:00', ARRAY[1], 'Selesai', 'WhatsApp');
    PERFORM pg_temp.lunasi(invoice_booking(b), 'Tunai');

    -- Anisa kunjungan 3: Atelier Art, memakai voucher LOY- dari kunjungan ke-2
    b := pg_temp.booking_dummy(1, d - 10, '10:00', ARRAY[12], 'Selesai');
    v_no := invoice_booking(b);
    UPDATE invoice SET kode_voucher = (SELECT kode_voucher FROM voucher
                                       WHERE id_pelanggan = 1 AND kode_voucher LIKE 'LOY-%')
    WHERE no_invoice = v_no;
    PERFORM pg_temp.lunasi(v_no, 'Transfer Bank');

    -- Hana: walk-in Remove Gel + Basic Manicure, lunas
    v_no := buat_invoice_walkin(5, d - 8, ARRAY[7, 1], ARRAY[30000, 70000]);
    PERFORM pg_temp.lunasi(v_no, 'Tunai');

    -- Dinda: Basic Manicure + Classic Art = 150.000, baru dibayar 50.000.
    -- Satu pembayaran salah input dibatalkan (koreksi lewat status, bukan hapus).
    b := pg_temp.booking_dummy(4, d - 5, '15:00', ARRAY[1, 10], 'Selesai');
    v_no := invoice_booking(b);
    INSERT INTO pembayaran (no_invoice, tanggal_bayar, jumlah_bayar, metode_pembayaran)
    VALUES (v_no, (d - 5) + TIME '17:00', 50000, 'Transfer Bank'),
           (v_no, (d - 5) + TIME '17:01', 20000, 'Tunai');
    UPDATE pembayaran SET status = 'Dibatalkan'
    WHERE no_invoice = v_no AND metode_pembayaran = 'Tunai';

    -- Booking yang akan datang
    PERFORM pg_temp.booking_dummy(9, d + 2, '13:00', ARRAY[3], 'Menunggu Konfirmasi', 'WhatsApp');
    PERFORM pg_temp.booking_dummy(8, d + 3, '10:00', ARRAY[2, 4], 'Terkonfirmasi');
    PERFORM pg_temp.booking_dummy(3, d + 5, '11:00', ARRAY[13], 'Dibatalkan');   -- slot dilepas lagi
END $$;

-- ---------------------------------------------------------------------
-- 4. Ringkasan isi data (harus: 9 pelanggan, 11 booking, 8 invoice)
-- ---------------------------------------------------------------------
SELECT 'pelanggan' AS tabel, count(*) AS jumlah FROM pelanggan
UNION ALL SELECT 'layanan',     count(*) FROM layanan
UNION ALL SELECT 'time_slot',   count(*) FROM time_slot
UNION ALL SELECT 'booking',     count(*) FROM booking
UNION ALL SELECT 'invoice',     count(*) FROM invoice
UNION ALL SELECT 'pembayaran',  count(*) FROM pembayaran
UNION ALL SELECT 'voucher',     count(*) FROM voucher
UNION ALL SELECT 'barang',      count(*) FROM barang
UNION ALL SELECT 'mutasi_stok', count(*) FROM mutasi_stok;
