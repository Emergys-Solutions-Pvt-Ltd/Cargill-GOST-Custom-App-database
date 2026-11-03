-- =====================================================================
-- Cargill Custom Apps - seed / demo data
-- Expects empty tables: run after reset_schema.sql (or a fresh deploy_schema.sql).
-- The ticket modules (app.applications) and statuses are system data created by deploy_schema.sql.
-- Ticket data mirrors the CBS GO screens (Grain Origination Settlement Tool): module-specific
-- Detail Page fields in tickets.details, section tables in ticket_lines.data (keys as in
-- frontend/src/config/modules.js) and field-level history.
-- Demo LOCAL users all use the password:  password
-- (bcrypt hash below; generate new ones with `npm run hash-password` in backend/)
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

-- ---------------- Users ----------------
INSERT INTO app.users (username, email, name, role, status, auth_provider, password_hash)
SELECT u.username, u.email, u.name, u.role, u.status, u.provider,
       CASE WHEN u.provider = 'LOCAL' THEN '$2b$12$A3yomF4wcaww9xkpI2SaAeg1/aZuIfJp1FXSrK4KINCYvOOS/GAiO' END
FROM (VALUES
    -- Demo logins shown on the Login screen
    ('admin',         'admin@cargill.com',            'System Administrator',            'Admin', 'Active',    'LOCAL'),
    ('dat',           'dat.user@cargill.com',         'Enzo Denaro (Daily Action)',      'User',  'Active',    'LOCAL'),
    ('payments',      'payments.user@cargill.com',    'Leandra Vazquez (Payments)',      'User',  'Active',    'LOCAL'),
    ('billing',       'billing.user@cargill.com',     'Orlando Salazar (Billing)',       'User',  'Active',    'LOCAL'),
    ('user',          'user@cargill.com',             'Standard Multi-Module User',      'User',  'Active',    'LOCAL'),
    -- Directory users listed on Admin Portal > Users (and assigned to tickets)
    ('diego_patta@cargill.com',        'diego_patta@cargill.com',        'Diego Patta',        'User', 'Active',    'AD'),
    ('serena_barbagallo@cargill.com',  'serena_barbagallo@cargill.com',  'Serena Barbagallo',  'User', 'Active',    'AD'),
    ('agostina_arellano@cargill.com',  'agostina_arellano@cargill.com',  'Agostina Arellano',  'User', 'Active',    'AD'),
    ('gaston_farias@cargill.com',      'gaston_farias@cargill.com',      'Gaston Manuel Farias', 'User', 'Active',  'AD'),
    ('natalia_cappella@cargill.com',   'natalia_cappella@cargill.com',   'Natalia Cappella',   'User', 'Active',    'AD'),
    ('gabriela_chillotti@cargill.com', 'gabriela_chillotti@cargill.com', 'Gabriela Chillotti', 'User', 'Active',    'AD'),
    ('matias_mugas@cargill.com',       'matias_mugas@cargill.com',       'Matias Mugas',       'User', 'Suspended', 'AD'),
    ('yamila_alarcon@cargill.com',     'yamila_alarcon@cargill.com',     'Yamila Alarcon',     'User', 'Active',    'AD')
) AS u (username, email, name, role, status, provider);

INSERT INTO app.user_applications (user_id, application_id)
SELECT u.id, a.id
FROM (VALUES
    ('dat.user@cargill.com',           '{DAT}'),
    ('payments.user@cargill.com',      '{SSPT,PTP,AFP}'),
    ('billing.user@cargill.com',       '{BILL,LSG,ADJ,RT}'),
    ('user@cargill.com',               '{DAT,SSPT,PTP,BILL,LSG,ADJ,AFP,RT}'),
    ('diego_patta@cargill.com',        '{DAT,SSPT,PTP,LSG}'),
    ('serena_barbagallo@cargill.com',  '{SSPT,LSG,ADJ,AFP}'),
    ('agostina_arellano@cargill.com',  '{PTP}'),
    ('gaston_farias@cargill.com',      '{ADJ,AFP}'),
    ('natalia_cappella@cargill.com',   '{ADJ}'),
    ('gabriela_chillotti@cargill.com', '{RT,BILL}'),
    ('matias_mugas@cargill.com',       '{LSG}'),
    ('yamila_alarcon@cargill.com',     '{BILL}')
) AS x (email, app_codes)
JOIN app.users u        ON u.email = x.email
JOIN app.applications a ON a.code = ANY (x.app_codes::text[]);

-- ---------------- Tickets: 12 per module ----------------
CREATE TEMP TABLE seed_customers (idx int, name text, ab_number text) ON COMMIT DROP;
INSERT INTO seed_customers VALUES
    (0,  'AGROPECUARIA SUR S A',              '35198933'),
    (1,  'WESTERN GRAINS INC.',               '35110844'),
    (2,  'LLORENTE JULIA',                    '35162019'),
    (3,  'ALEA Y CIA SOCIEDAD ANONIMA',       '35110182'),
    (4,  'BUSTAMANTE HNOS. S.H. DE BUSTA',    '42005454'),
    (5,  'LA LEONCITA S A',                   '35141270'),
    (6,  'INNOVACION ONCATIVO S.A.',          '35195630'),
    (7,  'PELAYO AGRONOMIA S.A.',             '35142862'),
    (8,  'ARGAN S A',                         '35159535'),
    (9,  'HECTOR A BERTONE SA',               '35120477'),
    (10, 'RINCON DEL SUR SA',                 '35177301'),
    (11, 'TIERRA GAUCHA DE MAZA SRL',         '35188146');

-- Workflow position of ticket i: status, the team that holds it, and the subsidiary
CREATE TEMP TABLE seed_steps (idx int, status text, team text, subsidiary text) ON COMMIT DROP;
INSERT INTO seed_steps VALUES
    (0, 'Finished',        'Payment Control', 'CARGILL SACI (DIAMOND)'),
    (1, 'AssignedPayCtrl', 'Payment Control', 'CARGILL SACI (GENERAL PICO)'),
    (2, 'AssignedPayment', 'Payment',         'CARGILL SACI (BRAGADO)'),
    (3, 'AssignedCertif',  'Certification',   'CARGILL SACI (LAS ROSAS)'),
    (4, 'AssignedSettle',  'Settlement',      'CARGILL SACI (ONCATIVO)'),
    (5, 'Canceled',        'Certification',   'CARGILL SACI (RIO PRIMERO)');

CREATE TEMP TABLE seed_tickets ON COMMIT DROP AS
WITH n AS (SELECT generate_series(0, 11) AS i)
SELECT
    a.id AS application_id, a.code AS app_code, n.i,
    a.ticket_prefix || '-' || CASE a.code
        WHEN 'DAT'  THEN lpad((1495720 + n.i)::text, 10, '0')
        WHEN 'SSPT' THEN lpad((9870 + n.i)::text, 6, '0')
        WHEN 'PTP'  THEN (113310 + n.i)::text
        WHEN 'BILL' THEN lpad((20690 + n.i)::text, 7, '0')
        WHEN 'LSG'  THEN lpad((27790 + n.i)::text, 7, '0')
        WHEN 'ADJ'  THEN (26350 + n.i)::text
        WHEN 'AFP'  THEN lpad((20250 + n.i)::text, 7, '0')
        ELSE             lpad((5910 + n.i)::text, 7, '0')
    END AS ticket_code,
    c.name AS customer, c.ab_number,
    s.status, s.team, s.subsidiary,
    make_date(2026, 8, 10 + n.i) AS ticket_date,
    make_timestamptz(2026, 8, 10 + n.i, 13 + n.i % 8, (n.i * 7) % 60, 0, 'UTC') AS created_at,
    (n.i % 3 = 0) AS is_highlighted,
    (SELECT id FROM app.users WHERE username = (ARRAY[
        'diego_patta@cargill.com', 'serena_barbagallo@cargill.com', 'agostina_arellano@cargill.com',
        'gaston_farias@cargill.com', 'natalia_cappella@cargill.com', 'gabriela_chillotti@cargill.com'])[n.i % 6 + 1]
    ) AS assigned_user_id,
    (ARRAY['Antonella Marzioni', 'Giuliana Baldoncini', 'Paula Rama', 'Nadia Pozzi', 'Melisa Karen Lloret', 'Carlos Milanese'])[n.i % 6 + 1] AS bu_user,
    (ARRAY['631BAR - MAIZ DURO', '632ZAR - SOJA POROTO', '601BAR - TRIGO PAN'])[n.i % 3 + 1] AS product,
    (ARRAY['A46 - 2025/2026', 'A45 - 2024/2025'])[n.i % 2 + 1] AS harvest,
    (2092000 + n.i * 37)::text AS payment_id,
    round((4500000 + n.i * 1375000.55)::numeric, 2) AS amount
FROM app.applications a
CROSS JOIN n
JOIN seed_customers c ON c.idx = n.i
JOIN seed_steps s     ON s.idx = n.i % 6
WHERE a.code IN ('DAT', 'SSPT', 'PTP', 'BILL', 'LSG', 'ADJ', 'AFP', 'RT');

INSERT INTO app.tickets
    (ticket_code, application_id, status, team, producer_name, producer_tax_id, branch, product, campaign,
     ticket_date, amount, pending_amount, assigned_user_id, is_highlighted, created_at, updated_at, details)
SELECT ticket_code, application_id, status, team, customer, ab_number, subsidiary, product, harvest,
       ticket_date, amount, CASE WHEN status IN ('Finished', 'Canceled') THEN 0 ELSE amount END,
       CASE WHEN status IN ('Finished', 'Canceled') THEN NULL ELSE assigned_user_id END,
       is_highlighted, created_at, created_at + interval '2 hours',
       CASE app_code
        WHEN 'DAT' THEN jsonb_build_object(
            'existingTicket', CASE WHEN i % 4 = 1 THEN 'DAT-' || lpad((1495700 + i)::text, 10, '0') END,
            'certificationObservations', CASE WHEN i % 2 = 0 THEN 'CERTIFICADO OK' END,
            'settlementObservations', NULL,
            'controlObservations', 'CONTROL MANUAL: L# 56921' || (20 + i),
            'paymentObservations', payment_id,
            'buObservations', CASE WHEN i % 3 = 0 THEN 'Liquidar y pagar según instrucciones del cliente' END,
            'paymentControlObservation', CASE WHEN status = 'Finished' THEN 'CDP OK' END,
            'lastAssignedUser', 'Diego Patta',
            'lastBuUser', 'Javier Simone',
            'lastCertificationUser', 'Natalia Cappella',
            'lastSettlementUser', 'Stefania Lattanzi',
            'lastControlUser', 'Diego Patta',
            'lastPaymentUser', 'Alejo De Angelis',
            'lastPaymentControlUser', CASE WHEN status = 'Finished' THEN 'Gaston Manuel Farias' END,
            'approvalSubmittedOn', NULL,
            'approverComments', NULL)
        WHEN 'SSPT' THEN jsonb_build_object(
            'corridor', CASE WHEN i % 3 = 1 THEN 'AGRINTER CEREALES SRL' END,
            'paymentPriority', CASE WHEN i % 2 = 0 THEN 'Adelanto' END,
            'totalCredits', '$-' || to_char(amount * 0.104, 'FM9,999,999.00'),
            'totalDebits', '$' || to_char(amount, 'FM99,999,999.00'),
            'paymentObservation', NULL,
            'settlementObservations', NULL,
            'paymentIds', payment_id,
            'settlementId', NULL,
            'cdpObservation', CASE WHEN status = 'Finished' THEN 'CDP OK' END,
            'controlObservations', NULL,
            'approverComment', NULL,
            'lastControlUser', NULL,
            'lastPaymentUser', 'Serena Barbagallo')
        WHEN 'PTP' THEN jsonb_build_object(
            'paymentPriority', (ARRAY['Adelanto', 'Normal', 'Urgente'])[i % 3 + 1],
            'buObservation', 'Aplicar primero ss.',
            'settlementObservation', NULL,
            'controlObservation', NULL,
            'paymentObservation', payment_id,
            'paymentControlObservation', NULL,
            'approvalType', NULL,
            'approverComment', NULL,
            'approvalSubmittedOn', NULL,
            'remedyforceTicket', NULL,
            'requestedBuUser', bu_user,
            'lastSettlementUser', NULL,
            'lastControlUser', NULL,
            'lastPaymentUser', 'Agostina Arellano',
            'lastPaymentControlUser', CASE WHEN status = 'Finished' THEN 'Diego Patta' END)
        WHEN 'BILL' THEN jsonb_build_object(
            'buName', bu_user,
            'billingAction', (ARRAY['Facturar servicios y fletes', 'Facturar servicios', 'Facturar fletes'])[i % 3 + 1],
            'serviceContract', 'ARM' || (327441 + i * 13),
            'harvest', harvest,
            'certificationObservation', 'FL ' || (3890833 + i) || E'\nSS ' || (3890834 + i))
        WHEN 'LSG' THEN jsonb_build_object(
            'buName', bu_user,
            'brokerName', CASE WHEN i % 2 = 1 THEN 'FUTUROS Y OPCIONES COM SA' END,
            'buObservation', NULL,
            'certificationObservation', NULL,
            'settlementObservation', NULL,
            'paymentObservation', 'RM - RT - RI 3882292, 3882296, 3882804 EN ID ' || payment_id,
            'settlementControlObservation', NULL,
            'paymentControlObservation', NULL,
            'bankAccounts', jsonb_build_array(jsonb_build_object(
                'account', 'BANCO NACION - CC ' || (26226110056217 + i) || ' (K)', 'quantity', 'Completo', 'paymentDetail', NULL)))
        WHEN 'ADJ' THEN jsonb_build_object(
            'broker', NULL,
            'associatedDocument', 'RI - Factura por ventas',
            'adjustmentConcept', (ARRAY['Almacenaje (Factura)', 'Interests', 'Logistics service by transfer', 'Full RI refund of services', 'Exchange rate difference', 'Drying Excess Point'])[i % 6 + 1],
            'adjustmentInstrument', 'Nota de Credito (RM)',
            'collectorProducer', NULL,
            'associatedDocumentNumber', (3874209 + i * 11)::text,
            'harvest', harvest,
            'currency', 'USD',
            'commercialRequester', 'Carlos Adrian Bacan',
            'rate', '11.585',
            'adjustedTons', '2.0',
            'total', '23.17',
            'settlementAction', (ARRAY['Netear', 'Do not pay', 'Pay'])[i % 3 + 1],
            'adjustmentReason', 'Proceso Comercial',
            'observations', 'Dev almacenaje segun ok comercial sobre FC',
            'certificationComment', NULL,
            'paymentReviews', payment_id,
            'paymentControlComments', CASE WHEN status = 'Finished' THEN 'CDP OK' END,
            'adjustmentNumber', 'RM 6296' || (73 + i) || '-J7 1371051',
            'requestedBuUser', 'Carlos Milanese',
            'lastCertificationUser', 'Natalia Cappella',
            'lastPaymentUser', 'Serena Barbagallo',
            'lastPaymentControlUser', 'Gaston Manuel Farias',
            'bankAccounts', '[]'::jsonb)
        WHEN 'AFP' THEN jsonb_build_object(
            'buName', bu_user,
            'buObservation', 'Deuda vencida cancelada en ticket CTC00433' || (58 + i),
            'paymentObservation', payment_id,
            'paymentControlObservation', NULL,
            'bankAccounts', '[]'::jsonb)
        ELSE jsonb_build_object(
            'receiverClient', 'PROFERTIL S A',
            'freightCosts', 'EMISOR',
            'receiveCondition', 'ACOPIADOR',
            'commercialDiscount', 'EMISOR',
            'brokerIntervened', CASE WHEN i % 2 = 0 THEN 'SI' ELSE 'NO' END,
            'transferServices', 'NO',
            'broker', CASE WHEN i % 2 = 0 THEN 'FUTUROS Y OPCIONES COM SA' END,
            'totalKilos', (2000000 + i * 150000)::text,
            'serviceContract', 'ARM0333' || (508 + i),
            'buName', bu_user,
            'buObservation', NULL,
            'certificationObservation', CASE WHEN status = 'Canceled' THEN 'La nota no fue generada por la power app' END,
            'rt', NULL, 'j7d', NULL, 'nc', NULL, 'ri', NULL,
            'controlObservation', NULL)
       END
FROM seed_tickets
ORDER BY application_id, i;

-- ---------------- Section tables (ticket_lines.data) ----------------
-- Daily Action Ticket: Authorizations Sales Outstanding (row opens the accounts pop-up)
INSERT INTO app.ticket_lines (ticket_id, section, line_no, document_number, data)
SELECT t.id, 'AUTH_SALES_OUTSTANDING', l.n, '90121976' || l.n || 'A',
       jsonb_build_object(
           'salesNumber', CASE WHEN l.n < 4 THEN '901219762A' ELSE '901251310A' END,
           'salesType', 'DIAMONDS - PRODUCER - ARS - Barter',
           'slipNumber', (5224955 + l.n * 4)::text,
           'product', 'WHEAT BREAD',
           'peakYear', '2023/2024',
           'salesPrice', to_char(171243 + l.n * 3100, 'FM999,999'),
           'tonsPendingToSettle', to_char(31196 + l.n * 72000, 'FM999,999'),
           'availableTons', to_char(6211089 + l.n * 9500000, 'FM99,999,999'),
           'tonsToBeSettled', NULL,
           'settlementAction', CASE WHEN l.n < 4 THEN 'WE AWAIT CUSTOMER INSTRUCTIONS' ELSE 'EXCHANGE AND LIQUIDATE' END,
           'paymentAction', CASE WHEN l.n = 4 THEN 'PAY' END,
           'priorityPayment', CASE WHEN l.n = 4 THEN 'NORMAL' END,
           'salesDate', (5224955 + l.n * 4)::text,
           'salesTons', '600000',
           'tonsPendingCertified', '0',
           'vatIncluded', false,
           'accounts', (SELECT jsonb_agg(jsonb_build_object(
                                'account', CASE WHEN k = 5 THEN 'BANCO FRANCES - CB 0753027062 (2)' ELSE 'ECHEQ' END,
                                'type', CASE WHEN k = 5 THEN 'Rest' ELSE 'Por importe' END,
                                'amount', CASE WHEN k = 5 THEN NULL ELSE to_char(350000 + k * 50000, 'FM9,999,999.00') END)
                            ORDER BY k)
                        FROM generate_series(1, 5) AS k))
FROM app.tickets t JOIN app.applications a ON a.id = t.application_id AND a.code = 'DAT'
CROSS JOIN generate_series(1, 4) AS l (n);

INSERT INTO app.ticket_lines (ticket_id, section, line_no, document_number, data)
SELECT t.id, 'BALANCE_PRODUCER', l.n, (1970059 + l.n * 17614)::text,
       jsonb_build_object(
           'docNumber', (1970059 + l.n * 17614)::text,
           'subsidiary', 'CARGILL SACI DIAMOND',
           'docType', 'RI - Invoice',
           'balance', to_char(81757.80 * l.n, 'FM999,999.00'),
           'state', 'Defeated',
           'detail', 'INVOICE - TRIGOP - SERVICES - 50300001314' || l.n || ' - 11/30/2023 - Expiration: 12/15/23 - USD',
           'billingType', 'ARM0259302',
           'product', 'WHEAT BREAD',
           'peakYear', '2023/2024',
           'action', 'EXCHANGE',
           'settlementExchangeValue', NULL,
           'paymentValueToApply', NULL,
           'excuseInterest', false,
           'readjustment', false,
           'highlight', 'yellow')
FROM app.tickets t JOIN app.applications a ON a.id = t.application_id AND a.code = 'DAT'
CROSS JOIN generate_series(1, 2) AS l (n);

INSERT INTO app.ticket_lines (ticket_id, section, line_no, document_number, data)
SELECT t.id, s.section, 1, 'CPG ' || (10233259959 + t.id),
       jsonb_build_object(
           'subsidiary', t.branch,
           'certificate', (10233259959 + t.id)::text,
           'receiptType', 'Primaria',
           'grain', 'TRIGO PAN',
           'peakYear', '2023/2024',
           'kgsCertificated', to_char(30210 + t.id * 10, 'FM999,999'),
           'checkIn', s.check_in,
           'exchange', 'Canje')
FROM app.tickets t JOIN app.applications a ON a.id = t.application_id AND a.code = 'DAT'
CROSS JOIN (VALUES ('SERVICE_PENDING_BILL', 'Secado'), ('BILL_PENDING_FREIGHT', 'Flete corto')) AS s (section, check_in)
WHERE t.id % 2 = 0;

INSERT INTO app.ticket_lines (ticket_id, section, line_no, data)
SELECT t.id, 'UNSOLD_STOCK', 1,
       jsonb_build_object('elevator', t.branch, 'product', 'TRIGO PAN', 'subtype', 'Grado 2', 'peakYear', '2025/2026',
                          'kilosCert', to_char(120000 + t.id * 100, 'FM9,999,999'))
FROM app.tickets t JOIN app.applications a ON a.id = t.application_id AND a.code = 'DAT'
WHERE t.id % 3 = 0;

-- Secondary School Payment Ticket: documents to collect (COBRAR) and the final settlement to pay (PAGAR)
INSERT INTO app.ticket_lines (ticket_id, section, line_no, document_number, data)
SELECT t.id, 'PENDING_PAYMENT', l.n, CASE WHEN l.n < 6 THEN (327458 + l.n)::text ELSE '8345520' END,
       jsonb_build_object(
           'elevator', 'SECUNDARIA',
           'docNumber', CASE WHEN l.n < 6 THEN (327458 + l.n)::text ELSE '8345520' END,
           'client', t.producer_name,
           'cuit', t.producer_tax_id,
           'docType', CASE WHEN l.n < 6 THEN 'H7' ELSE 'L#' END,
           'detail', CASE WHEN l.n < 6 THEN 'AJUSTE - VARIOS' ELSE 'Liquidación Final C/Parcial' END,
           'balanceDoc', CASE WHEN l.n < 6 THEN '$4.915.911,44' ELSE '$-2.115.679,29' END,
           'paymentAction', CASE WHEN l.n < 6 THEN 'COBRAR' ELSE 'PAGAR' END,
           'issueDate', NULL,
           'contract', CASE WHEN l.n = 6 THEN '901486119A' END,
           'includedDocs', NULL,
           'combobox', NULL,
           'observations', NULL,
           'abSeller', t.producer_tax_id,
           'seller', t.producer_name,
           'highlight', CASE WHEN l.n = 6 THEN 'green' ELSE 'cream' END)
FROM app.tickets t JOIN app.applications a ON a.id = t.application_id AND a.code = 'SSPT'
CROSS JOIN generate_series(1, 6) AS l (n);

-- Payment Ticket Pending / LSG / Adjustment: producer documents (row opens the Pending Payment pop-up)
INSERT INTO app.ticket_lines (ticket_id, section, line_no, document_number, data)
SELECT t.id, 'PENDING_PAYMENT', d.n, d.doc_number,
       jsonb_build_object(
           'countryStation', t.branch,
           'docNumber', d.doc_number,
           'client', t.producer_name,
           'cuit', t.producer_tax_id,
           'docType', d.doc_type,
           'detail', d.detail,
           'balanceDoc', d.balance,
           'product', CASE WHEN a.code = 'ADJ' THEN 'SOJA POROTO' ELSE '631BAR' END,
           'paymentAction', CASE WHEN a.code = 'ADJ' THEN 'Netear' ELSE 'Aplicar deuda' END,
           'state', d.state,
           'excuseInterest', false,
           'readjustment', false,
           'docDate', d.doc_date,
           'maturityDoc', d.maturity,
           'daysDelay', d.days_delay,
           'highlight', CASE WHEN d.state = 'Vencido' THEN 'yellow' END,
           'harvest', '2025/2026',
           'transmitter', '0',
           'billingType', NULL,
           'createdDate', to_char(t.ticket_date, 'DD/MM/YYYY'),
           'aging', d.days_delay,
           'aging2', '2-Entre 0 y 30 dias',
           'accounts', '[]'::jsonb)
FROM app.tickets t
JOIN app.applications a ON a.id = t.application_id AND a.code IN ('PTP', 'LSG', 'ADJ')
CROSS JOIN LATERAL (VALUES
    (1, '36937',   'AH - Anticipo Financiero',   '- - 27/1/2026 - Vto:31/7/2026',                                                   '11481296.43', 'Vencido',  '27/1/2026', '31/7/2026', '21'),
    (2, '8391780', 'L# - Liquidación de granos', 'LIQUIDACION PRIMARIA - 330132047934 - 28/7/2026 - Vto:21/8/2026',                 '-7754826.03', 'A vencer', '28/7/2026', '21/8/2026', '0'),
    (3, '3858551', 'RI - Factura',               'FACTURA - MAIZ - SERVICIOS - 529000020910 - 28/7/2026 - Vto:12/8/2026',           '62926.99',    'Vencido',  '28/7/2026', '12/8/2026', '9')
) AS d (n, doc_number, doc_type, detail, balance, state, doc_date, maturity, days_delay)
WHERE a.code <> 'ADJ' OR d.n = 3;   -- an adjustment has its one associated document

-- LSG: loads
INSERT INTO app.ticket_lines (ticket_id, section, line_no, document_number, data)
SELECT t.id, 'LOAD', l.n, (8477853 + l.n * 9)::text,
       jsonb_build_object('gathering', t.branch, 'consignee', false, 'documentNumber', (8477853 + l.n * 9)::text,
                          'loadType', 'LSG', 'action', 'Aplicar a deuda y pagar',
                          'attachment', CASE l.n WHEN 1 THEN 'CARGIL 100.67.pdf' ELSE 'CARGIL 175.216.pdf' END)
FROM app.tickets t JOIN app.applications a ON a.id = t.application_id AND a.code = 'LSG'
CROSS JOIN generate_series(1, 2) AS l (n);

-- AF Payment: advances
INSERT INTO app.ticket_lines (ticket_id, section, line_no, document_number, data)
SELECT t.id, 'ADVANCE', 1, (44476 + t.id)::text,
       jsonb_build_object('gathering', t.branch, 'documentNumber', (44476 + t.id)::text, 'advanceType', 'Normal',
                          'ticketValidation', 'Carta Oferta (Adjuntar)', 'action', 'Pagar', 'paymentPriority', 'Adelanto de pago',
                          'attachment', 'CARGILL_SACI_ARGENTINA_-_' || t.ticket_code || '.pdf')
FROM app.tickets t JOIN app.applications a ON a.id = t.application_id AND a.code = 'AFP';

-- Bank accounts of LSG / Adjustment / AF Payment customers (Farmer Bank Accounts pop-up)
UPDATE app.tickets t SET details = t.details || jsonb_build_object('bankAccounts', jsonb_build_array(
        jsonb_build_object('account', 'BANCO NACION - CC 2622611005621' || (t.id % 10) || ' (K)', 'quantity', 'Completo', 'paymentDetail', NULL)))
FROM app.applications a
WHERE a.id = t.application_id AND a.code IN ('ADJ', 'AFP') AND t.id % 2 = 0;

-- ---------------- Attachments (files in backend/storage/attachments) ----------------
-- Every module has the "Attach File" list; LSG loads, AF Payment advances and RT link a file by name.
INSERT INTO app.ticket_attachments (ticket_id, file_name, title, category, mime_type, size_bytes, storage_path, uploaded_by, uploaded_at)
SELECT t.id, f.file_name, f.title, f.category, 'application/pdf', f.size_bytes, f.storage_path, t.assigned_user_id,
       t.created_at + interval '30 minutes'
FROM app.tickets t
JOIN app.applications a ON a.id = t.application_id
CROSS JOIN LATERAL (
    SELECT * FROM (VALUES
        ('DAT', 'RE OK liquidate and pay 750 TN of wheat WITH BARTER TIED TO DEBT - ' || t.ticket_code || '.pdf', 'Customer instructions', 'Email', 250880, 'gp-tool-invoice.pdf'),
        ('SSPT', 'Liquidacion final ' || t.ticket_code || '.pdf', 'Final settlement', 'Settlement', 131072, 'sjo-invoice-processing-invoice.pdf'),
        ('PTP', 'Orden de pago ' || t.ticket_code || '.pdf', 'Payment order', 'Payment Order', 319488, 'cbs-go-invoice.pdf'),
        ('BILL', 'Factura servicios ' || t.ticket_code || '.pdf', 'Services invoice', 'Invoice', 250880, 'freight-processing-invoice.pdf'),
        ('LSG', 'CARGIL 100.67.pdf', 'Load 1', 'Load', 250880, 'gp-tool-invoice.pdf'),
        ('LSG', 'CARGIL 175.216.pdf', 'Load 2', 'Load', 250880, 'freight-processing-invoice.pdf'),
        ('ADJ', 'Nota de credito ' || t.ticket_code || '.pdf', 'Credit note', 'Adjustment', 131072, 'rosario-go-freight-invoice.pdf'),
        ('AFP', 'CARGILL_SACI_ARGENTINA_-_' || t.ticket_code || '.pdf', 'Carta Oferta', 'Advance', 250880, 'latam-freight-process-invoice.pdf'),
        ('AFP', 'cancela deuda vencida.pdf', 'Debt cancellation', 'Payment', 131072, 'cbs-go-invoice.pdf'),
        ('RT', 'CARGILL_SACI_ARGENTINA_-_' || replace(t.producer_name, ' ', '_') || '.pdf', 'RT request', 'RT', 250880, 'rospbu-invoice-report-invoice.pdf')
    ) AS x (app_code, file_name, title, category, size_bytes, storage_path)
    WHERE x.app_code = a.code
) AS f;

UPDATE app.tickets t SET details = t.details || jsonb_build_object('attachment', ta.file_name)
FROM app.applications a, app.ticket_attachments ta
WHERE a.id = t.application_id AND a.code = 'RT' AND ta.ticket_id = t.id;

-- ---------------- History (field-level, as on the CBS GO History pages) ----------------
INSERT INTO app.ticket_history (ticket_id, action, field_name, old_value, new_value, performed_by_name, performed_at)
SELECT t.id, h.action, h.field_name, h.old_value, h.new_value, h.who, t.created_at + h.offset_min * interval '1 minute'
FROM app.tickets t
JOIN seed_tickets s ON s.ticket_code = t.ticket_code
CROSS JOIN LATERAL (VALUES
    (1, 'Created', NULL,                  NULL::text,                    NULL::text,                               s.bu_user,            0),
    (2, 'Changed', 'BU Country Station',  NULL,                          t.branch,                                 s.bu_user,            1),
    (3, 'Changed', 'Assigned User',       NULL,                          'Serena Barbagallo',                      'Serena Barbagallo',  20),
    (4, 'Changed', 'Payment Observation', NULL,                          s.payment_id,                             'Serena Barbagallo',  31),
    (5, 'Deleted', 'Assigned User',       'Serena Barbagallo',           NULL,                                     'Serena Barbagallo',  75),
    (6, 'Changed', 'Status',              'Assigned to Payment',         'Assigned to Payment Control',            'Serena Barbagallo',  75),
    (7, 'Changed', 'Status',              'Assigned to Payment Control', (SELECT name FROM app.statuses WHERE code = t.status), 'Diego Patta', 118)
) AS h (ord, action, field_name, old_value, new_value, who, offset_min)
WHERE h.ord <= 2
   OR (h.ord <= 4 AND t.status <> 'AssignedCertif')
   OR (h.ord <= 6 AND t.status IN ('AssignedPayCtrl', 'Finished', 'Canceled'))
   OR (h.ord = 7 AND t.status IN ('Finished', 'Canceled'))
ORDER BY t.id, h.ord;

COMMIT;

SELECT 'applications' AS tbl, count(*) AS row_count FROM app.applications
UNION ALL SELECT 'users', count(*) FROM app.users
UNION ALL SELECT 'tickets', count(*) FROM app.tickets
UNION ALL SELECT 'ticket_lines', count(*) FROM app.ticket_lines
UNION ALL SELECT 'ticket_attachments', count(*) FROM app.ticket_attachments
UNION ALL SELECT 'ticket_history', count(*) FROM app.ticket_history
UNION ALL SELECT 'statuses (active)', count(*) FROM app.statuses WHERE is_active;
