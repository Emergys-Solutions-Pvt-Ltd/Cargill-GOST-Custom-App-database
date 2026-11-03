-- =====================================================================
-- app.udt_ticket_history_result - RESPONSE type: one History page entry
-- Used by: usp_ticket_get_by_code (as jsonb)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_ticket_history_result AS (
    id                  integer,
    action              varchar(100),
    from_status         varchar(20),
    to_status           varchar(20),
    comment             varchar(1000),
    performed_by_name   varchar(200),
    performed_at        timestamptz(0),
    field_name          varchar(100),
    old_value           varchar(1000),
    new_value           varchar(1000)
);
