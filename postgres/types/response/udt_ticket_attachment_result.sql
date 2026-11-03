-- =====================================================================
-- app.udt_ticket_attachment_result - RESPONSE type: a ticket document (Attachments page,
-- signed file downloads). application_code lets the file route check module access.
-- Returned by: usp_ticket_attachment_get_by_id; used by usp_ticket_get_by_code (as jsonb)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_ticket_attachment_result AS (
    id                  integer,
    ticket_id           integer,
    file_name           varchar(255),
    title               varchar(255),
    category            varchar(50),
    mime_type           varchar(100),
    size_bytes          bigint,
    storage_path        varchar(500),
    uploaded_by_name    varchar(200),
    uploaded_at         timestamptz(0),
    application_code    varchar(50)
);
