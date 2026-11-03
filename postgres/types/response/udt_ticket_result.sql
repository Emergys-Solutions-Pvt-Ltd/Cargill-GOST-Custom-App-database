-- =====================================================================
-- app.udt_ticket_result - RESPONSE type: a ticket header (Landing Page row, Detail Page header)
-- Used by: usp_ticket_list (as jsonb in udt_ticket_list_result), usp_ticket_get_by_code
-- Column list matches app.vw_ticket_summary.
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_ticket_result AS (
    id                  integer,
    ticket_code         varchar(30),
    application_code    varchar(50),
    application_name    varchar(100),
    status              varchar(20),
    producer_name       varchar(200),
    producer_tax_id     varchar(20),
    contract_number     varchar(30),
    product             varchar(100),
    campaign            varchar(20),
    branch              varchar(100),
    ticket_date         date,
    due_date            date,
    currency_code       char(3),
    amount              numeric(18,2),
    pending_amount      numeric(18,2),
    assigned_user_id    integer,
    assigned_user_name  varchar(200),
    description         varchar(1000),
    attachment_count    integer,
    created_at          timestamptz(0),
    updated_at          timestamptz(0),
    team                varchar(60),
    is_highlighted      boolean,
    details             jsonb                 -- module-specific Detail Page fields
);
