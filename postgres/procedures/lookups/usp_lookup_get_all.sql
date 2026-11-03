-- =====================================================================
-- app.usp_lookup_get_all - dropdown sources for the ticket filters
-- Request:  none
-- Response: app.udt_lookups_result - statuses = [{ id, code, name, color }] (active, in workflow order)
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_lookup_get_all()
RETURNS app.udt_lookups_result
LANGUAGE sql
STABLE
AS $$
    SELECT
        coalesce((SELECT jsonb_agg(jsonb_build_object('id', s.id, 'code', s.code, 'name', s.name, 'color', s.color)
                                   ORDER BY s.sort_order, s.id)
                  FROM app.statuses s WHERE s.is_active), '[]'::jsonb);
$$;
