# Backup and restore standard

Page id: backup-standard. Owner: platform team. Reviewed 9 September 2026.

Every site makes one full database dump per day. The schedule, the retention, the backup host and the database port differ per site and are on the site page. There are no company-wide defaults for these four values.

## Before a restore

1. Tell the growers. The wall panel shows no history during a restore.
2. Stop the telemetry service on the site server, so that no new rows arrive.
3. Pick the newest dump that has a checksum file. Verify the checksum.
4. Check that the disk has free space of at least twice the dump size.

## Restore

1. Copy the dump from the backup host of the site to the site server.
2. Create an empty database with a temporary name.
3. Load the dump into the temporary database through the database port of the site.
4. Compare the row count of the climate table with the count in the checksum file.
5. Rename the old database, then rename the temporary database to the live name.
6. Start the telemetry service. Watch the log for two poll intervals.

Keep the old database for seven days, then delete it. If the row counts differ, stop and call the platform team. Never load a dump from one site into the database of another site. The zone numbers overlap, so the mistake is hard to see and hard to undo.

## Monthly test

Site operations restores one dump per month to the test server and records the result. A backup that nobody has restored is only a hope.
