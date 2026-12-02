-- =====================================================================
-- 05_uji.sql : pengujian aturan bisnis (trigger, constraint, function)
-- Jalankan setelah 01, 02, 03, dan 04_data_dummy.sql.
--
-- Setiap uji berjalan di dalam blok DO dan SELALU dibatalkan di akhir
-- (rollback), jadi data dummy tidak berubah dan skrip ini boleh
-- dijalankan berulang kali. Hasil akhirnya satu tabel: PASS/FAIL per uji.
--   - Uji "harus berhasil": aksi dijalankan, lalu kondisinya dicek.
--   - Uji "harus ditolak" : aksi harus gagal dengan pesan error tertentu.
--
-- id pada uji mengacu ke data 04_data_dummy.sql:
--   pelanggan 1 Anisa (3 kunjungan, LIM0001), 2 Bella, 3 Citra, 4 Dinda
--   (invoice Belum Lunas), 5 Hana, 6 Eka & 7 Fani (diajak Anisa),
--   8 Gita (diajak Bella), 9 Indah; booking 9 Menunggu Konfirmasi,
--   booking 10 Terkonfirmasi, booking 8 = invoice Dinda.
-- =====================================================================
SET search_path TO limielle;

DROP TABLE IF EXISTS pg_temp.hasil_uji;
CREATE TEMP TABLE hasil_uji (
    no      SERIAL,
    kode    TEXT,
    uraian  TEXT,
    hasil   TEXT,
    pesan   TEXT
);

-- Mencatat hasil satu uji. p_harap NULL = aksi harus berhasil;
-- selain itu = potongan pesan error yang diharapkan.
CREATE OR REPLACE FUNCTION pg_temp.catat(p_kode TEXT, p_uraian TEXT, p_pesan TEXT, p_harap TEXT)
RETURNS VOID AS $$
    INSERT INTO pg_temp.hasil_uji (kode, uraian, hasil, pesan)
    VALUES (p_kode, p_uraian,
            CASE WHEN (p_harap IS NULL AND p_pesan = 'UJI_OK')
                   OR (p_harap IS NOT NULL AND p_pesan ILIKE '%' || p_harap || '%')
                 THEN 'PASS' ELSE 'FAIL' END,
            CASE WHEN p_pesan = 'UJI_OK' THEN '-' ELSE p_pesan END);
$$ LANGUAGE sql;

-- Menggagalkan uji jika kondisi tidak terpenuhi
CREATE OR REPLACE FUNCTION pg_temp.cek(p_kondisi BOOLEAN, p_pesan TEXT) RETURNS VOID AS $$
BEGIN
    IF p_kondisi IS NOT TRUE THEN
        RAISE EXCEPTION 'Cek gagal: %', p_pesan;
    END IF;
END $$ LANGUAGE plpgsql;

-- =====================================================================
-- A. Hasil data dummy
-- =====================================================================
DO $$ BEGIN
    PERFORM pg_temp.cek(NOT EXISTS (SELECT 1 FROM v_cek_integritas), 'v_cek_integritas tidak kosong');
    PERFORM pg_temp.cek((SELECT count(*) FROM invoice) = 8, 'data dummy belum dijalankan (harus 8 invoice)');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('DAT-01', 'Data dummy lengkap dan konsisten (v_cek_integritas kosong)', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    PERFORM pg_temp.cek((SELECT jumlah_kunjungan FROM royalty_card WHERE id_pelanggan = 1) = 3, 'kunjungan Anisa harus 3');
    PERFORM pg_temp.cek((SELECT status FROM voucher WHERE id_pelanggan = 1 AND kode_voucher LIKE 'LOY-%') = 'Terpakai',
                        'voucher LOY Anisa harus Terpakai');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('LOY-03', 'Kunjungan ke-2 menerbitkan voucher LOY 10%, dipakai di kunjungan ke-3', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    PERFORM pg_temp.cek((SELECT count(*) FROM voucher WHERE id_pelanggan = 1 AND kode_voucher LIKE 'REF-%') = 1,
                        'Anisa harus punya tepat 1 voucher REF (dari Eka, bukan dari Fani)');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-03', 'Voucher referral hanya untuk transaksi teman > Rp100.000', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    PERFORM pg_temp.cek((SELECT status FROM invoice WHERE id_booking = 2) = 'Lunas', 'invoice Bella harus Lunas');
    PERFORM pg_temp.cek((SELECT count(*) FROM pembayaran p JOIN invoice i USING (no_invoice) WHERE i.id_booking = 2) = 2,
                        'invoice Bella harus punya 2 pembayaran');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BYR-03', 'Satu invoice boleh dibayar lebih dari sekali', SQLERRM, NULL);
END $$;

-- =====================================================================
-- B. Pelanggan dan referral
-- =====================================================================
DO $$ BEGIN
    INSERT INTO pelanggan (nama, no_telepon) VALUES ('Uji Baru', '089900000001');
    PERFORM pg_temp.cek((SELECT jumlah_kunjungan FROM royalty_card rc JOIN pelanggan p USING (id_pelanggan)
                         WHERE p.no_telepon = '089900000001') = 0, 'royalty card tidak dibuat');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('LOY-01', 'Pelanggan baru otomatis mendapat royalty card (0 kunjungan)', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    INSERT INTO pelanggan (nama, no_telepon, kode_referral) VALUES ('Uji', '089900000002', 'LIM9999');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-01', 'Pelanggan baru tidak boleh langsung punya kode referral', SQLERRM, 'belum mendapat kode referral');
END $$;

DO $$ BEGIN
    UPDATE pelanggan SET kode_referral = 'LIM0003' WHERE id_pelanggan = 3;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-01', 'Kode referral ditolak jika pelanggan belum punya invoice Lunas', SQLERRM, 'belum punya transaksi lunas');
END $$;

DO $$ BEGIN
    UPDATE pelanggan SET kode_referral = 'ANISA' WHERE id_pelanggan = 1;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-07', 'Kode referral yang sudah diberikan tidak dapat diubah', SQLERRM, 'tidak dapat diubah');
END $$;

DO $$ BEGIN
    INSERT INTO pelanggan (nama, no_telepon, id_pengajak) VALUES ('Uji', '089900000003', 3);
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-07', 'Pengajak yang belum punya kode referral tidak bisa mengajak teman', SQLERRM, 'belum bisa mengajak teman');
END $$;

DO $$ BEGIN
    UPDATE pelanggan SET id_pengajak = 2 WHERE id_pelanggan = 6;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-06', 'Teman yang sudah punya pengajak tidak bisa diganti pengajaknya', SQLERRM, 'sudah terhubung dengan pengajak');
END $$;

DO $$ BEGIN
    UPDATE pelanggan SET id_pengajak = 1 WHERE id_pelanggan = 1;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-05', 'Pelanggan tidak boleh mengajak dirinya sendiri', SQLERRM, 'ck_pelanggan_tidak_mengajak_diri');
END $$;

DO $$ BEGIN
    INSERT INTO pelanggan (nama, no_telepon) VALUES ('Uji', '081234567801');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('PEL-04', 'Nomor telepon pelanggan harus unik', SQLERRM, 'pelanggan_no_telepon_key');
END $$;

DO $$ BEGIN
    INSERT INTO pelanggan (nama, no_telepon) VALUES ('Uji', 'abc');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('PEL-01', 'Nomor telepon hanya angka/+ dan 8-20 digit', SQLERRM, 'ck_pelanggan_telepon');
END $$;

-- =====================================================================
-- C. Booking dan time slot
-- =====================================================================
DO $$
DECLARE b INTEGER;
BEGIN
    INSERT INTO booking (id_pelanggan, id_pengguna) VALUES (5, 1) RETURNING id_booking INTO b;
    INSERT INTO detail_booking VALUES (b, 1, 70000);
    PERFORM pesan_slot(b, current_date + 2, '13:00');          -- sudah dipakai booking 9
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BOK-05', 'Time slot yang sudah terisi tidak bisa dipesan lagi', SQLERRM, 'sudah terisi');
END $$;

DO $$
DECLARE b INTEGER;
BEGIN
    INSERT INTO booking (id_pelanggan, id_pengguna) VALUES (5, 1) RETURNING id_booking INTO b;
    INSERT INTO detail_booking VALUES (b, 1, 70000);           -- 90 menit, mulai 20.30
    PERFORM pesan_slot(b, current_date + 6, '20:30');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BOK-04', 'Booking tidak boleh melewati jam tutup studio', SQLERRM, 'melewati jam buka');
END $$;

DO $$
DECLARE b INTEGER;
BEGIN
    INSERT INTO booking (id_pelanggan, id_pengguna) VALUES (5, 1) RETURNING id_booking INTO b;
    INSERT INTO detail_booking VALUES (b, 1, 70000);
    PERFORM pesan_slot(b, current_date - 1, '10:00');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BOK-06', 'Booking tidak boleh dijadwalkan ke waktu yang sudah lewat', SQLERRM, 'sudah lewat');
END $$;

DO $$
DECLARE b INTEGER;
BEGIN
    INSERT INTO booking (id_pelanggan, id_pengguna) VALUES (5, 1) RETURNING id_booking INTO b;
    PERFORM pesan_slot(b, current_date + 7, '10:00');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BOK-02', 'Booking harus punya minimal satu layanan sebelum memesan slot', SQLERRM, 'belum memiliki layanan');
END $$;

DO $$
DECLARE b INTEGER; n INTEGER;
BEGIN
    INSERT INTO booking (id_pelanggan, id_pengguna) VALUES (5, 1) RETURNING id_booking INTO b;
    INSERT INTO detail_booking VALUES (b, 1, 70000), (b, 10, 80000);   -- 90 + 60 = 150 menit
    n := pesan_slot(b, current_date + 7, '10:00');
    PERFORM pg_temp.cek(n = 5, 'harus memakai 5 slot, dapat ' || n);
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BOK-04', 'Booking memakai slot 30 menit sesuai total durasi layanan', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    UPDATE booking SET status = 'Selesai' WHERE id_booking = 9;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('KNF-03', 'Booking harus dikonfirmasi dulu sebelum Selesai', SQLERRM, 'tidak boleh berubah');
END $$;

DO $$ BEGIN
    UPDATE booking SET status = 'Dibatalkan' WHERE id_booking = 1;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('KNF-03', 'Booking Selesai tidak bisa diubah statusnya', SQLERRM, 'tidak boleh berubah');
END $$;

DO $$ BEGIN
    UPDATE booking SET status = 'Terkonfirmasi' WHERE id_booking = 9;
    PERFORM pg_temp.cek((SELECT status FROM booking WHERE id_booking = 9) = 'Terkonfirmasi', 'status tidak berubah');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('KNF-02', 'Ci Dessy mengonfirmasi booking (Menunggu Konfirmasi -> Terkonfirmasi)', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    UPDATE booking SET status = 'Dibatalkan' WHERE id_booking = 10;
    PERFORM pg_temp.cek(NOT EXISTS (SELECT 1 FROM time_slot WHERE id_booking = 10), 'slot belum dilepas');
    PERFORM pg_temp.cek((SELECT count(*) FROM v_slot_kosong
                         WHERE tanggal = current_date + 3 AND jam_mulai IN ('10:00', '10:30', '11:00')) = 3,
                        'slot tidak muncul lagi di v_slot_kosong');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('KNF-04', 'Booking dibatalkan melepas slot agar bisa dipesan orang lain', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    UPDATE booking SET status = 'Selesai' WHERE id_booking = 10;   -- Basic Pedicure 80.000 + Accessories 2.000
    PERFORM pg_temp.cek((SELECT total_tagihan FROM invoice WHERE id_booking = 10) = 82000, 'total invoice harus 82.000');
    PERFORM pg_temp.cek((SELECT status FROM invoice WHERE id_booking = 10) = 'Belum Lunas', 'invoice harus Belum Lunas');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('INV-02', 'Booking Selesai otomatis membuat invoice dari layanan booking', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    INSERT INTO detail_booking VALUES (1, 2, 80000);
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('DAT-01', 'Layanan pada booking Selesai tidak bisa diubah', SQLERRM, 'tidak dapat diubah');
END $$;

DO $$ BEGIN
    UPDATE time_slot SET id_booking = 10 WHERE id_booking = 9;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BOK-05', 'Slot milik booking lain tidak bisa direbut', SQLERRM, 'sudah ditempati');
END $$;

-- =====================================================================
-- D. Invoice dan pembayaran
-- =====================================================================
DO $$ BEGIN
    INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran)
    VALUES (invoice_booking(8), 150000, 'Tunai');               -- sisa tagihan Dinda 100.000
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BYR-04', 'Total pembayaran tidak boleh melebihi tagihan', SQLERRM, 'melebihi tagihan');
END $$;

DO $$ BEGIN
    INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran) VALUES (invoice_booking(8), 100000, 'QRIS');
    PERFORM pg_temp.cek((SELECT status FROM invoice WHERE id_booking = 8) = 'Lunas', 'invoice belum Lunas');
    PERFORM pg_temp.cek((SELECT jumlah_kunjungan FROM royalty_card WHERE id_pelanggan = 4) = 1, 'kunjungan Dinda harus 1');
    PERFORM pg_temp.cek((SELECT kode_referral FROM pelanggan WHERE id_pelanggan = 4) = 'LIM0004', 'kode referral tidak keluar');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BYR-04', 'Lunas otomatis: kunjungan +1 dan kode referral pertama keluar', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran) VALUES (invoice_booking(1), 1000, 'Tunai');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BYR-04', 'Invoice Lunas tidak menerima pembayaran lagi', SQLERRM, 'tidak menerima pembayaran');
END $$;

DO $$ BEGIN
    UPDATE pembayaran SET jumlah_bayar = 1 WHERE no_invoice = invoice_booking(8) AND status = 'Diterima';
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('DAT-02', 'Jumlah pembayaran yang sudah tercatat tidak bisa diubah', SQLERRM, 'tidak boleh diubah');
END $$;

DO $$ BEGIN
    UPDATE pembayaran SET status = 'Dibatalkan' WHERE no_invoice = invoice_booking(1);
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('DAT-02', 'Pembayaran invoice Lunas tidak bisa dibatalkan', SQLERRM, 'tidak dapat dibatalkan');
END $$;

DO $$ BEGIN
    UPDATE invoice SET status = 'Belum Lunas' WHERE id_booking = 1;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('BYR-04', 'Status invoice Lunas bersifat final', SQLERRM, 'sudah lunas');
END $$;

DO $$ BEGIN
    INSERT INTO detail_invoice (no_invoice, id_layanan, harga) VALUES (invoice_booking(1), 4, 2000);
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('INV-04', 'Rincian invoice Lunas tidak bisa diubah', SQLERRM, 'tidak dapat diubah');
END $$;

DO $$
DECLARE v_no VARCHAR;
BEGIN
    -- Soft Tip 50.000 x1 + Accessories 2.000 x10 = 70.000
    v_no := buat_invoice_walkin(9, current_date, ARRAY[5, 4], ARRAY[50000, 2000], ARRAY[1, 10]);
    PERFORM pg_temp.cek((SELECT total_tagihan FROM invoice WHERE no_invoice = v_no) = 70000, 'total walk-in harus 70.000');
    PERFORM pg_temp.cek((SELECT id_booking FROM invoice WHERE no_invoice = v_no) IS NULL, 'walk-in tidak punya booking');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('INV-03', 'Invoice walk-in (tanpa booking) dihitung dari harga x jumlah', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    DELETE FROM invoice WHERE id_booking = 1;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('DAT-02', 'Invoice tidak boleh dihapus', SQLERRM, 'tidak boleh dihapus');
END $$;

DO $$ BEGIN
    DELETE FROM booking WHERE id_booking = 11;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('DAT-02', 'Booking (walau Dibatalkan) tidak boleh dihapus', SQLERRM, 'tidak boleh dihapus');
END $$;

-- =====================================================================
-- E. Voucher dan royalty card
-- =====================================================================
DO $$ BEGIN
    UPDATE invoice SET kode_voucher = (SELECT kode_voucher FROM voucher WHERE kode_voucher LIKE 'REF-%' AND id_pelanggan = 1)
    WHERE id_booking = 8;                                       -- invoice milik Dinda
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('VOU-04', 'Voucher hanya bisa dipakai pemiliknya', SQLERRM, 'bukan milik pelanggan');
END $$;

DO $$
DECLARE v_no VARCHAR;
BEGIN
    v_no := buat_invoice_walkin(1, current_date, ARRAY[1], ARRAY[70000]);
    UPDATE invoice SET kode_voucher = (SELECT kode_voucher FROM voucher WHERE kode_voucher LIKE 'LOY-%' AND id_pelanggan = 1)
    WHERE no_invoice = v_no;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('VOU-05', 'Voucher yang sudah Terpakai tidak bisa dipakai lagi', SQLERRM, 'berstatus Terpakai');
END $$;

DO $$
DECLARE v_no VARCHAR; v_kode VARCHAR;
BEGIN
    SELECT kode_voucher INTO v_kode FROM voucher WHERE kode_voucher LIKE 'REF-%' AND id_pelanggan = 1;
    v_no := buat_invoice_walkin(1, current_date, ARRAY[7, 1], ARRAY[30000, 70000]);   -- 100.000
    UPDATE invoice SET kode_voucher = v_kode WHERE no_invoice = v_no;
    PERFORM pg_temp.cek((SELECT potongan_voucher FROM invoice WHERE no_invoice = v_no) = 10000, 'potongan harus 10.000');
    PERFORM pg_temp.cek((SELECT total_tagihan FROM invoice WHERE no_invoice = v_no) = 90000, 'total harus 90.000');
    PERFORM pg_temp.cek((SELECT status FROM voucher WHERE kode_voucher = v_kode) = 'Terpakai', 'voucher harus Terpakai');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('VOU-03', 'Voucher 10% memotong tagihan dan berubah jadi Terpakai', SQLERRM, NULL);
END $$;

DO $$
DECLARE v_no VARCHAR; v_kode VARCHAR;
BEGIN
    SELECT kode_voucher INTO v_kode FROM voucher WHERE kode_voucher LIKE 'REF-%' AND id_pelanggan = 1;
    UPDATE voucher SET berlaku_sampai = current_date - 1 WHERE kode_voucher = v_kode;
    v_no := buat_invoice_walkin(1, current_date, ARRAY[1], ARRAY[70000]);
    UPDATE invoice SET kode_voucher = v_kode WHERE no_invoice = v_no;
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('VOU-06', 'Voucher lewat 1 tahun ditolak saat dipakai', SQLERRM, 'sudah kedaluwarsa');
END $$;

DO $$
DECLARE n INTEGER;
BEGIN
    UPDATE voucher SET berlaku_sampai = current_date - 1 WHERE kode_voucher LIKE 'REF-%' AND id_pelanggan = 1;
    n := tandai_voucher_kedaluwarsa();
    PERFORM pg_temp.cek(n = 1, 'harus menandai 1 voucher, dapat ' || n);
    PERFORM pg_temp.cek((SELECT status FROM voucher WHERE kode_voucher LIKE 'REF-%' AND id_pelanggan = 1) = 'Kedaluwarsa',
                        'status voucher harus Kedaluwarsa');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('VOU-04', 'tandai_voucher_kedaluwarsa() menandai voucher lewat masa berlaku', SQLERRM, NULL);
END $$;

DO $$
DECLARE v_no VARCHAR;
BEGIN
    -- Gita (diajak Bella) belanja 150.000 lalu lunas
    v_no := buat_invoice_walkin(8, current_date, ARRAY[13], ARRAY[150000]);
    INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran) VALUES (v_no, 150000, 'Tunai');
    PERFORM pg_temp.cek((SELECT id_pelanggan FROM voucher WHERE no_invoice_pemicu = v_no) = 2,
                        'Bella harus dapat voucher referral');
    PERFORM pg_temp.cek((SELECT berlaku_sampai FROM voucher WHERE no_invoice_pemicu = v_no)
                        = (current_date + interval '1 year')::date, 'voucher harus berlaku 1 tahun');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-02', 'Teman lunas > Rp100.000: pengajak dapat voucher 10% berlaku 1 tahun', SQLERRM, NULL);
END $$;

DO $$
DECLARE v_no VARCHAR;
BEGIN
    -- Eka sudah pernah memberi Anisa voucher REF; transaksi Eka berikutnya > 100.000 tidak memberi lagi
    v_no := buat_invoice_walkin(6, current_date, ARRAY[13], ARRAY[150000]);
    INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran) VALUES (v_no, 150000, 'Tunai');
    PERFORM pg_temp.cek((SELECT status FROM invoice WHERE no_invoice = v_no) = 'Lunas', 'invoice Eka harus Lunas');
    PERFORM pg_temp.cek(NOT EXISTS (SELECT 1 FROM voucher WHERE no_invoice_pemicu = v_no),
                        'voucher referral terbit lagi dari teman yang sama');
    PERFORM pg_temp.cek((SELECT count(*) FROM voucher WHERE id_pelanggan = 1 AND kode_voucher LIKE 'REF-%') = 1,
                        'Anisa harus tetap punya 1 voucher REF');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('REF-02', 'Voucher referral hanya 1 kali per teman yang diajak', SQLERRM, NULL);
END $$;

DO $$
DECLARE v_no VARCHAR;
BEGIN
    -- Bella kunjungan ke-2 (walk-in) -> voucher LOY
    v_no := buat_invoice_walkin(2, current_date, ARRAY[1], ARRAY[70000]);
    INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran) VALUES (v_no, 70000, 'Tunai');
    PERFORM pg_temp.cek(EXISTS (SELECT 1 FROM voucher WHERE kode_voucher = 'LOY-' || v_no AND id_pelanggan = 2),
                        'voucher LOY Bella tidak terbit');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('LOY-02', 'Walk-in juga dihitung kunjungan; kunjungan ke-2 dapat voucher', SQLERRM, NULL);
END $$;

DO $$
DECLARE v_no VARCHAR; i INTEGER;
BEGIN
    -- Anisa sudah 3 kunjungan; tambah 8 kunjungan lagi sampai ke-11
    FOR i IN 1..8 LOOP
        v_no := buat_invoice_walkin(1, current_date, ARRAY[1], ARRAY[70000]);
        INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran) VALUES (v_no, 70000, 'Tunai');
    END LOOP;
    PERFORM pg_temp.cek((SELECT jumlah_kunjungan FROM royalty_card WHERE id_pelanggan = 1) = 11, 'kunjungan harus 11');
    PERFORM pg_temp.cek((SELECT count(*) FROM voucher WHERE id_pelanggan = 1 AND kode_voucher LIKE 'LOY-%') = 3,
                        'harus 3 voucher LOY (kunjungan 2, 6, 10), tidak ada untuk ke-11');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('LOY-05', 'Voucher di kunjungan 2, 6, 10; setelah ke-10 tidak ada hadiah lagi', SQLERRM, NULL);
END $$;

-- =====================================================================
-- F. Stok barang
-- =====================================================================
DO $$ BEGIN
    INSERT INTO mutasi_stok (id_barang, jenis, jumlah) VALUES (1, 'Masuk', 6);
    PERFORM pg_temp.cek((SELECT jumlah_stok FROM barang WHERE id_barang = 1) = 40, 'stok Gel Polish harus 40');
    PERFORM pg_temp.cek(NOT EXISTS (SELECT 1 FROM v_cek_integritas), 'stok tidak sama dengan mutasi');
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('STK-03', 'Mutasi stok otomatis memperbarui jumlah stok', SQLERRM, NULL);
END $$;

DO $$ BEGIN
    INSERT INTO mutasi_stok (id_barang, jenis, jumlah) VALUES (3, 'Keluar', 1000);
    RAISE EXCEPTION 'UJI_OK';
EXCEPTION WHEN OTHERS THEN
    PERFORM pg_temp.catat('STK-02', 'Stok tidak boleh minus', SQLERRM, 'barang_jumlah_stok_check');
END $$;

-- =====================================================================
-- Hasil: semua baris harus PASS (baris terakhir = ringkasan)
-- =====================================================================
SELECT no, kode, uraian, hasil, pesan FROM hasil_uji
UNION ALL
SELECT NULL, 'TOTAL',
       count(*) FILTER (WHERE hasil = 'PASS') || ' dari ' || count(*) || ' uji PASS',
       CASE WHEN bool_and(hasil = 'PASS') THEN 'PASS' ELSE 'FAIL' END, NULL
FROM hasil_uji
ORDER BY no NULLS LAST;
