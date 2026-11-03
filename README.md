# Database – Cargill GOST Custom Apps

This app's own database: users and their module access (Admin Portal) and the tickets of the eight
ticket modules (Daily Action Ticket, Secondary School Payment Ticket, Payment Ticket Pending, Billing,
LSG, Adjustment, AF Payment, RT).

| Folder | Status | Used by |
|---|---|---|
| [`postgres/`](postgres/README.md) | **Active**: PostgreSQL / Supabase (schema `app`) | `backend/` |

One script per table, response types, shared views, stored procedures (functions named
`usp_*`), seed data, an idempotent deploy script and a one-time cleanup of the former invoice apps.
