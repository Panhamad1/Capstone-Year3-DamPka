# Catalogue reader staging rollout

Apply these steps only in an approved isolated staging project. Record its project reference, database version and the operator running the change. The current Library adapter checks the production project reference in `connection.ts`. Before the adapter smoke test, make the expected staging project and pooler explicit in the staging configuration or checkout. Keep the host and project checks in place.

## Before applying

For a new empty staging project, run `catalogue_staging_fixture.sql` first. It creates a minimal synthetic schema, including private-table and session-function stand-ins, so the same fixture can exercise positive and negative permissions locally and in staging. Run it only in the disposable staging project. It expects those object names to be unused and aborts on collisions. Record the fixture baseline of four plants and eight photos. With the reader role installed, two plants and one photo should be visible. A full staging copy of DamPka would require the real schema instead of this fixture.

Confirm both tables already have RLS enabled, the draft role is absent, and the columns match the draft. Record the existing policy, role and grant baseline. The stage administrator needs permission to create roles and to manage policies and grants on both tables. Review grants to `PUBLIC`, schema privileges and callable routines, including security-definer routines, in the application schemas. Verify there is no broader `PUBLIC` SELECT or ALL policy on either catalogue table that could apply to the new role. PostgreSQL combines applicable permissive policies with OR.

```sql
SELECT rolname FROM pg_roles WHERE rolname = 'dampka_catalogue_reader';
SELECT oid::regclass AS relation, relrowsecurity
FROM pg_class
WHERE oid IN ('public.plants'::regclass, 'public.plant_photos'::regclass);
SELECT tablename, policyname, roles, cmd, permissive, qual
FROM pg_policies
WHERE schemaname = 'public' AND tablename IN ('plants', 'plant_photos');
```

If the role exists or a grant or policy conflicts, pause and review the difference. Preserve existing roles and policies.

## Apply and verify in staging

1. After rollout approval, run `catalogue_reader.sql` as one transaction on the verified staging target. The role starts with `NOLOGIN` and the script contains no password. If the transaction fails, roll it back and diagnose before retrying.
2. Confirm the role has no elevated flags and no outgoing memberships. Use an authorized staging administrator to test `SET ROLE dampka_catalogue_reader` on a single connection. If that administrator cannot switch roles, use an authorized staging administrator who can. Keep the catalogue role out of privileged groups.

   ```sql
   SELECT rolcanlogin, rolinherit, rolsuper, rolcreaterole, rolcreatedb,
          rolreplication, rolbypassrls
   FROM pg_roles WHERE rolname = 'dampka_catalogue_reader';
   SELECT roleid::regrole AS granted_role FROM pg_auth_members
   WHERE member = 'dampka_catalogue_reader'::regrole;
   ```

   Expect one row of false flags before login provisioning and zero memberships. Inspect effective permissions with `has_table_privilege`, `has_column_privilege`, `has_schema_privilege` and `has_function_privilege`. Check all application relations and routines reachable through schema `USAGE`, including views and RPCs. Expect only the draft's catalogue column reads, no application writes, no schema CREATE in application schemas and no execute access to privileged application functions. These checks include privileges granted through `PUBLIC`.
3. Under the restricted role, confirm `row_security_active('public.plants')` and `row_security_active('public.plant_photos')` both return true. Run direct reads of `plant_id` and `photo_id` without filters, then run the exact Library query. Compare with administrator counts and known staging fixtures. Only published VERIFIED plants and eligible PRIMARY photos should appear. If staging has no visible records, use isolated synthetic fixtures to exercise the positive case. Confirm internal columns, private-table reads and both Telegram/session RPCs are denied. Check write privileges through metadata and run actual write-denial probes only against synthetic fixtures in transactions that roll back even if a probe unexpectedly succeeds. Verify `anon` and `authenticated` retain their baseline permissions. Run `RESET ROLE` when done.
4. Once the SQL checks pass and credential provisioning is approved, provision a unique staging password through the approved credential workflow and enable login. Put the staging pooler URI in a local ignored server-side configuration. Keep credentials out of SQL files, Git and shell history. Connect through the staging pooler with the bundled CA and confirm that `session_user` and `current_user` are both `dampka_catalogue_reader`, the transaction is read-only, and RLS remains active. Repeat the permission checks and run the local handler against staging. Expect HTTP 200 and the eligible results for that fixture. Stop the rollout if any identity or permission check fails, or if the adapter would need a privileged fallback.

## Roll back in staging

1. Stop the local staging smoke test and drain its client pool. If login was enabled, disable it in a standalone committed statement using `ALTER ROLE dampka_catalogue_reader NOLOGIN`. Existing sessions can continue after `NOLOGIN`, so confirm no sessions under this role remain before cleanup. Remove the staging credential from its configuration.
2. Run `catalogue_reader_rollback.sql` as the staged rollback transaction. It drops only the two named policies, revokes the exact grants, and drops the dedicated role. If PostgreSQL reports remaining dependencies, the transaction must roll back. Inspect those dependencies before retrying. Keep the login disabled while resolving them.
3. Verify the role and two policies are gone, both tables still have RLS enabled, row counts match the pre-rollout fixture baseline, and existing privileges and Telegram/session behavior match baseline. Keep the Library endpoint off until the restricted connection passes verification.
