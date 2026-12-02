"""Limielle — aplikasi admin untuk basis data Limielle Nail Art (schema "limielle").

Semua aturan bisnis dijaga oleh trigger di database; aplikasi ini hanya
mengirim perintah dan menampilkan pesan dari database apa adanya.
Jalankan: uvicorn app:app --reload
"""
import os
from contextlib import contextmanager
from datetime import date, time, timedelta
from decimal import Decimal, InvalidOperation
from pathlib import Path
from urllib.parse import urlencode

import psycopg
from dotenv import load_dotenv
from fastapi import FastAPI, Request
from fastapi.responses import RedirectResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from markupsafe import Markup
from psycopg.rows import dict_row

BASE = Path(__file__).resolve().parent
load_dotenv(BASE / ".env")

PENGGUNA = 1  # saat ini hanya Ci Dessy
STATUS_BOOKING = ["Menunggu Konfirmasi", "Terkonfirmasi", "Selesai", "Dibatalkan", "Tidak Hadir"]
METODE = ["Tunai", "Transfer Bank", "QRIS", "E-Wallet", "Lainnya"]
JAM = [time(10 + m // 60, m % 60) for m in range(0, 11 * 60, 30)]  # 10.00 - 20.30
BULAN = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"]
HARI = ["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"]

# Pesan ramah untuk constraint yang pesannya bawaan PostgreSQL (bahasa Inggris).
# Pesan dari trigger (RAISE EXCEPTION) sudah berbahasa Indonesia dan ditampilkan apa adanya.
PESAN_CONSTRAINT = {
    "ck_pelanggan_telepon": "Nomor telepon hanya boleh berisi angka atau +, 8-20 karakter.",
    "ck_pelanggan_tidak_mengajak_diri": "Pelanggan tidak bisa memakai kode referral miliknya sendiri.",
    "pelanggan_no_telepon_key": "Nomor telepon sudah terdaftar untuk pelanggan lain.",
    "layanan_nama_layanan_key": "Nama layanan sudah ada.",
    "barang_nama_barang_key": "Nama barang sudah ada.",
    "barang_jumlah_stok_check": "Stok tidak cukup: jumlah stok tidak boleh minus.",
    "ck_mutasi_jumlah": "Jumlah Masuk/Keluar harus lebih dari 0; Penyesuaian tidak boleh 0.",
    "detail_booking_pkey": "Layanan yang sama dipilih lebih dari sekali.",
    "detail_invoice_pkey": "Layanan yang sama dipilih lebih dari sekali.",
}

app = FastAPI(title="Limielle")
app.mount("/static", StaticFiles(directory=BASE / "static"), name="static")
tpl = Jinja2Templates(directory=BASE / "templates")


def rupiah(v):
    return "Rp " + f"{int(v or 0):,}".replace(",", ".")


def tgl(d):
    return f"{d.day} {BULAN[d.month - 1]} {d.year}" if d else "—"


def hari(d):
    return HARI[d.weekday()] if d else ""


def jam(t):
    return t.strftime("%H.%M") if t else "—"


WARNA = {"Menunggu Konfirmasi": "amber", "Belum Lunas": "amber", "Terkonfirmasi": "gold",
         "Selesai": "sage", "Lunas": "sage", "Tersedia": "sage", "Diterima": "sage",
         "Dibatalkan": "rose", "Tidak Hadir": "rose", "Terpakai": "grey", "Kedaluwarsa": "grey"}


def badge(status):
    return Markup('<span class="badge b-{}">{}</span>').format(WARNA.get(status, "grey"), status)


tpl.env.filters.update(rupiah=rupiah, tgl=tgl, jam=jam, hari=hari)
tpl.env.globals.update(STATUS_BOOKING=STATUS_BOOKING, METODE=METODE, JAM=JAM, badge=badge)


# ---------------------------------------------------------------- database
@contextmanager
def db():
    """Satu koneksi = satu transaksi: commit jika sukses, rollback jika error."""
    with psycopg.connect(host=os.environ["DB_HOST"], port=os.environ["DB_PORT"],
                         user=os.environ["DB_USER"], password=os.environ["DB_PASSWORD"],
                         dbname=os.environ["DB_NAME"], row_factory=dict_row,
                         options="-c search_path=limielle") as conn:
        yield conn


def q(sql, params=None):
    with db() as c:
        return c.execute(sql, params).fetchall()


def q1(sql, params=None):
    with db() as c:
        return c.execute(sql, params).fetchone()


def pesan_error(e: Exception) -> str:
    if isinstance(e, psycopg.Error):
        return PESAN_CONSTRAINT.get(e.diag.constraint_name) or e.diag.message_primary or str(e)
    return str(e)


def go(url, ok=None, err=None):
    params = urlencode({k: v for k, v in (("ok", ok), ("err", err)) if v})
    return RedirectResponse(url + (("&" if "?" in url else "?") + params if params else ""), status_code=303)


def aksi(back, fn):
    """Jalankan fn(conn) dalam satu transaksi. fn mengembalikan (url_tujuan, pesan_sukses)."""
    try:
        with db() as c:
            url, ok = fn(c)
    except (psycopg.Error, ValueError, InvalidOperation) as e:
        return go(back, err=pesan_error(e))
    return go(url or back, ok=ok)


def ubah(c, sql, args, apa):
    """UPDATE satu baris; tolak jika barisnya tidak ada (UPDATE 0 baris tidak memicu error di database)."""
    if not c.execute(sql, args).rowcount:
        raise ValueError(f"{apa} tidak ditemukan.")


def page(request, name, **ctx):
    return tpl.TemplateResponse(request, name, ctx)


def angka(v, nama):
    try:
        return Decimal(str(v).strip())
    except InvalidOperation:
        raise ValueError(f"{nama} harus berupa angka.")


def layanan_terpilih(f):
    """Ambil layanan yang dicentang beserta harga (dan jumlah) dari form."""
    ids = [int(x) for x in f.getlist("layanan")]
    if not ids:
        raise ValueError("Pilih minimal satu layanan.")
    harga = [angka(f.get(f"harga_{i}"), "Harga") for i in ids]
    jumlah = [int(f.get(f"jumlah_{i}") or 1) for i in ids]
    return ids, harga, jumlah


# ================================================================ HALAMAN PELANGGAN
# shortcut: pelanggan dikenali dari nomor telepon saja (tanpa login/OTP); cukup untuk prototipe,
# ganti dengan verifikasi OTP WhatsApp sebelum dipakai sungguhan.
@app.get("/")
def situs_beranda(request: Request):
    return page(request, "situs_beranda.html", layanan=q("SELECT * FROM layanan ORDER BY id_layanan"))


def jam_tersedia(tanggal, n_slot):
    """Jam mulai yang punya n_slot slot kosong berurutan (dan belum lewat) pada tanggal itu."""
    return [r["jam_mulai"] for r in q("""
        SELECT s.jam_mulai FROM v_slot_kosong s
        WHERE s.tanggal = %(t)s
          AND (SELECT count(*) FROM v_slot_kosong k
               WHERE k.tanggal = s.tanggal AND k.jam_mulai >= s.jam_mulai
                 AND k.jam_mulai < s.jam_mulai + make_interval(mins => %(n)s * 30)) = %(n)s
        ORDER BY s.jam_mulai""", {"t": tanggal, "n": n_slot})]


@app.get("/pesan")
def situs_pesan(request: Request, tanggal: date | None = None):
    ids = [int(x) for x in request.query_params.getlist("layanan")]
    layanan = q("SELECT * FROM layanan ORDER BY id_layanan")
    dipilih = [l for l in layanan if l["id_layanan"] in ids]
    durasi = sum(l["durasi_estimasi"] for l in dipilih)
    n_slot = -(-durasi // 30)
    batas = q1("SELECT min(tanggal) AS dari, max(tanggal) AS sampai FROM v_slot_kosong")
    return page(request, "situs_pesan.html", layanan=layanan, ids=ids, dipilih=dipilih, tanggal=tanggal,
                durasi=durasi, total=sum(l["harga_acuan"] for l in dipilih), batas=batas,
                jam=jam_tersedia(tanggal, n_slot) if dipilih and tanggal else [])


@app.post("/pesan")
async def situs_pesan_kirim(request: Request):
    f = await request.form()
    ids = [int(x) for x in f.getlist("layanan")]
    tel = f["no_telepon"].strip()

    def fn(c):
        if not ids:
            raise ValueError("Pilih minimal satu layanan.")
        if not f.get("jam_mulai"):
            raise ValueError("Pilih jam mulai.")
        p = c.execute("SELECT id_pelanggan FROM pelanggan WHERE no_telepon = %s", (tel,)).fetchone()
        if p:  # pelanggan lama: kode referral hanya berlaku untuk pelanggan baru
            idp = p["id_pelanggan"]
        else:
            idp = c.execute("INSERT INTO pelanggan (nama, no_telepon, id_pengajak) VALUES (%s, %s, %s) "
                            "RETURNING id_pelanggan", (f["nama"].strip(), tel, cari_pengajak(c, f.get("kode_referral")))
                            ).fetchone()["id_pelanggan"]
        idb = c.execute("INSERT INTO booking (id_pelanggan, id_pengguna, kanal_booking) VALUES (%s, %s, 'Online') "
                        "RETURNING id_booking", (idp, PENGGUNA)).fetchone()["id_booking"]
        # harga diambil dari database (harga acuan), bukan dari form
        c.execute("""INSERT INTO detail_booking (id_booking, id_layanan, harga_kesepakatan)
                     SELECT %s, id_layanan, harga_acuan FROM layanan WHERE id_layanan = ANY(%s)""", (idb, ids))
        c.execute("SELECT pesan_slot(%s, %s, %s)", (idb, f["tanggal"], f["jam_mulai"]))
        return "/cek?" + urlencode({"no_telepon": tel}), \
            f"Booking #{idb} terkirim. Ci Dessy akan mengonfirmasi lewat WhatsApp."
    back = "/pesan?" + urlencode({"layanan": ids, "tanggal": f.get("tanggal", "")}, doseq=True)
    return aksi(back, fn)


@app.get("/cek")
def situs_cek(request: Request, no_telepon: str = ""):
    p = q1("SELECT * FROM pelanggan WHERE no_telepon = %s", (no_telepon.strip(),)) if no_telepon else None
    ctx = dict(no_telepon=no_telepon, p=p)
    if p:
        i = p["id_pelanggan"]
        ctx.update(kartu=q1("SELECT * FROM v_royalty_card WHERE id_pelanggan = %s", (i,)),
                   booking=q("SELECT * FROM v_jadwal_booking WHERE id_pelanggan = %s "
                             "ORDER BY waktu_pemesanan DESC", (i,)),
                   voucher=q("SELECT * FROM v_voucher_pelanggan WHERE id_pelanggan = %s", (i,)))
    return page(request, "situs_cek.html", **ctx)


@app.post("/cek/batal")
async def situs_batal(request: Request):
    f = await request.form()
    tel = f["no_telepon"].strip()

    def fn(c):
        n = c.execute("""UPDATE booking b SET status = 'Dibatalkan' FROM pelanggan p
                         WHERE b.id_pelanggan = p.id_pelanggan AND p.no_telepon = %s AND b.id_booking = %s""",
                      (tel, f["id_booking"])).rowcount
        if not n:
            raise ValueError("Booking tidak ditemukan.")
        return None, f"Booking #{f['id_booking']} dibatalkan. Jadwalnya kini terbuka untuk orang lain."
    return aksi("/cek?" + urlencode({"no_telepon": tel}), fn)


# ================================================================ HALAMAN ADMIN
# ---------------------------------------------------------------- beranda
@app.get("/admin")
def beranda(request: Request):
    bulan_ini = date.today().strftime("%Y-%m")
    return page(
        request, "beranda.html",
        stat=q1("""SELECT (SELECT count(*) FROM pelanggan) AS pelanggan,
                          (SELECT count(*) FROM booking WHERE status = 'Menunggu Konfirmasi') AS menunggu,
                          (SELECT count(*) FROM v_slot_kosong WHERE tanggal = current_date) AS slot_kosong,
                          (SELECT COALESCE(sum(sisa_tagihan), 0) FROM v_invoice_ringkas
                            WHERE status = 'Belum Lunas') AS piutang"""),
        pendapatan=q1("SELECT * FROM v_pendapatan_bulanan WHERE bulan = %s", (bulan_ini,)),
        menunggu=q("SELECT * FROM v_jadwal_booking WHERE status = 'Menunggu Konfirmasi'"),
        hari_ini=q("""SELECT * FROM v_jadwal_booking WHERE tanggal = current_date
                      AND status IN ('Menunggu Konfirmasi', 'Terkonfirmasi')"""),
        belum_lunas=q("SELECT * FROM v_invoice_ringkas WHERE status = 'Belum Lunas'"),
    )


# ---------------------------------------------------------------- pelanggan
@app.get("/pelanggan")
def pelanggan_list(request: Request, cari: str = ""):
    rows = q("""SELECT p.*, rc.jumlah_kunjungan, pj.nama AS nama_pengajak
                FROM pelanggan p
                JOIN royalty_card rc ON rc.id_pelanggan = p.id_pelanggan
                LEFT JOIN pelanggan pj ON pj.id_pelanggan = p.id_pengajak
                WHERE p.nama ILIKE %(c)s OR p.no_telepon ILIKE %(c)s OR p.kode_referral ILIKE %(c)s
                ORDER BY p.nama""", {"c": f"%{cari}%"})
    return page(request, "pelanggan_list.html", rows=rows, cari=cari)


def cari_pengajak(c, kode):
    kode = (kode or "").strip()
    if not kode:
        return None
    r = c.execute("SELECT id_pelanggan FROM pelanggan WHERE upper(kode_referral) = upper(%s)", (kode,)).fetchone()
    if not r:
        raise ValueError(f"Kode referral {kode} tidak ditemukan. Kode hanya dimiliki pelanggan "
                         "yang sudah pernah transaksi lunas.")
    return r["id_pelanggan"]


@app.post("/pelanggan")
async def pelanggan_tambah(request: Request):
    f = await request.form()

    def fn(c):
        r = c.execute("""INSERT INTO pelanggan (nama, no_telepon, id_pengajak) VALUES (%s, %s, %s)
                         RETURNING id_pelanggan, kode_referral""",
                      (f["nama"].strip(), f["no_telepon"].strip(), cari_pengajak(c, f.get("kode_referral")))
                      ).fetchone()
        return f"/pelanggan/{r['id_pelanggan']}", \
            "Pelanggan ditambahkan. Kode referral diberikan setelah transaksi pertamanya lunas."
    return aksi("/pelanggan", fn)


@app.get("/pelanggan/{id}")
def pelanggan_detail(request: Request, id: int):
    p = q1("""SELECT p.*, pj.nama AS nama_pengajak, pj.kode_referral AS kode_pengajak
              FROM pelanggan p LEFT JOIN pelanggan pj ON pj.id_pelanggan = p.id_pengajak
              WHERE p.id_pelanggan = %s""", (id,))
    if not p:
        return go("/pelanggan", err="Pelanggan tidak ditemukan.")
    return page(request, "pelanggan_detail.html", p=p,
                kartu=q1("SELECT * FROM v_royalty_card WHERE id_pelanggan = %s", (id,)),
                booking=q("SELECT * FROM v_jadwal_booking WHERE id_pelanggan = %s", (id,)),
                invoice=q("SELECT * FROM v_invoice_ringkas WHERE id_pelanggan = %s", (id,)),
                voucher=q("SELECT * FROM v_voucher_pelanggan WHERE id_pelanggan = %s", (id,)),
                teman=q("SELECT * FROM v_referral WHERE id_pengajak = %s", (id,)))


@app.post("/pelanggan/{id}")
async def pelanggan_ubah(request: Request, id: int):
    f = await request.form()

    def fn(c):
        ubah(c, "UPDATE pelanggan SET nama = %s, no_telepon = %s WHERE id_pelanggan = %s",
             (f["nama"].strip(), f["no_telepon"].strip(), id), "Pelanggan")
        if f.get("kode_referral"):
            c.execute("UPDATE pelanggan SET id_pengajak = %s WHERE id_pelanggan = %s",
                      (cari_pengajak(c, f["kode_referral"]), id))
        return None, "Data pelanggan disimpan."
    return aksi(f"/pelanggan/{id}", fn)


# ---------------------------------------------------------------- layanan
@app.get("/layanan")
def layanan_list(request: Request):
    return page(request, "layanan.html", rows=q("SELECT * FROM layanan ORDER BY id_layanan"))


@app.post("/layanan")
async def layanan_simpan(request: Request):
    f = await request.form()
    v = (f["nama_layanan"].strip(), f.get("deskripsi") or None,
         f["harga_acuan"], f["durasi_estimasi"])

    def fn(c):
        if f.get("id_layanan"):
            ubah(c, """UPDATE layanan SET nama_layanan = %s, deskripsi = %s, harga_acuan = %s,
                    durasi_estimasi = %s WHERE id_layanan = %s""", (*v, f["id_layanan"]), "Layanan")
            return None, "Layanan diperbarui."
        c.execute("""INSERT INTO layanan (nama_layanan, deskripsi, harga_acuan, durasi_estimasi)
                     VALUES (%s, %s, %s, %s)""", v)
        return None, "Layanan ditambahkan."
    return aksi("/layanan", fn)


# ---------------------------------------------------------------- jadwal
@app.get("/jadwal")
def jadwal(request: Request, tanggal: date | None = None):
    tanggal = tanggal or date.today()
    slots = q("""SELECT s.*, b.status, p.nama, p.id_pelanggan, (s.tanggal + s.jam_mulai) <= now() AS lewat
                 FROM time_slot s
                 LEFT JOIN booking b ON b.id_booking = s.id_booking
                 LEFT JOIN pelanggan p ON p.id_pelanggan = b.id_pelanggan
                 WHERE s.tanggal = %s ORDER BY s.jam_mulai""", (tanggal,))
    terakhir = q1("SELECT max(tanggal) AS t FROM time_slot")["t"]
    return page(request, "jadwal.html", slots=slots, tanggal=tanggal, terakhir=terakhir,
                kemarin=tanggal - timedelta(days=1), besok=tanggal + timedelta(days=1),
                hari_ini=date.today(), sampai=(terakhir or date.today()) + timedelta(days=30))


@app.post("/jadwal/buat")
async def jadwal_buat(request: Request):
    f = await request.form()

    def fn(c):
        n = c.execute("SELECT buat_time_slot(%s, %s) AS n", (f["dari"], f["sampai"])).fetchone()["n"]
        return f"/jadwal?tanggal={f['dari']}", f"{n} time slot baru dibuat."
    return aksi("/jadwal", fn)


# ---------------------------------------------------------------- booking
@app.get("/booking")
def booking_list(request: Request, status: str = ""):
    sql = "SELECT * FROM v_jadwal_booking" + (" WHERE status = %s" if status else "")
    return page(request, "booking_list.html", rows=q(sql, (status,) if status else None), status=status)


@app.get("/booking/baru")
def booking_baru(request: Request, id_pelanggan: int | None = None,
                 tanggal: date | None = None, jam_mulai: str = ""):
    return page(request, "booking_baru.html",
                pelanggan=q("SELECT id_pelanggan, nama, no_telepon FROM pelanggan ORDER BY nama"),
                layanan=q("SELECT * FROM layanan ORDER BY id_layanan"),
                pilih=id_pelanggan, tanggal=tanggal or date.today() + timedelta(days=1), jam_mulai=jam_mulai)


@app.post("/booking")
async def booking_tambah(request: Request):
    f = await request.form()

    def fn(c):
        ids, harga, _ = layanan_terpilih(f)
        idb = c.execute("""INSERT INTO booking (id_pelanggan, id_pengguna, kanal_booking)
                           VALUES (%s, %s, %s) RETURNING id_booking""",
                        (f["id_pelanggan"], PENGGUNA, f["kanal_booking"])).fetchone()["id_booking"]
        for i, h in zip(ids, harga):
            c.execute("INSERT INTO detail_booking (id_booking, id_layanan, harga_kesepakatan) VALUES (%s, %s, %s)",
                      (idb, i, h))
        n = c.execute("SELECT pesan_slot(%s, %s, %s) AS n", (idb, f["tanggal"], f["jam_mulai"])).fetchone()["n"]
        return f"/booking/{idb}", f"Booking #{idb} dibuat ({n} slot). Status: Menunggu Konfirmasi."
    back = "/booking/baru?" + urlencode({k: f.get(k, "") for k in ("id_pelanggan", "tanggal", "jam_mulai")})
    return aksi(back, fn)


@app.get("/booking/{id}")
def booking_detail(request: Request, id: int):
    b = q1("SELECT * FROM v_jadwal_booking WHERE id_booking = %s", (id,))
    if not b:
        return go("/booking", err="Booking tidak ditemukan.")
    return page(request, "booking_detail.html", b=b,
                detail=q("""SELECT d.*, l.nama_layanan, l.harga_acuan, l.durasi_estimasi
                            FROM detail_booking d JOIN layanan l USING (id_layanan)
                            WHERE d.id_booking = %s ORDER BY l.nama_layanan""", (id,)),
                no_invoice=q1("SELECT invoice_booking(%s) AS n", (id,))["n"])


@app.post("/booking/{id}/status")
async def booking_status(request: Request, id: int):
    f = await request.form()

    def fn(c):
        ubah(c, "UPDATE booking SET status = %s WHERE id_booking = %s", (f["status"], id), f"Booking #{id}")
        if f["status"] == "Selesai":
            no = c.execute("SELECT invoice_booking(%s) AS n", (id,)).fetchone()["n"]
            return f"/invoice/{no}", f"Booking #{id} selesai. Invoice {no} dibuat otomatis."
        return None, f"Status booking #{id}: {f['status']}."
    return aksi(f"/booking/{id}", fn)


# ---------------------------------------------------------------- invoice
@app.get("/invoice")
def invoice_list(request: Request, status: str = ""):
    sql = "SELECT * FROM v_invoice_ringkas" + (" WHERE status = %s" if status else "")
    return page(request, "invoice_list.html", rows=q(sql, (status,) if status else None), status=status)


@app.get("/invoice/walkin")
def walkin_form(request: Request, id_pelanggan: int | None = None):
    return page(request, "walkin.html",
                pelanggan=q("SELECT id_pelanggan, nama, no_telepon FROM pelanggan ORDER BY nama"),
                layanan=q("SELECT * FROM layanan ORDER BY id_layanan"), pilih=id_pelanggan,
                hari_ini=date.today())


@app.post("/invoice/walkin")
async def walkin_tambah(request: Request):
    f = await request.form()

    def fn(c):
        ids, harga, jumlah = layanan_terpilih(f)
        no = c.execute("SELECT buat_invoice_walkin(%s, %s, %s::int[], %s::numeric[], %s::int[], %s) AS n",
                       (f["id_pelanggan"], f["tanggal"], ids, harga, jumlah, PENGGUNA)).fetchone()["n"]
        return f"/invoice/{no}", f"Invoice walk-in {no} dibuat."
    return aksi("/invoice/walkin", fn)


@app.get("/invoice/{no}")
def invoice_detail(request: Request, no: str):
    inv = q1("SELECT * FROM v_invoice_ringkas WHERE no_invoice = %s", (no,))
    if not inv:
        return go("/invoice", err="Invoice tidak ditemukan.")
    return page(request, "invoice_detail.html", inv=inv,
                detail=q("""SELECT d.*, l.nama_layanan FROM detail_invoice d JOIN layanan l USING (id_layanan)
                            WHERE d.no_invoice = %s ORDER BY l.nama_layanan""", (no,)),
                bayar=q("SELECT * FROM pembayaran WHERE no_invoice = %s ORDER BY tanggal_bayar", (no,)),
                voucher=q("""SELECT * FROM voucher WHERE id_pelanggan = %s AND status = 'Tersedia'
                             AND berlaku_sampai >= %s ORDER BY berlaku_sampai""",
                          (inv["id_pelanggan"], inv["tanggal"])))


@app.post("/invoice/{no}/bayar")
async def invoice_bayar(request: Request, no: str):
    f = await request.form()

    def fn(c):
        sql_info = """SELECT i.status, v.kode_voucher, p.kode_referral, vl.kode_voucher AS voucher_loy,
                             rc.jumlah_kunjungan
                      FROM invoice i
                      JOIN pelanggan p ON p.id_pelanggan = i.id_pelanggan
                      JOIN royalty_card rc ON rc.id_pelanggan = i.id_pelanggan
                      LEFT JOIN voucher v ON v.no_invoice_pemicu = i.no_invoice
                      LEFT JOIN voucher vl ON vl.kode_voucher = 'LOY-' || i.no_invoice
                      WHERE i.no_invoice = %s"""
        sebelum = c.execute(sql_info, (no,)).fetchone()
        c.execute("INSERT INTO pembayaran (no_invoice, jumlah_bayar, metode_pembayaran) VALUES (%s, %s, %s)",
                  (no, angka(f["jumlah_bayar"], "Jumlah bayar"), f["metode_pembayaran"]))
        r = c.execute(sql_info, (no,)).fetchone()
        if r["status"] != "Lunas":
            return None, "Pembayaran dicatat."
        msg = "Pembayaran dicatat. Invoice LUNAS, kunjungan royalty card +1."
        if r["kode_referral"] and not sebelum["kode_referral"]:
            msg += f" Pelanggan mendapat kode referral {r['kode_referral']}."
        if r["voucher_loy"]:
            msg += (f" Kunjungan ke-{r['jumlah_kunjungan']}: pelanggan mendapat voucher royalty card "
                    f"{r['voucher_loy']} (10%).")
        if r["kode_voucher"]:
            msg += f" Pengajak mendapat voucher referral {r['kode_voucher']}."
        return None, msg
    return aksi(f"/invoice/{no}", fn)


@app.post("/invoice/{no}/voucher")
async def invoice_voucher(request: Request, no: str):
    f = await request.form()

    def fn(c):
        ubah(c, "UPDATE invoice SET kode_voucher = %s WHERE no_invoice = %s", (f["kode_voucher"], no), f"Invoice {no}")
        return None, f"Voucher {f['kode_voucher']} diterapkan."
    return aksi(f"/invoice/{no}", fn)


@app.post("/invoice/{no}/batal")
def invoice_batal(no: str):
    def fn(c):
        ubah(c, "UPDATE invoice SET status = 'Dibatalkan' WHERE no_invoice = %s", (no,), f"Invoice {no}")
        return None, f"Invoice {no} dibatalkan."
    return aksi(f"/invoice/{no}", fn)


@app.post("/pembayaran/{id}/batal")
async def pembayaran_batal(request: Request, id: int):
    f = await request.form()

    def fn(c):
        ubah(c, "UPDATE pembayaran SET status = 'Dibatalkan' WHERE id_pembayaran = %s", (id,), "Pembayaran")
        return None, "Pembayaran dibatalkan. Catat ulang pembayaran yang benar."
    return aksi(f"/invoice/{f['no_invoice']}", fn)


# ---------------------------------------------------------------- voucher
@app.get("/voucher")
def voucher_list(request: Request):
    return page(request, "voucher.html", rows=q("SELECT * FROM v_voucher_pelanggan"))


@app.post("/voucher/kedaluwarsa")
def voucher_kedaluwarsa():
    def fn(c):
        n = c.execute("SELECT tandai_voucher_kedaluwarsa() AS n").fetchone()["n"]
        return None, f"{n} voucher ditandai Kedaluwarsa."
    return aksi("/voucher", fn)


# ---------------------------------------------------------------- stok
@app.get("/stok")
def stok(request: Request):
    return page(request, "stok.html", barang=q("SELECT * FROM v_stok_barang"),
                mutasi=q("""SELECT m.*, b.nama_barang FROM mutasi_stok m JOIN barang b USING (id_barang)
                            ORDER BY m.id_mutasi DESC LIMIT 50"""))


@app.post("/stok/barang")
async def barang_tambah(request: Request):
    f = await request.form()

    def fn(c):
        c.execute("INSERT INTO barang (nama_barang) VALUES (%s)", (f["nama_barang"].strip(),))
        return None, "Barang ditambahkan. Isi stok lewat mutasi Masuk."
    return aksi("/stok", fn)


@app.post("/stok/mutasi")
async def mutasi_tambah(request: Request):
    f = await request.form()

    def fn(c):
        c.execute("INSERT INTO mutasi_stok (id_barang, jenis, jumlah) VALUES (%s, %s, %s)",
                  (f["id_barang"], f["jenis"], int(f["jumlah"])))
        return None, "Mutasi stok dicatat."
    return aksi("/stok", fn)


# ---------------------------------------------------------------- laporan
@app.get("/laporan")
def laporan(request: Request):
    return page(request, "laporan.html",
                bulanan=q("SELECT * FROM v_pendapatan_bulanan"),
                metode=q("SELECT * FROM v_pendapatan_metode"),
                terlaris=q("SELECT * FROM v_layanan_terlaris"),
                referral=q("SELECT * FROM v_referral"),
                kartu=q("SELECT * FROM v_royalty_card"),
                integritas=q("SELECT * FROM v_cek_integritas"))
