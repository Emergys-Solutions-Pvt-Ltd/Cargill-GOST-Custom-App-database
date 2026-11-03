-- =====================================================================
-- app.udt_lookups_result - RESPONSE type: dropdown sources for the ticket filters
-- Returned by: usp_lookup_get_all
--   statuses  jsonb array of { id, code, name, color } (active, in workflow order)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_lookups_result AS (
    statuses         jsonb
);
