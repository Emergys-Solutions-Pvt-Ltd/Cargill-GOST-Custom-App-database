-- =====================================================================
-- app.vw_ticket_summary - tickets with their module, assigned user and attachment count.
-- Column list matches app.udt_ticket_result (+ application_id for filtering).
-- Used by: usp_ticket_list, usp_ticket_get_by_code
-- =====================================================================
CREATE OR REPLACE VIEW app.vw_ticket_summary AS
SELECT
    t.id,
    t.ticket_code,
    a.code  AS application_code,
    a.name  AS application_name,
    t.status,
    t.producer_name,
    t.producer_tax_id,
    t.contract_number,
    t.product,
    t.campaign,
    t.branch,
    t.ticket_date,
    t.due_date,
    t.currency_code,
    t.amount,
    t.pending_amount,
    t.assigned_user_id,
    u.name  AS assigned_user_name,
    t.description,
    (SELECT count(*)::integer FROM app.ticket_attachments ta WHERE ta.ticket_id = t.id) AS attachment_count,
    t.created_at,
    t.updated_at,
    t.team,
    t.is_highlighted,
    t.details,
    t.application_id
FROM app.tickets t
JOIN app.applications a ON a.id = t.application_id
LEFT JOIN app.users u   ON u.id = t.assigned_user_id;
