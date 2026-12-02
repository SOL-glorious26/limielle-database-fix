-- =====================================================================
-- 03_view.sql : tampilan (view) untuk laporan dan daftar slot kosong
-- Jalankan setelah 01_skema.sql dan 02_fungsi_trigger.sql
-- Semua view hanya membaca data (SELECT), tidak mengubah tabel apa pun.
-- Sumber: kode anggota ("Code dari anggota/03_view.sql"), disesuaikan:
--   - v_slot_kosong     : nama hari dalam bahasa Indonesia
--   - v_invoice_ringkas : tambah kolom id_pelanggan
--   - v_voucher_pelanggan : tambah kolom id_pelanggan
-- =====================================================================
SET search_path TO limielle;

-- ---------------------------------------------------------------------
-- 1. v_slot_kosong : daftar time slot yang masih bisa dipesan
--    Hanya slot tanpa booking dan belum lewat dari saat ini.
--    Contoh: SELECT * FROM v_slot_kosong WHERE tanggal = current_date + 1;
-- ---------------------------------------------------------------------
CREATE VIEW v_slot_kosong AS
SELECT s.id_slot,
       s.tanggal,
       (ARRAY['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu','Minggu'])
           [extract(isodow FROM s.tanggal)::int] AS hari,   -- nama hari Indonesia, tidak bergantung locale
       s.jam_mulai,
       s.jam_selesai
FROM time_slot s
WHERE s.id_booking IS NULL
  AND (s.tanggal + s.jam_mulai) > now()
ORDER BY s.tanggal, s.jam_mulai;

-- ---------------------------------------------------------------------
-- 2. v_jadwal_booking : jadwal setiap booking sebagai satu baris
--    Slot 30 menit yang berurutan digabung menjadi satu rentang jam,
--    lengkap dengan pelanggan, daftar layanan, dan total harga kesepakatan.
-- ---------------------------------------------------------------------
CREATE VIEW v_jadwal_booking AS
SELECT b.id_booking,
       b.status,
       b.kanal_booking,
       b.waktu_pemesanan,
       p.id_pelanggan,
       p.nama                            AS nama_pelanggan,
       p.no_telepon,
       j.tanggal,
       j.jam_mulai,
       j.jam_selesai,
       j.jumlah_slot,
       l.daftar_layanan,
       l.total_durasi_menit,
       l.total_harga_kesepakatan
FROM booking b
JOIN pelanggan p ON p.id_pelanggan = b.id_pelanggan
LEFT JOIN (
    SELECT id_booking,
           min(tanggal)     AS tanggal,
           min(jam_mulai)   AS jam_mulai,
           max(jam_selesai) AS jam_selesai,
           count(*)         AS jumlah_slot
    FROM time_slot
    WHERE id_booking IS NOT NULL
    GROUP BY id_booking
) j ON j.id_booking = b.id_booking
LEFT JOIN (
    SELECT d.id_booking,
           string_agg(ly.nama_layanan, ', ' ORDER BY ly.nama_layanan) AS daftar_layanan,
           sum(ly.durasi_estimasi)                                    AS total_durasi_menit,
           sum(d.harga_kesepakatan)                                   AS total_harga_kesepakatan
    FROM detail_booking d
    JOIN layanan ly ON ly.id_layanan = d.id_layanan
    GROUP BY d.id_booking
) l ON l.id_booking = b.id_booking
ORDER BY j.tanggal, j.jam_mulai, b.id_booking;

-- ---------------------------------------------------------------------
-- 3. v_invoice_ringkas : status penagihan tiap invoice
--    subtotal, potongan voucher, total tagihan, sudah dibayar, sisa tagihan.
--    Hanya pembayaran berstatus Diterima yang dihitung.
-- ---------------------------------------------------------------------
CREATE VIEW v_invoice_ringkas AS
SELECT i.no_invoice,
       i.tanggal,
       i.status,
       i.id_pelanggan,
       p.nama                                   AS nama_pelanggan,
       CASE WHEN i.id_booking IS NULL THEN 'Walk-in' ELSE 'Booking' END AS asal,
       i.id_booking,
       i.kode_voucher,
       i.total_tagihan + i.potongan_voucher     AS subtotal,
       i.potongan_voucher,
       i.total_tagihan,
       COALESCE(b.sudah_dibayar, 0)             AS sudah_dibayar,
       i.total_tagihan - COALESCE(b.sudah_dibayar, 0) AS sisa_tagihan
FROM invoice i
JOIN pelanggan p ON p.id_pelanggan = i.id_pelanggan
LEFT JOIN (
    SELECT no_invoice, sum(jumlah_bayar) AS sudah_dibayar
    FROM pembayaran
    WHERE status = 'Diterima'
    GROUP BY no_invoice
) b ON b.no_invoice = i.no_invoice
ORDER BY i.tanggal DESC, i.no_invoice DESC;

-- ---------------------------------------------------------------------
-- 4. v_pendapatan_bulanan : laporan pendapatan per bulan
--    Dihitung dari invoice Lunas (pendapatan yang benar-benar terima).
-- ---------------------------------------------------------------------
CREATE VIEW v_pendapatan_bulanan AS
SELECT to_char(i.tanggal, 'YYYY-MM')           AS bulan,
       count(*)                                AS jumlah_invoice_lunas,
       count(*) FILTER (WHERE i.id_booking IS NULL)     AS dari_walkin,
       count(*) FILTER (WHERE i.id_booking IS NOT NULL) AS dari_booking,
       sum(i.total_tagihan + i.potongan_voucher)       AS pendapatan_kotor,
       sum(i.potongan_voucher)                         AS total_potongan_voucher,
       sum(i.total_tagihan)                            AS pendapatan_bersih
FROM invoice i
WHERE i.status = 'Lunas'
GROUP BY to_char(i.tanggal, 'YYYY-MM')
ORDER BY bulan DESC;

-- ---------------------------------------------------------------------
-- 5. v_pendapatan_metode : pendapatan per metode pembayaran
-- ---------------------------------------------------------------------
CREATE VIEW v_pendapatan_metode AS
SELECT metode_pembayaran,
       count(*)          AS jumlah_transaksi,
       sum(jumlah_bayar) AS total_diterima
FROM pembayaran
WHERE status = 'Diterima'
GROUP BY metode_pembayaran
ORDER BY total_diterima DESC;

-- ---------------------------------------------------------------------
-- 6. v_layanan_terlaris : layanan paling sering dipakai (invoice Lunas)
-- ---------------------------------------------------------------------
CREATE VIEW v_layanan_terlaris AS
SELECT ly.id_layanan,
       ly.nama_layanan,
       ly.harga_acuan,
       COALESCE(sum(di.jumlah), 0)              AS jumlah_terjual,
       COALESCE(sum(di.harga * di.jumlah), 0)   AS total_nilai
FROM layanan ly
LEFT JOIN (
    SELECT d.*
    FROM detail_invoice d
    JOIN invoice i ON i.no_invoice = d.no_invoice AND i.status = 'Lunas'
) di ON di.id_layanan = ly.id_layanan
GROUP BY ly.id_layanan, ly.nama_layanan, ly.harga_acuan
ORDER BY jumlah_terjual DESC, ly.nama_layanan;

-- ---------------------------------------------------------------------
-- 7. v_royalty_card : posisi kartu royalti tiap pelanggan [LOY-05]
--    Penghargaan ada di kunjungan ke-2, ke-6, dan ke-10. Setelah ke-10
--    kunjungan tetap dihitung tetapi tidak ada penghargaan lagi.
-- ---------------------------------------------------------------------
CREATE VIEW v_royalty_card AS
SELECT p.id_pelanggan,
       p.nama,
       p.kode_referral,
       rc.jumlah_kunjungan,
       CASE WHEN rc.jumlah_kunjungan >= 10 THEN 10
            WHEN rc.jumlah_kunjungan >= 6  THEN 6
            WHEN rc.jumlah_kunjungan >= 2  THEN 2
       END                                       AS penghargaan_tercapai,
       CASE WHEN rc.jumlah_kunjungan < 2  THEN 2
            WHEN rc.jumlah_kunjungan < 6  THEN 6
            WHEN rc.jumlah_kunjungan < 10 THEN 10
       END                                       AS penghargaan_berikutnya,
       CASE WHEN rc.jumlah_kunjungan < 2  THEN 2  - rc.jumlah_kunjungan
            WHEN rc.jumlah_kunjungan < 6  THEN 6  - rc.jumlah_kunjungan
            WHEN rc.jumlah_kunjungan < 10 THEN 10 - rc.jumlah_kunjungan
       END                                       AS kunjungan_lagi
FROM pelanggan p
JOIN royalty_card rc ON rc.id_pelanggan = p.id_pelanggan
ORDER BY rc.jumlah_kunjungan DESC, p.nama;

-- ---------------------------------------------------------------------
-- 8. v_voucher_pelanggan : voucher beserta status sebenarnya hari ini
--    Voucher Tersedia yang sudah lewat berlaku_sampai ditampilkan sebagai
--    Kedaluwarsa walau tandai_voucher_kedaluwarsa() belum dijalankan.
-- ---------------------------------------------------------------------
CREATE VIEW v_voucher_pelanggan AS
SELECT v.kode_voucher,
       v.id_pelanggan,
       p.nama                         AS pemilik,
       v.nilai_potongan,
       v.dibuat_pada::date            AS tanggal_terbit,
       v.berlaku_sampai,
       v.status                       AS status_tercatat,
       CASE WHEN v.status = 'Tersedia' AND v.berlaku_sampai < current_date
            THEN 'Kedaluwarsa' ELSE v.status END AS status_hari_ini,
       v.no_invoice_pemicu,
       pj.nama                        AS pelanggan_pemicu,
       i2.no_invoice                  AS dipakai_di_invoice
FROM voucher v
JOIN pelanggan p  ON p.id_pelanggan = v.id_pelanggan
LEFT JOIN invoice i1 ON i1.no_invoice = v.no_invoice_pemicu
LEFT JOIN pelanggan pj ON pj.id_pelanggan = i1.id_pelanggan
LEFT JOIN invoice i2 ON i2.kode_voucher = v.kode_voucher
ORDER BY v.berlaku_sampai, v.kode_voucher;

-- ---------------------------------------------------------------------
-- 9. v_referral : siapa mengajak siapa, dan voucher yang dihasilkan
-- ---------------------------------------------------------------------
CREATE VIEW v_referral AS
SELECT pg.id_pelanggan                     AS id_pengajak,
       pg.nama                             AS nama_pengajak,
       pd.id_pelanggan                     AS id_diajak,
       pd.nama                             AS nama_diajak,
       (SELECT count(*) FROM invoice i
         WHERE i.id_pelanggan = pd.id_pelanggan AND i.status = 'Lunas') AS invoice_lunas_diajak,
       (SELECT count(*) FROM voucher v
         WHERE v.id_pelanggan = pg.id_pelanggan
           AND v.no_invoice_pemicu IN (SELECT no_invoice FROM invoice
                                       WHERE id_pelanggan = pd.id_pelanggan)) AS voucher_dihasilkan
FROM pelanggan pd
JOIN pelanggan pg ON pg.id_pelanggan = pd.id_pengajak
ORDER BY pg.nama, pd.nama;

-- ---------------------------------------------------------------------
-- 10. v_stok_barang : stok sistem dibanding hasil seluruh mutasi
--     Aturan integritas bagian 6: jumlah_stok harus sama dengan hasil
--     seluruh MUTASI_STOK. Kolom selisih harus selalu 0.
-- ---------------------------------------------------------------------
CREATE VIEW v_stok_barang AS
SELECT b.id_barang,
       b.nama_barang,
       b.jumlah_stok,
       COALESCE(m.hasil_mutasi, 0)               AS hasil_mutasi,
       b.jumlah_stok - COALESCE(m.hasil_mutasi, 0) AS selisih
FROM barang b
LEFT JOIN (
    SELECT id_barang,
           sum(CASE jenis WHEN 'Keluar' THEN -jumlah ELSE jumlah END) AS hasil_mutasi
    FROM mutasi_stok
    GROUP BY id_barang
) m ON m.id_barang = b.id_barang
ORDER BY b.nama_barang;

-- ---------------------------------------------------------------------
-- 11. v_cek_integritas : pemeriksaan aturan integritas data (bagian 6)
--     Setiap baris adalah satu pelanggaran. View kosong = data konsisten.
-- ---------------------------------------------------------------------
CREATE VIEW v_cek_integritas AS
SELECT 'Stok tidak sama dengan hasil mutasi'                AS masalah,
       'barang ' || id_barang || ' (' || nama_barang || ')' AS objek,
       'stok ' || jumlah_stok || ', mutasi ' || hasil_mutasi AS keterangan
FROM v_stok_barang
WHERE selisih <> 0
UNION ALL
SELECT 'Kunjungan royalty card tidak sama dengan invoice lunas',
       'pelanggan ' || rc.id_pelanggan,
       'kartu ' || rc.jumlah_kunjungan || ', invoice lunas ' || COALESCE(i.n, 0)
FROM royalty_card rc
LEFT JOIN (
    SELECT id_pelanggan, count(*) AS n FROM invoice WHERE status = 'Lunas' GROUP BY id_pelanggan
) i ON i.id_pelanggan = rc.id_pelanggan
WHERE rc.jumlah_kunjungan <> COALESCE(i.n, 0)
UNION ALL
SELECT 'Invoice Lunas tetapi pembayaran tidak pas',
       'invoice ' || i.no_invoice,
       'tagihan ' || i.total_tagihan || ', dibayar ' || COALESCE(b.s, 0)
FROM invoice i
LEFT JOIN (
    SELECT no_invoice, sum(jumlah_bayar) AS s FROM pembayaran WHERE status = 'Diterima' GROUP BY no_invoice
) b ON b.no_invoice = i.no_invoice
WHERE i.status = 'Lunas' AND i.total_tagihan <> COALESCE(b.s, 0);
