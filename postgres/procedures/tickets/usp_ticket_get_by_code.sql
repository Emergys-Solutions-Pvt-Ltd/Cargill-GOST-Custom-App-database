-- =====================================================================
-- app.usp_ticket_get_by_code - every page of one ticket in a single round trip:
-- Detail Page header, the document rows of all sections, attachments and history.
-- Request:  p_ticket_code, e.g. 'DAT-100015' (case-insensitive)
-- Response: SETOF app.udt_ticket_detail_result (no rows when the ticket does not exist)
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_ticket_get_by_code(p_ticket_code text)
RETURNS SETOF app.udt_ticket_detail_result
LANGUAGE sql
STABLE
AS $$
    SELECT
        to_jsonb(ROW(
            v.id, v.ticket_code, v.application_code, v.application_name, v.status, v.producer_name,
            v.producer_tax_id, v.contract_number, v.product, v.campaign, v.branch, v.ticket_date,
            v.due_date, v.currency_code, v.amount, v.pending_amount, v.assigned_user_id,
            v.assigned_user_name, v.description, v.attachment_count, v.created_at, v.updated_at,
            v.team, v.is_highlighted, v.details
        )::app.udt_ticket_result),
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(
                             l.id, l.section, l.line_no, l.document_number, l.reference, l.description,
                             l.document_date, l.due_date, l.quantity, l.amount, l.balance, l.status, l.data
                         )::app.udt_ticket_line_result) ORDER BY l.section, l.line_no)
                  FROM app.ticket_lines l WHERE l.ticket_id = v.id), '[]'::jsonb),
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(
                             a.id, a.ticket_id, a.file_name, a.title, a.category, a.mime_type, a.size_bytes,
                             a.storage_path, u.name, a.uploaded_at, v.application_code
                         )::app.udt_ticket_attachment_result) ORDER BY a.uploaded_at DESC, a.id DESC)
                  FROM app.ticket_attachments a
                  LEFT JOIN app.users u ON u.id = a.uploaded_by
                  WHERE a.ticket_id = v.id), '[]'::jsonb),
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(
                             h.id, h.action, h.from_status, h.to_status, h.comment,
                             coalesce(u.name, h.performed_by_name), h.performed_at,
                             h.field_name, h.old_value, h.new_value
                         )::app.udt_ticket_history_result) ORDER BY h.performed_at DESC, h.id)
                  FROM app.ticket_history h
                  LEFT JOIN app.users u ON u.id = h.performed_by
                  WHERE h.ticket_id = v.id), '[]'::jsonb)
    FROM app.vw_ticket_summary v
    WHERE lower(v.ticket_code) = lower(p_ticket_code);
$$;
