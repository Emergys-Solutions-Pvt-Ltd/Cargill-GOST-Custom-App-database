-- =====================================================================
-- app.usp_user_delete - Admin Portal > Users "Delete"
-- Request:  p_user_id, p_deleted_by (the admin performing the delete)
-- Response: app.udt_row_count_result
-- Behaviour: history is kept - ticket history entries keep the user's name, tickets assigned
--            to the user and attachments they uploaded are unlinked (ON DELETE SET NULL),
--            module assignments are removed with the user.
-- Errors:   CA400 deleting your own account, CA404 user not found
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_user_delete(p_user_id integer, p_deleted_by integer)
RETURNS app.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows integer;
BEGIN
    IF p_user_id = p_deleted_by THEN
        RAISE EXCEPTION 'You cannot delete your own account.' USING ERRCODE = 'CA400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM app.users WHERE id = p_user_id) THEN
        RAISE EXCEPTION 'User not found.' USING ERRCODE = 'CA404';
    END IF;

    UPDATE app.ticket_history h
    SET performed_by_name = coalesce(h.performed_by_name, u.name)
    FROM app.users u
    WHERE u.id = p_user_id AND h.performed_by = p_user_id;

    DELETE FROM app.users WHERE id = p_user_id;   -- user_applications cascade, ticket links set NULL
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    RETURN ROW(v_rows)::app.udt_row_count_result;
END;
$$;
