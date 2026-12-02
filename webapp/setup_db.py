"""Membuat database aplikasi dan menjalankan 01_skema, 02_fungsi_trigger, 03_view.

Pemakaian:
    python setup_db.py           # buat database + schema (ditolak jika schema sudah ada)
    python setup_db.py --reset   # HAPUS semua data lalu buat ulang dari nol
"""
import os
import sys
from pathlib import Path

import psycopg
from dotenv import load_dotenv

load_dotenv(Path(__file__).with_name(".env"))
SQL_DIR = Path(__file__).resolve().parent.parent / "database"
SQL_FILES = ["01_skema.sql", "02_fungsi_trigger.sql", "03_view.sql"]
DB = os.environ["DB_NAME"]
CONN = dict(host=os.environ["DB_HOST"], port=os.environ["DB_PORT"],
            user=os.environ["DB_USER"], password=os.environ["DB_PASSWORD"])

# Daftar layanan & harga acuan dari pricelist limielle.com/id.
# Durasi selain Basic Manicure/Pedicure masih perkiraan tim.
LAYANAN = [
    ("Basic Manicure", "Cuticle care, gel polish polos/glitter, vitamin oil, moisturizer", 70000, 90),
    ("Basic Pedicure", "Cuticle care, gel polish polos/glitter, vitamin oil, moisturizer", 80000, 60),
    ("Blink Manicure", "Cuticle care, gel polish cateye/glazed, vitamin oil, moisturizer", 90000, 90),
    ("Accessories", "Aksesori kuku, harga per buah (mulai dari)", 2000, 15),
    ("Soft Tip Extension", "Perpanjangan kuku soft tip", 50000, 30),
    ("Half Tip Extension", "Perpanjangan kuku half tip", 120000, 60),
    ("Remove Gel", "Melepas gel polish (mulai dari)", 30000, 30),
    ("Remove Extension", "Melepas extension (mulai dari)", 50000, 30),
    ("Extra Overlay", "Lapisan tambahan (mulai dari)", 25000, 30),
    ("Classic Art", "Doting, lining, glitter, simple shape (mulai dari)", 80000, 60),
    ("Signature Art", "French, gradation, easy marble, simple chrome (mulai dari)", 110000, 60),
    ("Atelier Art", "Emboss 3D chrome, simple 3D, simple painting (mulai dari)", 130000, 90),
    ("Lumiere Art", "Monet art, flower/character/cartoon painting, 3D character", 150000, 120),
]


def main() -> None:
    reset = "--reset" in sys.argv

    with psycopg.connect(dbname="postgres", autocommit=True, **CONN) as conn:
        if not conn.execute("SELECT 1 FROM pg_database WHERE datname = %s", (DB,)).fetchone():
            conn.execute(f'CREATE DATABASE "{DB}"')
            print(f"Database {DB} dibuat.")

    with psycopg.connect(dbname=DB, **CONN) as conn:
        sudah_ada = conn.execute("SELECT to_regclass('limielle.pelanggan') IS NOT NULL").fetchone()[0]
        if sudah_ada and not reset:
            sys.exit(f"Schema limielle di database {DB} sudah ada. "
                     "Jalankan dengan --reset untuk MENGHAPUS semua data dan membuat ulang.")

        for name in SQL_FILES:
            conn.execute((SQL_DIR / name).read_text(encoding="utf-8"))
            print(f"OK  {name}")

        conn.execute("SET search_path TO limielle")
        conn.execute("INSERT INTO pengguna (nama) VALUES ('Ci Dessy')")
        with conn.cursor() as cur:
            cur.executemany("INSERT INTO layanan (nama_layanan, deskripsi, harga_acuan, durasi_estimasi) "
                            "VALUES (%s, %s, %s, %s)", LAYANAN)
        n = conn.execute("SELECT buat_time_slot(current_date, current_date + 30)").fetchone()[0]
        print(f"OK  data awal: 1 pengguna, {len(LAYANAN)} layanan, {n} time slot (30 hari ke depan)")


if __name__ == "__main__":
    main()
