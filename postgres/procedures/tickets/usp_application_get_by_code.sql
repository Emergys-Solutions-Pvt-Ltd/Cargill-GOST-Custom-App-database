-- =====================================================================
-- app.usp_application_get_by_code - resolves a module route slug (/modules/:moduleId) to its
-- application; used for every /modules/:moduleId route access check.
-- Request:  p_code, e.g. 'DAT' (case-insensitive)
-- Response: SETOF app.udt_application_result (no rows when the code is unknown or inactive)
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_application_get_by_code(p_code text)
RETURNS SETOF app.udt_application_result
LANGUAGE sql
STABLE
AS $$
    SELECT a.id, a.code, a.name, a.ticket_prefix
    FROM app.applications a
    WHERE lower(a.code) = lower(p_code) AND a.is_active;
$$;
