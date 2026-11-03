-- =====================================================================
-- app.usp_ticket_list - Landing Page (list and search) of one module (newest ticket date first)
-- Request:  p_application_id (from usp_application_get_by_code), p_search ("Look for": ticket id,
--           customer, CUIT / AB number, subsidiary or assigned user contains, case-insensitive),
--           p_status ('ALL' or a status), p_team ('ALL' or a team), p_date (ticket date, NULL = any),
--           p_page (1-based, clamped), p_page_size (1-100)
-- Response: SETOF app.udt_ticket_list_result - ticket is an app.udt_ticket_result as JSON
-- Errors:   CA400 invalid page size
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_ticket_list(
    p_application_id    integer,
    p_search            text    DEFAULT NULL,
    p_status            text    DEFAULT 'ALL',
    p_team              text    DEFAULT 'ALL',
    p_date              date    DEFAULT NULL,
    p_page              integer DEFAULT 1,
    p_page_size         integer DEFAULT 10
)
RETURNS SETOF app.udt_ticket_list_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_pattern text := app.ufn_like_contains(p_search);
BEGIN
    IF p_page_size IS NULL OR p_page_size NOT BETWEEN 1 AND 100 THEN
        RAISE EXCEPTION 'PageSize must be between 1 and 100.' USING ERRCODE = 'CA400';
    END IF;

    RETURN QUERY
    WITH matches AS (
        SELECT v.*,
               row_number() OVER (ORDER BY v.ticket_date DESC, v.id DESC) AS rn,
               count(*) OVER ()::integer                                 AS total
        FROM app.vw_ticket_summary v
        WHERE v.application_id = p_application_id
          AND (coalesce(p_status, 'ALL') = 'ALL' OR lower(v.status) = lower(p_status))
          AND (coalesce(p_team, 'ALL') = 'ALL' OR lower(v.team) = lower(p_team))
          AND (p_date IS NULL OR v.ticket_date = p_date)
          AND (v_pattern IS NULL
               OR v.ticket_code        ILIKE v_pattern
               OR v.producer_name      ILIKE v_pattern
               OR v.producer_tax_id    ILIKE v_pattern
               OR v.branch             ILIKE v_pattern
               OR v.assigned_user_name ILIKE v_pattern)
    ),
    paging AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page
        FROM (SELECT greatest(1, ceil(max(total)::numeric / p_page_size))::integer AS pages FROM matches) t
    )
    SELECT to_jsonb(ROW(
               m.id, m.ticket_code, m.application_code, m.application_name, m.status, m.producer_name,
               m.producer_tax_id, m.contract_number, m.product, m.campaign, m.branch, m.ticket_date,
               m.due_date, m.currency_code, m.amount, m.pending_amount, m.assigned_user_id,
               m.assigned_user_name, m.description, m.attachment_count, m.created_at, m.updated_at,
               m.team, m.is_highlighted, m.details
           )::app.udt_ticket_result),
           m.total, p.pages, p.page, p_page_size
    FROM matches m CROSS JOIN paging p
    WHERE m.rn BETWEEN (p.page - 1) * p_page_size + 1 AND p.page * p_page_size
    ORDER BY m.rn;
END;
$$;
