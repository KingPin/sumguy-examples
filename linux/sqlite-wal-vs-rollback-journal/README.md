# SQLite WAL vs the rollback journal

Companion code for [SQLite WAL Mode vs the Rollback Journal](https://sumguy.com/sqlite-wal-vs-rollback-journal/).

`demo.py` runs four small experiments against throwaway databases in a temp directory:

1. **Reader vs writer, `journal_mode=DELETE`**: a reader holds a read transaction; the writer's `COMMIT` fails with `database is locked`.
2. **Reader vs writer, `journal_mode=WAL`**: same setup; the writer commits, the reader keeps its old snapshot.
3. **WAL growth**: 2000 small commits with and without a long-lived reader, then `PRAGMA wal_checkpoint(TRUNCATE)` before and after the reader ends.
4. **Persistence**: `journal_mode=WAL` survives into a fresh connection; switching back to `DELETE` fails while a second connection is open.

It also prints the sidecar files (`-journal`, `-wal`, `-shm`) on disk at each step.

## Prerequisites

- Python 3 (stdlib `sqlite3` only, nothing to install)
- A local disk for the temp directory (WAL does not work on network filesystems)

Tested with Python 3.14.10 and SQLite 3.54.1 on Linux. Connections use `timeout=0`, so lock conflicts fail at once instead of waiting.

## Run

```bash
python3 demo.py
```

## Expected output (SQLite 3.54.1)

```text
[1/2] journal_mode=DELETE: open reader vs committing writer
  writer mid-transaction, files on disk: ['delete.db', 'delete.db-journal']
  writer COMMIT: FAILED (database is locked)

[1/2] journal_mode=WAL: open reader vs committing writer
  writer mid-transaction, files on disk: ['wal.db', 'wal.db-shm', 'wal.db-wal']
  writer COMMIT: ok
  reader still sees 1 row(s)
  after reader ends, new snapshot sees 2 row(s)

[3] WAL growth: autocheckpoint alone vs a long-lived reader
  2000 commits, no long reader: -wal is 3.9 MiB
  2000 commits, with a reader pinned: -wal is 23.9 MiB
  wal_checkpoint(TRUNCATE) with reader still open -> (busy, log, checkpointed) = (1, 6076, 3)
  wal_checkpoint(TRUNCATE) after reader ends      -> (busy, log, checkpointed) = (0, 0, 0)

[4] journal_mode is persistent; switching back needs exclusive access
  switch to DELETE with a 2nd connection open: FAILED (database is locked)
  switch to DELETE with it closed: delete
```

File sizes and frame counts vary a little between runs (the rows are `randomblob`). Output trimmed; run it for the full listing.
