-- =====================================================================
-- Cargill Custom Apps - create OR update the PostgreSQL schema (Supabase / PostgreSQL 14+)
--
-- Safe to run repeatedly and atomic (one transaction): table scripts create
-- missing tables and apply their guarded UPGRADES sections; no data is dropped.
-- Programmability (usp_ functions, vw_ views, udt_ types) is dropped and recreated.
--
--   psql "host=... port=5432 dbname=postgres user=... sslmode=require" -f database/postgres/deploy_schema.sql
--
-- Everything lives in schema "app", which Supabase does NOT expose through its
-- auto-generated REST API (only "public" is), so tables are reachable only via this backend.
-- =====================================================================
\set ON_ERROR_STOP on
\set QUIET on
SET client_min_messages = warning;

BEGIN;

CREATE SCHEMA IF NOT EXISTS app;
-- New functions are not executable by everyone by default
ALTER DEFAULT PRIVILEGES IN SCHEMA app REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

-- ---- Tables (dependency order) ----
\ir tables/01_users.sql
\ir tables/02_applications.sql
\ir tables/03_user_applications.sql
\ir tables/04_statuses.sql

-- ---- Tickets (one table for every module; pages are sections / attachments / history) ----
\ir tables/05_tickets.sql
\ir tables/06_ticket_lines.sql
\ir tables/07_ticket_attachments.sql
\ir tables/08_ticket_history.sql

-- ---- Rebuild programmability: functions, views and composite types ----
DO $$
DECLARE r record;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE n.nspname = 'app' AND (p.proname LIKE 'usp\_%' OR p.proname LIKE 'ufn\_%')
    LOOP
        EXECUTE format('DROP FUNCTION %s CASCADE', r.sig);
    END LOOP;
    FOR r IN SELECT viewname FROM pg_views WHERE schemaname = 'app' AND viewname LIKE 'vw\_%'
    LOOP
        EXECUTE format('DROP VIEW IF EXISTS app.%I CASCADE', r.viewname);  -- may already be gone: dependent views go with CASCADE
    END LOOP;
    FOR r IN SELECT t.typname FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
             WHERE n.nspname = 'app' AND t.typtype = 'c' AND t.typname LIKE 'udt\_%'
    LOOP
        EXECUTE format('DROP TYPE app.%I CASCADE', r.typname);
    END LOOP;
END $$;

-- ---- Response types ----
\ir types/response/udt_row_count_result.sql
\ir types/response/udt_application_result.sql
\ir types/response/udt_user_result.sql
\ir types/response/udt_user_login_result.sql
\ir types/response/udt_user_list_result.sql
\ir types/response/udt_ticket_result.sql
\ir types/response/udt_ticket_list_result.sql
\ir types/response/udt_ticket_line_result.sql
\ir types/response/udt_ticket_attachment_result.sql
\ir types/response/udt_ticket_history_result.sql
\ir types/response/udt_ticket_detail_result.sql
\ir types/response/udt_lookups_result.sql

-- ---- Helper functions & views ----
\ir functions/ufn_like_contains.sql
\ir views/vw_user_summary.sql
\ir views/vw_ticket_summary.sql

-- ---- Stored functions ("procedures") ----
\ir procedures/users/usp_user_get_for_login.sql
\ir procedures/users/usp_user_get_by_id.sql
\ir procedures/users/usp_user_touch_last_login.sql
\ir procedures/users/usp_user_list.sql
\ir procedures/users/usp_user_create.sql
\ir procedures/users/usp_user_update.sql
\ir procedures/users/usp_user_delete.sql

\ir procedures/tickets/usp_application_get_by_code.sql
\ir procedures/tickets/usp_ticket_list.sql
\ir procedures/tickets/usp_ticket_get_by_code.sql
\ir procedures/tickets/usp_ticket_attachment_get_by_id.sql

\ir procedures/lookups/usp_lookup_get_all.sql

COMMIT;

\echo 'Schema is up to date.'
