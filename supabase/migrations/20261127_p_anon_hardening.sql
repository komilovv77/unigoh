-- Defense in depth: signed-out visitors (role anon) never write to the database directly.
-- RLS already blocks it; this removes the table-level privileges as a second layer,
-- so a future policy mistake cannot open a write path for anonymous users.
revoke insert, update, delete, truncate on all tables in schema public from anon;
alter default privileges for role postgres in schema public revoke insert, update, delete, truncate on tables from anon;
