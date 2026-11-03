-- =====================================================================
-- app.udt_ticket_list_result - RESPONSE type: one page of tickets plus paging metadata
-- Returned by: usp_ticket_list. Paging columns repeat on every row; no rows = no matches.
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_ticket_list_result AS (
    ticket           jsonb,                -- app.udt_ticket_result
    total_items      integer,
    total_pages      integer,
    page             integer,
    page_size        integer
);
