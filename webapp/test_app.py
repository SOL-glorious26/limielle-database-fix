"""Uji alur lengkap aplikasi pada database terpisah (limielle_app_test).

Jalankan: python test_app.py
Database uji dibuat ulang setiap kali; database aplikasi (DB_NAME di .env) tidak disentuh.
"""
import os
import sys
from datetime import date, timedelta
from urllib.parse import parse_qs, urlparse

os.environ["DB_NAME"] = "limielle_app_test"  # sebelum import: load_dotenv tidak menimpa env yang sudah ada
sys.argv = ["setup_db.py", "--reset"]
import setup_db  # noqa: E402

setup_db.main()

from fastapi.testclient import TestClient  # noqa: E402

import psycopg  # noqa: E402

from app import app, db, q1  # noqa: E402

c = TestClient(app)
gagal = 0


def post(url, data):
    r = c.post(url, data=data, follow_redirects=False)
    assert r.status_code == 303, (url, r.status_code, r.text[:500])
    loc = urlparse(r.headers["location"])
    qs = parse_qs(loc.query)
    return loc.path, qs.get("ok", [None])[0], qs.get("err", [None])[0]


def cek(nama, kondisi, info=""):
    global gagal
    print(("PASS " if kondisi else "FAIL ") + nama + ("" if kondisi else f"  -> {info}"))
    gagal += not kondisi


besok = (date.today() + timedelta(days=1)).isoformat()

def kode(idp):
    return q1("SELECT kode_referral FROM pelanggan WHERE id_pelanggan = %s", (idp,))["kode_referral"]


def tolak_sql(nama, sql, kata):
    try:
        with db() as conn:
            conn.execute(sql)
        cek(nama, False, "perintah diterima")
    except psycopg.Error as e:
        cek(nama, kata in (e.diag.message_primary or ""), e.diag.message_primary)


# pelanggan + referral [REF-01]: kode referral baru keluar setelah invoice pertama Lunas
_, ok, err = post("/pelanggan", {"nama": "Anastasia Putri", "no_telepon": "081234560001"})
cek("tambah pelanggan: belum punya kode referral", ok and kode(1) is None, err)
_, ok, err = post("/pelanggan", {"nama": "X", "no_telepon": "0899999998", "kode_referral": "LIM0001"})
cek("tolak kode referral pelanggan yang belum pernah lunas", err and "tidak ditemukan" in err, ok)
tolak_sql("tolak isi kode manual sebelum lunas (SQL)",
          "UPDATE pelanggan SET kode_referral = 'LIMX' WHERE id_pelanggan = 1", "belum punya transaksi lunas")
path, ok, err = post("/invoice/walkin", {"id_pelanggan": 1, "tanggal": date.today().isoformat(), "layanan": ["7"],
                                         "harga_7": "30000"})
no0 = path.rsplit("/", 1)[1]
_, ok, err = post(f"/invoice/{no0}/bayar", {"jumlah_bayar": "30000", "metode_pembayaran": "Tunai"})
cek("invoice pertama lunas -> kode referral LIM0001", ok and "kode referral LIM0001" in ok and kode(1) == "LIM0001", ok or err)
tolak_sql("tolak ubah kode referral (SQL)",
          "UPDATE pelanggan SET kode_referral = 'LIM9999' WHERE id_pelanggan = 1", "tidak dapat diubah")
_, ok, err = post("/pelanggan", {"nama": "Elvina", "no_telepon": "081234560002", "kode_referral": "lim0001"})
cek("tambah pelanggan dengan kode referral", ok and q1("SELECT id_pengajak FROM pelanggan WHERE id_pelanggan = 2")
    ["id_pengajak"] == 1, err)
_, ok, err = post("/pelanggan/1", {"nama": "Anastasia Putri", "no_telepon": "081234560001", "kode_referral": "LIM0001"})
cek("tolak memakai kode referral sendiri", err and "miliknya sendiri" in err, ok)
# INSERT yang gagal tetap memakai nomor id; diletakkan setelah Elvina agar Elvina tetap id 2
tolak_sql("tolak pengajak yang belum punya kode (SQL)",
          "INSERT INTO pelanggan (nama, no_telepon, id_pengajak) VALUES ('Y', '0899999997', 2)", "belum punya kode referral")
tolak_sql("tolak pelanggan baru diisi kode manual (SQL)",
          "INSERT INTO pelanggan (nama, no_telepon, kode_referral) VALUES ('Y', '0899999996', 'LIMX')",
          "belum mendapat kode referral")
_, ok, err = post("/pelanggan", {"nama": "X", "no_telepon": "081234560002"})
cek("tolak nomor telepon ganda", err and "sudah terdaftar" in err, ok)
_, ok, err = post("/pelanggan", {"nama": "X", "no_telepon": "abc"})
cek("tolak nomor telepon tidak valid", err and "angka" in err, ok)
_, ok, err = post("/pelanggan", {"nama": "X", "no_telepon": "0899999999", "kode_referral": "LIM9999"})
cek("tolak kode referral tidak dikenal", err and "tidak ditemukan" in err, ok)

# booking Elvina (id 2): Signature Art 110rb (60 mnt) + Soft Tip 50rb (30 mnt) = 3 slot
path, ok, err = post("/booking", {"id_pelanggan": 2, "kanal_booking": "Online", "tanggal": besok, "jam_mulai": "10:00",
                                  "layanan": ["11", "5"], "harga_11": "110000", "harga_5": "50000"})
cek("buat booking (3 slot)", ok and "3 slot" in ok, err)
idb = int(path.rsplit("/", 1)[1])
_, ok, err = post("/booking", {"id_pelanggan": 1, "kanal_booking": "WhatsApp", "tanggal": besok, "jam_mulai": "10:30",
                               "layanan": ["1"], "harga_1": "70000"})
cek("tolak slot bentrok", err and "sudah terisi" in err, ok)
cek("booking gagal tidak meninggalkan data", q1("SELECT count(*) AS n FROM booking")["n"] == 1)
_, ok, err = post("/booking", {"id_pelanggan": 1, "kanal_booking": "Online", "tanggal": besok, "jam_mulai": "10:00"})
cek("tolak booking tanpa layanan", err and "minimal satu" in err, ok)

_, ok, err = post(f"/booking/{idb}/status", {"status": "Selesai"})
cek("tolak status loncat Menunggu -> Selesai", err and "tidak boleh berubah" in err, ok)
_, ok, err = post(f"/booking/{idb}/status", {"status": "Terkonfirmasi"})
cek("konfirmasi booking", ok, err)
path, ok, err = post(f"/booking/{idb}/status", {"status": "Selesai"})
cek("selesai -> invoice otomatis", ok and path.startswith("/invoice/INV-"), err)
no = path.rsplit("/", 1)[1]
cek("total invoice 160.000", q1("SELECT total_tagihan FROM invoice WHERE no_invoice = %s", (no,))["total_tagihan"] == 160000)

# pembayaran
_, ok, err = post(f"/invoice/{no}/bayar", {"jumlah_bayar": "200000", "metode_pembayaran": "Tunai"})
cek("tolak bayar melebihi tagihan", err and "melebihi" in err, ok)
_, ok, err = post(f"/invoice/{no}/bayar", {"jumlah_bayar": "60000", "metode_pembayaran": "Tunai"})
cek("bayar sebagian", ok == "Pembayaran dicatat.", err)
_, ok, err = post(f"/invoice/{no}/bayar", {"jumlah_bayar": "100000", "metode_pembayaran": "QRIS"})
cek("lunas + kode referral pelanggan + voucher referral untuk pengajak", ok and "LUNAS" in ok and "LIM0002" in ok and "REF-" in ok, ok or err)
cek("royalty card Elvina = 1", q1("SELECT jumlah_kunjungan FROM royalty_card WHERE id_pelanggan = 2")["jumlah_kunjungan"] == 1)
idp = q1("SELECT min(id_pembayaran) AS i FROM pembayaran WHERE no_invoice = %s", (no,))["i"]
_, ok, err = post(f"/pembayaran/{idp}/batal", {"no_invoice": no})
cek("tolak batal pembayaran pada invoice lunas", err and "sudah Lunas" in err, ok)

# walk-in Anastasia + voucher
path, ok, err = post("/invoice/walkin", {"id_pelanggan": 1, "tanggal": date.today().isoformat(), "layanan": ["1", "4"],
                                         "harga_1": "70000", "harga_4": "2000", "jumlah_4": "5"})
cek("invoice walk-in (70.000 + 5 x 2.000)", ok, err)
no2 = path.rsplit("/", 1)[1]
kv = q1("SELECT kode_voucher FROM voucher WHERE kode_voucher LIKE 'REF-%%'")["kode_voucher"]
_, ok, err = post(f"/invoice/{no2}/voucher", {"kode_voucher": kv})
cek("terapkan voucher 10%", ok and q1("SELECT total_tagihan FROM invoice WHERE no_invoice = %s", (no2,))["total_tagihan"] == 72000, err)
_, ok, err = post(f"/invoice/{no2}/bayar", {"jumlah_bayar": "10000", "metode_pembayaran": "Tunai"})
idp2 = q1("SELECT max(id_pembayaran) AS i FROM pembayaran")["i"]
_, ok, err = post(f"/pembayaran/{idp2}/batal", {"no_invoice": no2})
cek("batalkan pembayaran salah input", ok, err)

# [LOY-03] kunjungan ke-2 lunas -> voucher royalty card 10% untuk kunjungan berikutnya
cek("kunjungan ke-1 belum dapat voucher royalty card",
    q1("SELECT count(*) AS n FROM voucher WHERE kode_voucher LIKE 'LOY-%%'")["n"] == 0)
_, ok, err = post(f"/invoice/{no2}/bayar", {"jumlah_bayar": "72000", "metode_pembayaran": "QRIS"})
v = q1("SELECT * FROM voucher WHERE kode_voucher = %s", (f"LOY-{no2}",))
cek("kunjungan ke-2 lunas -> voucher LOY 10% Tersedia, berlaku 1 tahun",
    ok and "Kunjungan ke-2" in ok and v and v["id_pelanggan"] == 1 and v["nilai_potongan"] == 10
    and v["status"] == "Tersedia" and v["no_invoice_pemicu"] is None
    and v["berlaku_sampai"] == date.today().replace(year=date.today().year + 1), ok or err)
path, ok, err = post("/invoice/walkin", {"id_pelanggan": 1, "tanggal": date.today().isoformat(), "layanan": ["7"],
                                         "harga_7": "30000"})
no_loy = path.rsplit("/", 1)[1]
_, ok, err = post(f"/invoice/{no_loy}/voucher", {"kode_voucher": f"LOY-{no2}"})
cek("voucher royalty card dipakai di kunjungan berikutnya (30.000 -> 27.000)",
    ok and q1("SELECT total_tagihan FROM invoice WHERE no_invoice = %s", (no_loy,))["total_tagihan"] == 27000, err)
_, ok, err = post(f"/invoice/{no_loy}/bayar", {"jumlah_bayar": "27000", "metode_pembayaran": "Tunai"})
cek("kunjungan ke-3 lunas -> tidak ada voucher royalty card baru",
    ok and "Kunjungan ke-" not in ok and q1("SELECT count(*) AS n FROM voucher WHERE kode_voucher LIKE 'LOY-%%'")["n"] == 1,
    ok or err)

# booking batal melepas slot
path, ok, err = post("/booking", {"id_pelanggan": 1, "kanal_booking": "Online", "tanggal": besok, "jam_mulai": "15:00",
                                  "layanan": ["2"], "harga_2": "80000"})
idb2 = int(path.rsplit("/", 1)[1])
post(f"/booking/{idb2}/status", {"status": "Dibatalkan"})
cek("batal melepas slot", q1("SELECT count(*) AS n FROM time_slot WHERE id_booking = %s", (idb2,))["n"] == 0)

# stok
post("/stok/barang", {"nama_barang": "Gel polish nude"})
_, ok, err = post("/stok/mutasi", {"id_barang": 1, "jenis": "Masuk", "jumlah": "5"})
cek("mutasi masuk", ok, err)
_, ok, err = post("/stok/mutasi", {"id_barang": 1, "jenis": "Keluar", "jumlah": "9"})
cek("tolak stok minus", err and "minus" in err, ok)

# layanan & jadwal
_, ok, err = post("/layanan", {"id_layanan": 1, "nama_layanan": "Basic Manicure", "deskripsi": "", "harga_acuan": "75000",
                               "durasi_estimasi": "90"})
cek("ubah harga layanan", ok, err)
_, ok, err = post("/jadwal/buat", {"dari": date.today().isoformat(), "sampai": (date.today() + timedelta(days=40)).isoformat()})
cek("buka jadwal baru", ok, err)

# situs pelanggan: booking online
lusa = (date.today() + timedelta(days=2)).isoformat()
r = c.get(f"/pesan?layanan=13&tanggal={lusa}")  # Lumiere Art 120 mnt = 4 slot
cek("jam tersedia: 10.00 ada, 19.00 tidak cukup untuk 4 slot",
    'value="10:00"' in r.text and 'value="19:00"' not in r.text)
path, ok, err = post("/pesan", {"layanan": ["13"], "tanggal": lusa, "jam_mulai": "10:00", "nama": "Clara",
                                "no_telepon": "081234560099", "kode_referral": "LIM0002", "harga_13": "1"})
cek("booking online pelanggan baru + referral", ok and path == "/cek", err)
b = q1("""SELECT b.status, b.kanal_booking, d.harga_kesepakatan, p.id_pengajak FROM booking b
          JOIN detail_booking d USING (id_booking) JOIN pelanggan p USING (id_pelanggan)
          WHERE p.no_telepon = '081234560099'""")
cek("booking online: Menunggu Konfirmasi, kanal Online, harga dari DB, pengajak tersimpan",
    b["status"] == "Menunggu Konfirmasi" and b["kanal_booking"] == "Online" and b["harga_kesepakatan"] == 150000
    and b["id_pengajak"] == 2, b)
_, ok, err = post("/pesan", {"layanan": ["1"], "tanggal": lusa, "jam_mulai": "11:00", "nama": "Nama lain",
                             "no_telepon": "081234560099"})
cek("tolak slot yang sudah diambil booking online", err and "sudah terisi" in err, ok)
path, ok, err = post("/pesan", {"layanan": ["1"], "tanggal": lusa, "jam_mulai": "14:00", "nama": "Nama lain",
                                "no_telepon": "081234560099"})
cek("pelanggan lama dikenali dari nomor", ok and q1("SELECT count(*) AS n FROM pelanggan WHERE no_telepon = "
                                                   "'081234560099'")["n"] == 1, err)
r = c.get("/cek?no_telepon=081234560099")
cek("cek booking menampilkan 2 booking + kode referral", r.text.count("Menunggu Konfirmasi") >= 2 and "LIM" in r.text)
idb3 = q1("SELECT max(id_booking) AS i FROM booking")["i"]
_, ok, err = post("/cek/batal", {"no_telepon": "081234560001", "id_booking": idb3})
cek("tolak batal booking milik orang lain", err and "tidak ditemukan" in err, ok)
_, ok, err = post("/cek/batal", {"no_telepon": "081234560099", "id_booking": idb3})
cek("pelanggan membatalkan booking sendiri", ok, err)
_, ok, err = post("/booking/999999/status", {"status": "Terkonfirmasi"})
cek("tolak ubah status booking yang tidak ada", not ok and err and "tidak ditemukan" in err, ok)
_, ok, err = post("/pembayaran/999999/batal", {"no_invoice": "INV-TIDAK-ADA"})
cek("tolak batal pembayaran yang tidak ada", not ok and err and "tidak ditemukan" in err, ok)

# semua halaman tampil
for url in ["/", "/pesan", "/cek", "/admin", "/pelanggan", "/pelanggan/1", "/pelanggan/2", "/layanan", "/jadwal", f"/jadwal?tanggal={besok}",
            "/booking", "/booking?status=Selesai", "/booking/baru", f"/booking/{idb}", f"/booking/{idb2}",
            "/invoice", "/invoice/walkin", f"/invoice/{no}", f"/invoice/{no2}", "/voucher", "/stok", "/laporan"]:
    r = c.get(url)
    cek(f"GET {url}", r.status_code == 200, r.status_code)
cek("laporan: data konsisten", "Semua data konsisten" in c.get("/laporan").text)

print(f"\n{'SEMUA LULUS' if not gagal else f'{gagal} GAGAL'}")
sys.exit(1 if gagal else 0)
