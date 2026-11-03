# PostgreSQL schema (Supabase)

Everything lives in schema **`app`**. Supabase exposes only `public` through its auto-generated
REST API, so these tables (including password hashes) are reachable only through the backend.

```
postgres/
  deploy_schema.sql             Create OR update the schema: one transaction, safe to re-run, never drops data
  reset_schema.sql              DESTRUCTIVE: DROP SCHEMA app CASCADE, then deploy (dev / demo only)
  drop_legacy_invoice_apps.sql  DESTRUCTIVE, one time: removes the former invoice apps (GP / sjo / rospbu)
  seed.sql                      Demo users and tickets (expects empty tables)
  tables/                       One file per table: 01-04 users, modules, access, statuses; 05-08 tickets
  types/response/               udt_*_result composite types: the shape of every function result
  functions/                    ufn_like_contains (literal, case-insensitive "contains" search)
  views/                        vw_user_summary, vw_ticket_summary (shared SELECTs)
  procedures/<area>/            app.usp_* functions: users, tickets, lookups
```

## Running

psql's `\ir` resolves includes relative to the script, so you can run these from any directory.
Put the password in `PGPASSWORD` (or `~/.pgpass`), never on the command line:

```bash
export PGPASSWORD='<password>'
psql "host=<host> port=5432 dbname=postgres user=<user> sslmode=require" -f database/postgres/deploy_schema.sql
```

Fresh database with demo data (demo logins use the password `password`):

```bash
psql "<connection>" -f database/postgres/reset_schema.sql
psql "<connection>" -f database/postgres/seed.sql
```

### Upgrading a database that still has the invoice apps

`deploy_schema.sql` adds the ticket tables and modules but never drops data, so a database created
for Rosario GO Freight Processing / Freight Processing / LATAM Freight Processing keeps its invoice
tables. Once you no longer need them, remove them (and the GP / sjo / rospbu applications and their
user assignments) with:

```bash
psql "<connection>" -f database/postgres/deploy_schema.sql
psql "<connection>" -f database/postgres/drop_legacy_invoice_apps.sql
```

Then assign users to the new modules in Admin Portal > Users.

## Modules and tickets

| Table | Holds |
|---|---|
| `app.applications` | The ticket modules (system data, inserted by `02_applications.sql`): `DAT` Daily Action Ticket, `SSPT` Secondary School Payment Ticket, `PTP` Payment Ticket Pending, `BILL` Billing, `LSG`, `ADJ` Adjustment, `AFP` AF Payment, `RT`. The code is the route slug and the permission code |
| `app.user_applications` | Which modules each user may open |
| `app.statuses` | Ticket workflow statuses (Assigned to Certification / Settlement / Payment / Payment Control, Finished, Canceled) with pill colors |
| `app.tickets` | One row per ticket of any module: Landing Page row and Detail Page header. `team` is the "Equipment" / "Assigned Team", `is_highlighted` marks yellow rows, and `details` (JSON) holds the module's own Detail Page fields (observations, last users, adjustment data, `bankAccounts`, ...) |
| `app.ticket_lines` | Rows of the collapsible tables of a ticket; `section` picks the table (see below) and `data` (JSON) holds its own columns and pop-up fields |
| `app.ticket_attachments` | Ticket documents ("Attach File"); files under the backend `STORAGE_DIR` |
| `app.ticket_history` | Field-level audit trail (History page): `action` Created / Changed / Deleted, `field_name`, `old_value`, `new_value` |

The screens follow the CBS GO (Grain Origination Settlement Tool) screenshots. The JSON keys of
`details` and `data` are the ones listed per module in `frontend/src/config/modules.js`.

`ticket_lines.section` → page:

| Section | Page |
|---|---|
| `AUTH_SALES_OUTSTANDING` | Daily Action Ticket > Authorizations Sales Outstanding (row opens the accounts pop-up) |
| `BALANCE_PRODUCER` | Daily Action Ticket > Balance Producer |
| `SERVICE_PENDING_BILL` | Daily Action Ticket > Services Pending Bill |
| `BILL_PENDING_FREIGHT` | Daily Action Ticket > Bill Pending Freights |
| `UNSOLD_STOCK` | Daily Action Ticket > Unsold Stocks |
| `PENDING_PAYMENT` | Pending Payment documents of SSPT, Payment Ticket Pending, LSG and Adjustment (row opens the Pending Payment pop-up) |
| `LOAD` | LSG > loads |
| `ADVANCE` | AF Payment > advances |
| `CERTIFICATION`, `SETTLEMENT`, `PAYMENT` | Not used by the current screens |

A new module needs a row in `02_applications.sql` and an entry in `frontend/src/config/modules.js`;
a new table needs a section value in the `ck_ticket_lines_section` check.

Adding a ticket:

```sql
BEGIN;
INSERT INTO app.tickets (ticket_code, application_id, status, team, producer_name, ticket_date, details)
SELECT 'PPT-900001', id, 'AssignedPayment', 'Payment', 'MOLINOS AGRO S.A.', current_date,
       '{"paymentPriority": "Adelanto", "buObservation": "Aplicar primero ss."}'
FROM app.applications WHERE code = 'PTP';

INSERT INTO app.ticket_lines (ticket_id, section, line_no, data)
SELECT id, 'PENDING_PAYMENT', 1, '{"docNumber": "36937", "docType": "AH - Anticipo Financiero", "balanceDoc": "11481296.43", "state": "Vencido"}'
FROM app.tickets WHERE ticket_code = 'PPT-900001';
COMMIT;
```

## Request / response types

| Function | Parameters | Returns |
|---|---|---|
| `usp_user_get_for_login` | `p_login` (email or username, case-insensitive) | `SETOF udt_user_login_result` |
| `usp_user_get_by_id` | `p_user_id`, `p_active_only` | `SETOF udt_user_result` |
| `usp_user_touch_last_login` | `p_user_id` | `udt_row_count_result` |
| `usp_user_list` | `p_search`, `p_app_code`, `p_role`, `p_page`, `p_page_size` | `SETOF udt_user_list_result` |
| `usp_user_create` | user fields, `p_app_codes text[]` (module codes) | `udt_user_result` |
| `usp_user_update` | `p_user_id`, optional fields, `p_app_codes text[]` (NULL = keep) | `udt_user_result` |
| `usp_user_delete` | `p_user_id`, `p_deleted_by` | `udt_row_count_result` |
| `usp_application_get_by_code` | `p_code` (module code, case-insensitive) | `SETOF udt_application_result` |
| `usp_ticket_list` | `p_application_id`, `p_search`, `p_status`, `p_team`, `p_date`, `p_page`, `p_page_size` | `SETOF udt_ticket_list_result` |
| `usp_ticket_get_by_code` | `p_ticket_code` | `SETOF udt_ticket_detail_result`: `ticket`, `lines`, `attachments`, `history` as JSON |
| `usp_ticket_attachment_get_by_id` | `p_attachment_id` | `SETOF udt_ticket_attachment_result` |
| `usp_lookup_get_all` | – | `udt_lookups_result` (active statuses with colors) |

List types carry `total_items, total_pages, page, page_size` on every row.

**Errors**: functions `RAISE` with custom SQLSTATEs `CA400`, `CA404` and `CA409`. The backend
maps them to HTTP 400/404/409 and returns the message, which is written to be shown to users.
Emails, usernames, module codes, ticket codes and search text are compared case-insensitively.

**Calling** (named notation, so argument order does not matter):

```sql
SELECT * FROM app.usp_user_list(p_search => 'vazquez', p_page => 1, p_page_size => 5);
SELECT * FROM app.usp_ticket_list(p_application_id => 1, p_team => 'Payment Control', p_page => 1, p_page_size => 10);
SELECT * FROM app.usp_ticket_get_by_code('DAT-0001495732');
```

## Changing the schema

- **Tables**: append guarded statements to the table file's UPGRADES section, for example
  `ALTER TABLE app.tickets ADD COLUMN IF NOT EXISTS po_number varchar(30);`. Leave the
  `CREATE TABLE` block alone so databases created earlier still receive the change.
- **Types / functions / views**: edit the file and re-run `deploy_schema.sql`. It drops every
  `app.usp_*` / `ufn_*` function, `vw_*` view and `udt_*` type and recreates them in one transaction.
  A new ticket column also goes in `vw_ticket_summary`, `udt_ticket_result` and the `ROW(...)` lists of
  `usp_ticket_list` / `usp_ticket_get_by_code`.
- **New files** must be added to `deploy_schema.sql`, after anything they depend on. New tables also go in
  `seed.sql` if they need demo data.
- Functions are not executable by `PUBLIC`. The backend connects as the database owner; if you use
  a dedicated role, grant it `USAGE ON SCHEMA app` and `EXECUTE ON ALL FUNCTIONS IN SCHEMA app`.
