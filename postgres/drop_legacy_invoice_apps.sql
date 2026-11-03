-- =====================================================================
-- Cargill Custom Apps - DESTRUCTIVE one-time cleanup of the former invoice apps
-- (Rosario GO Freight Processing / GP, Freight Processing / sjo, LATAM Freight Processing / rospbu).
--
-- deploy_schema.sql never drops data, so databases created before the ticket modules still hold
-- the invoice tables. Run this once, after deploy_schema.sql, to remove them:
--   psql "<connection>" -f database/postgres/drop_legacy_invoice_apps.sql
--
-- Drops the invoice, team and master data tables, and the GP / sjo / rospbu applications with
-- their user assignments. Users, statuses and the ticket modules are kept. Safe to re-run.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

DROP TABLE IF EXISTS
    app.invoice_source_emails,
    app.invoice_ccpps,
    app.invoice_line_items,
    app.invoice_attachments,
    app.ros_invoices,
    app.frp_invoices,
    app.latam_invoices,
    app.invoices,
    app.app_team_members,
    app.app_settings,
    app.app_modules,
    app.teams,
    app.vendors,
    app.country_stations,
    app.master_data_entities,
    app.processes,
    app.business_units,
    app.cities,
    app.states,
    app.countries
CASCADE;

DROP FUNCTION IF EXISTS app.trg_invoice_application_check() CASCADE;

DELETE FROM app.user_applications ua
USING app.applications a
WHERE a.id = ua.application_id AND a.code IN ('GP', 'sjo', 'rospbu');

DELETE FROM app.applications WHERE code IN ('GP', 'sjo', 'rospbu');

COMMIT;

\echo 'Former invoice apps removed.'
