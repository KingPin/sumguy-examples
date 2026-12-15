#!/usr/bin/env python3
"""SQLite WAL vs rollback journal: three small demos, stdlib only.

1. A reader holding a read transaction vs a writer trying to commit.
2. Which sidecar files each journal mode leaves on disk.
3. WAL growth while a long-lived reader pins old pages, then a TRUNCATE checkpoint.
"""
import os
import sqlite3
import sys
import tempfile

WORK = tempfile.mkdtemp(prefix="waldemo-")


def connect(path, mode):
    # isolation_level=None: we issue BEGIN/COMMIT ourselves.
    con = sqlite3.connect(path, timeout=0, isolation_level=None)
    con.execute(f"PRAGMA journal_mode={mode}")
    return con


def sidecars(path):
    d, base = os.path.split(path)
    return sorted(f for f in os.listdir(d) if f.startswith(base))


def reader_vs_writer(mode):
    path = os.path.join(WORK, f"{mode.lower()}.db")
    setup = connect(path, mode)
    setup.execute("CREATE TABLE t(id INTEGER PRIMARY KEY, v TEXT)")
    setup.execute("INSERT INTO t(v) VALUES ('before')")
    setup.close()

    reader = connect(path, mode)
    writer = connect(path, mode)
    reader.execute("BEGIN")
    print(f"  reader sees {reader.execute('SELECT count(*) FROM t').fetchone()[0]} row(s), keeps its transaction open")
    try:
        writer.execute("BEGIN")
        writer.execute("INSERT INTO t(v) VALUES ('after')")
        print(f"  writer mid-transaction, files on disk: {sidecars(path)}")
        writer.execute("COMMIT")
        print("  writer COMMIT: ok")
    except sqlite3.OperationalError as e:
        print(f"  writer COMMIT: FAILED ({e})")
        writer.execute("ROLLBACK")
    print(f"  reader still sees {reader.execute('SELECT count(*) FROM t').fetchone()[0]} row(s)")
    reader.execute("COMMIT")
    print(f"  after reader ends, new snapshot sees {reader.execute('SELECT count(*) FROM t').fetchone()[0]} row(s)")
    print(f"  files on disk with connections open: {sidecars(path)}")
    reader.close()
    writer.close()
    print(f"  files on disk after last close: {sidecars(path)}")


def wal_growth(pin_reader):
    path = os.path.join(WORK, f"growth-{pin_reader}.db")
    w = connect(path, "WAL")
    print(f"  wal_autocheckpoint = {w.execute('PRAGMA wal_autocheckpoint').fetchone()[0]} pages, "
          f"journal_size_limit = {w.execute('PRAGMA journal_size_limit').fetchone()[0]}, "
          f"page_size = {w.execute('PRAGMA page_size').fetchone()[0]}")
    w.execute("CREATE TABLE t(id INTEGER PRIMARY KEY, v BLOB)")
    w.execute("INSERT INTO t(v) VALUES (zeroblob(100))")

    reader = connect(path, "WAL")
    if pin_reader:
        reader.execute("BEGIN")
        reader.execute("SELECT count(*) FROM t").fetchone()  # read txn now pins a snapshot

    for _ in range(2000):  # 2000 small commits, ~2 pages each
        w.execute("INSERT INTO t(v) VALUES (randomblob(3000))")
    mb = os.path.getsize(path + "-wal") / 1024 / 1024
    label = "with a reader pinned" if pin_reader else "no long reader"
    print(f"  2000 commits, {label}: -wal is {mb:.1f} MiB")
    if not pin_reader:
        reader.close()
        w.close()
        return
    print(f"  wal_checkpoint(TRUNCATE) with reader still open -> (busy, log, checkpointed) = "
          f"{w.execute('PRAGMA wal_checkpoint(TRUNCATE)').fetchone()}")

    reader.execute("COMMIT")
    print(f"  wal_checkpoint(TRUNCATE) after reader ends      -> (busy, log, checkpointed) = "
          f"{w.execute('PRAGMA wal_checkpoint(TRUNCATE)').fetchone()}")
    print(f"  -wal is now {os.path.getsize(path + '-wal')} bytes")
    reader.close()
    w.close()


def switch_back():
    path = os.path.join(WORK, "growth-True.db")
    a = sqlite3.connect(path, timeout=0, isolation_level=None)
    print(f"  fresh connection, no PRAGMA issued: journal_mode = {a.execute('PRAGMA journal_mode').fetchone()[0]} (sticks in the file)")
    b = sqlite3.connect(path, timeout=0, isolation_level=None)
    b.execute("SELECT 1 FROM t LIMIT 1").fetchone()
    try:
        a.execute("PRAGMA journal_mode=DELETE").fetchone()
        print(f"  switch to DELETE with a 2nd connection open: {a.execute('PRAGMA journal_mode').fetchone()[0]}")
    except sqlite3.OperationalError as e:
        print(f"  switch to DELETE with a 2nd connection open: FAILED ({e})")
    b.close()
    print(f"  switch to DELETE with it closed: {a.execute('PRAGMA journal_mode=DELETE').fetchone()[0]}")
    a.close()
    print(f"  files after switch: {sidecars(path)}")


if __name__ == "__main__":
    print(f"SQLite {sqlite3.sqlite_version}, Python {sys.version.split()[0]}, workdir {WORK}\n")
    for mode in ("DELETE", "WAL"):
        print(f"[1/2] journal_mode={mode}: open reader vs committing writer")
        reader_vs_writer(mode)
        print()
    print("[3] WAL growth: autocheckpoint alone vs a long-lived reader")
    wal_growth(False)
    wal_growth(True)
    print()
    print("[4] journal_mode is persistent; switching back needs exclusive access")
    switch_back()
