-- =====================================================================
-- app.udt_ticket_detail_result - RESPONSE type: everything the ticket pages show, in one row
-- Returned by: usp_ticket_get_by_code. Each column is JSON built from the typed rows:
--   ticket       app.udt_ticket_result
--   lines        app.udt_ticket_line_result[]       (by section, line_no)
--   attachments  app.udt_ticket_attachment_result[] (newest first)
--   history      app.udt_ticket_history_result[]    (newest first)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_ticket_detail_result AS (
    ticket           jsonb,
    lines            jsonb,
    attachments      jsonb,
    history          jsonb
);
