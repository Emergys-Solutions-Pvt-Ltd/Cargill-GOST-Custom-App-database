-- =====================================================================
-- app.usp_ticket_attachment_get_by_id - one ticket document, for the signed file download
-- Request:  p_attachment_id
-- Response: SETOF app.udt_ticket_attachment_result (no rows when it does not exist)
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_ticket_attachment_get_by_id(p_attachment_id integer)
RETURNS SETOF app.udt_ticket_attachment_result
LANGUAGE sql
STABLE
AS $$
    SELECT a.id, a.ticket_id, a.file_name, a.title, a.category, a.mime_type, a.size_bytes,
           a.storage_path, u.name, a.uploaded_at, ap.code
    FROM app.ticket_attachments a
    JOIN app.tickets t       ON t.id = a.ticket_id
    JOIN app.applications ap ON ap.id = t.application_id
    LEFT JOIN app.users u    ON u.id = a.uploaded_by
    WHERE a.id = p_attachment_id;
$$;
