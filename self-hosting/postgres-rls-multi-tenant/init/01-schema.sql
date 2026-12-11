-- Roles: app_owner owns the tables (runs migrations), app_user is what the
-- application connects as. Neither is a superuser, neither has BYPASSRLS.
CREATE ROLE app_owner NOLOGIN;
CREATE ROLE app_user LOGIN PASSWORD 'app_user_pw' NOBYPASSRLS;
CREATE ROLE app_admin LOGIN PASSWORD 'app_admin_pw' BYPASSRLS;

GRANT USAGE, CREATE ON SCHEMA public TO app_owner;
GRANT USAGE ON SCHEMA public TO app_user, app_admin;
SET ROLE app_owner;

CREATE TABLE tenants (
    id   uuid PRIMARY KEY,
    name text NOT NULL
);

CREATE TABLE projects (
    id        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tenant_id uuid NOT NULL REFERENCES tenants(id),
    name      text NOT NULL,
    UNIQUE (tenant_id, name)
);
CREATE INDEX projects_tenant_id_idx ON projects (tenant_id);

INSERT INTO tenants VALUES
  ('11111111-1111-1111-1111-111111111111', 'acme'),
  ('22222222-2222-2222-2222-222222222222', 'globex');

INSERT INTO projects (tenant_id, name) VALUES
  ('11111111-1111-1111-1111-111111111111', 'acme-website'),
  ('11111111-1111-1111-1111-111111111111', 'acme-billing'),
  ('22222222-2222-2222-2222-222222222222', 'globex-crm');

-- Turn RLS on. FORCE makes the policies apply to the table owner too.
ALTER TABLE projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE projects FORCE ROW LEVEL SECURITY;

-- One policy covers SELECT, INSERT, UPDATE, DELETE.
-- USING filters rows you can see/touch; WITH CHECK validates rows you write.
-- current_setting(..., true) returns NULL (or '') instead of erroring when unset;
-- NULLIF turns '' into NULL so the uuid cast cannot blow up. NULL matches nothing.
CREATE POLICY tenant_isolation ON projects
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)
    WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- Tenants get RLS too, or every customer can list every other customer.
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY;
ALTER TABLE tenants FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_self ON tenants
    USING (id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

-- Custom domains with a GLOBAL unique constraint (a hostname can only
-- belong to one tenant). Used to show that constraint checks ignore RLS.
CREATE TABLE domains (
    hostname  text PRIMARY KEY,
    tenant_id uuid NOT NULL REFERENCES tenants(id)
);
INSERT INTO domains VALUES ('crm.globex.example', '22222222-2222-2222-2222-222222222222');
ALTER TABLE domains ENABLE ROW LEVEL SECURITY;
ALTER TABLE domains FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON domains
    USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid)
    WITH CHECK (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::uuid);

GRANT SELECT, INSERT, UPDATE, DELETE ON projects TO app_user, app_admin;
GRANT SELECT ON tenants TO app_user, app_admin;
-- pg_dump reads the identity sequence's state, so it needs SELECT on it.
GRANT SELECT ON SEQUENCE projects_id_seq TO app_user, app_admin;
GRANT SELECT, INSERT ON domains TO app_user, app_admin;

RESET ROLE;

-- Views created by a superuser (a common migration setup). The default view
-- runs with its OWNER's rights, and a superuser owner bypasses RLS.
CREATE VIEW projects_report AS SELECT * FROM projects;
CREATE VIEW projects_report_invoker WITH (security_invoker = true) AS SELECT * FROM projects;
GRANT SELECT ON projects_report, projects_report_invoker TO app_user;
