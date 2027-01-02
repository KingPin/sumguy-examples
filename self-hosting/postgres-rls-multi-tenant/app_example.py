"""Per-request tenant scoping with psycopg 3.

Run inside the compose network:
  docker run --rm --network postgres-rls-multi-tenant_default \
    -v "$PWD/app_example.py:/app_example.py:ro" python:3.13-slim \
    sh -c "pip install -q 'psycopg[binary]' && python /app_example.py"
"""
import psycopg

DSN = "host=db dbname=saas user=app_user password=app_user_pw"
ACME = "11111111-1111-1111-1111-111111111111"
GLOBEX = "22222222-2222-2222-2222-222222222222"


def list_projects(conn, tenant_id):
    # One transaction per request. set_config(..., true) is the SET LOCAL
    # equivalent that accepts a bind parameter, and it ends with the transaction.
    with conn.transaction():
        conn.execute("SELECT set_config('app.tenant_id', %s, true)", (tenant_id,))
        return [r[0] for r in conn.execute("SELECT name FROM projects ORDER BY name")]


# autocommit=True so each transaction() block is a real BEGIN/COMMIT, not a
# savepoint inside an implicit transaction.
with psycopg.connect(DSN, autocommit=True) as conn:
    print("acme:  ", list_projects(conn, ACME))
    print("globex:", list_projects(conn, GLOBEX))
    with conn.transaction():
        print("no tenant:", conn.execute("SELECT count(*) FROM projects").fetchone()[0])
    try:
        with conn.transaction():
            conn.execute("SET LOCAL app.tenant_id = %s", (ACME,))
    except psycopg.errors.SyntaxError as e:
        print("SET LOCAL with a parameter:", type(e).__name__, "-", str(e).splitlines()[0])
