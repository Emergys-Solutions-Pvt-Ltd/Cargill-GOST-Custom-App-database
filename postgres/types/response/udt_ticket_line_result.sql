-- =====================================================================
-- app.udt_ticket_line_result - RESPONSE type: one document row of a ticket page
-- (certifications, settlements, payments, pending payments, ...; see app.ticket_lines)
-- Used by: usp_ticket_get_by_code (as jsonb)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_ticket_line_result AS (
    id                  integer,
    section             varchar(30),
    line_no             integer,
    document_number     varchar(40),
    reference           varchar(100),
    description         varchar(500),
    document_date       date,
    due_date            date,
    quantity            numeric(18,3),
    amount              numeric(18,2),
    balance             numeric(18,2),
    status              varchar(30),
    data                jsonb                 -- the section's own columns
);
