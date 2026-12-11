#!/usr/bin/env bash
# Runs every demo from the article against the running container.
# Usage: docker compose up -d --wait && ./test.sh
set -u
ACME=11111111-1111-1111-1111-111111111111
GLOBEX=22222222-2222-2222-2222-222222222222

as() { # as <role> : run stdin through psql as that role
  docker compose exec -T db psql -X -q -U "$1" -d saas -v ON_ERROR_STOP=0 -P pager=off
}
hdr() { printf '\n=== %s ===\n' "$1"; }

hdr "1. app_user, no tenant set: default deny"
as app_user <<SQL
SELECT count(*) AS visible_projects FROM projects;
SQL

hdr "2. SET LOCAL inside a transaction"
as app_user <<SQL
BEGIN;
SET LOCAL app.tenant_id = '$ACME';
SELECT name FROM projects ORDER BY name;
COMMIT;
SQL

hdr "3. WITH CHECK blocks writing another tenant's rows"
as app_user <<SQL
BEGIN;
SET LOCAL app.tenant_id = '$ACME';
INSERT INTO projects (tenant_id, name) VALUES ('$GLOBEX', 'sneaky');
ROLLBACK;
BEGIN;
SET LOCAL app.tenant_id = '$ACME';
UPDATE projects SET tenant_id = '$GLOBEX' WHERE name = 'acme-website';
ROLLBACK;
SQL

hdr "4. USING hides other tenants from UPDATE and DELETE"
docker compose exec -T db psql -X -U app_user -d saas -P pager=off <<SQL
BEGIN;
SET LOCAL app.tenant_id = '$ACME';
UPDATE projects SET name = 'pwned' WHERE name = 'globex-crm';
DELETE FROM projects WHERE name = 'globex-crm';
ROLLBACK;
SQL

hdr "5. SET (session) leaks past COMMIT, SET LOCAL does not"
as app_user <<SQL
BEGIN; SET app.tenant_id = '$ACME'; COMMIT;
SELECT 'after SET + COMMIT' AS step, count(*) FROM projects;
RESET app.tenant_id;
BEGIN; SET LOCAL app.tenant_id = '$ACME'; COMMIT;
SELECT 'after SET LOCAL + COMMIT' AS step, count(*) FROM projects;
SQL

hdr "6. current_setting: NULL before first use, empty string after"
as app_user <<SQL
SELECT quote_nullable(current_setting('app.tenant_id', true)) AS fresh_session;
BEGIN; SET LOCAL app.tenant_id = '$ACME'; COMMIT;
SELECT quote_nullable(current_setting('app.tenant_id', true)) AS after_set_local;
SELECT current_setting('app.tenant_id', true)::uuid AS naive_cast;
SQL

hdr "7. Table owner: FORCE on vs off"
as postgres <<SQL
SET ROLE app_owner;
SELECT 'owner, FORCE on' AS step, count(*) FROM projects;
RESET ROLE;
BEGIN;
ALTER TABLE projects NO FORCE ROW LEVEL SECURITY;
SET LOCAL ROLE app_owner;
SELECT 'owner, FORCE off' AS step, count(*) FROM projects;
ROLLBACK;
SQL

hdr "8. Superuser and BYPASSRLS skip policies entirely"
as postgres <<SQL
SELECT 'postgres (superuser)' AS who, count(*) FROM projects;
SQL
as app_admin <<SQL
SELECT 'app_admin (BYPASSRLS)' AS who, count(*) FROM projects;
SQL

hdr "9. Views: owner rights vs security_invoker"
as app_user <<SQL
BEGIN;
SET LOCAL app.tenant_id = '$ACME';
SELECT 'projects_report (default)' AS view, count(*) FROM projects_report
UNION ALL
SELECT 'projects_report_invoker', count(*) FROM projects_report_invoker;
COMMIT;
SQL

hdr "10. Unique constraints see every tenant's rows"
as app_user <<SQL
BEGIN;
SET LOCAL app.tenant_id = '$ACME';
SELECT count(*) AS visible_domains FROM domains;
INSERT INTO domains VALUES ('crm.globex.example', '$ACME');
ROLLBACK;
SQL

hdr "11. The tenants table is filtered too"
as app_user <<SQL
BEGIN;
SET LOCAL app.tenant_id = '$ACME';
SELECT name FROM tenants;
COMMIT;
SQL

hdr "12. pg_dump as an RLS-bound role"
docker compose exec -T db pg_dump -U app_user -d saas -t projects --data-only 2>&1 | grep '^pg_dump'
echo "--- with --enable-row-security:"
docker compose exec -T db pg_dump -U app_user -d saas -t projects --data-only --enable-row-security 2>&1 | grep -E '^(COPY|[0-9a-f]{8}-|\\\.)' | head -5

hdr "13. EXPLAIN shows the policy as an index condition"
as app_user <<SQL
BEGIN;
SET LOCAL app.tenant_id = '$ACME';
EXPLAIN (COSTS OFF) SELECT * FROM projects;
COMMIT;
SQL

hdr "14. SET LOCAL cannot take a bind parameter, set_config can"
as app_user <<SQL
BEGIN;
SET LOCAL app.tenant_id = \$1 \bind '$ACME' \g
ROLLBACK;
BEGIN;
SELECT set_config('app.tenant_id', \$1, true) IS NOT NULL AS tenant_set \bind '$ACME' \g
SELECT count(*) AS visible_projects FROM projects;
COMMIT;
SQL
