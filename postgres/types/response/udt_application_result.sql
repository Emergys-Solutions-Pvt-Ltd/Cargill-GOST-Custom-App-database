-- =====================================================================
-- app.udt_application_result - RESPONSE type: a ticket module (route slug + permission code)
-- Returned by: usp_application_get_by_code
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_application_result AS (
    id               integer,
    code             varchar(50),
    name             varchar(100),
    ticket_prefix    varchar(10)
);
