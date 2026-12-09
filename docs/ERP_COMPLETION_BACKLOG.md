# ERP + HRMS Completion Backlog

> Status snapshot: 2026-12-10. This is a cross-repository delivery backlog, not a claim that every item has been re-audited at field or UX level. Items marked **audit required** must be verified against current routes, UI, schema, tests, and deployment before implementation is started or completion is claimed.

## Delivery rules

- Work in feature branches and submit pull requests; do not commit directly to `main`.
- Backend business rules and authorization remain in `restopos-erp-core`; web apps consume the core API through their typed API clients.
- Every feature needs permission checks, tenant/branch scoping, validation, loading/empty/error states, tests, and relevant audit events.
- Preserve Arabic/English support, RTL layout, and locale-aware dates/numbers/currency.
- Mark an item complete only after implementation, automated tests, and an end-to-end acceptance check.
- For Saudi statutory features (ZATCA, WPS/Mudad, GOSI), validate against current official specifications and a qualified compliance review. Do not describe a preview/calculator as certified compliance.

## Verified delivery update — 2026-12-10

The following implementation PRs have been merged into their repositories. This records
code integration and CI evidence only; it does not mark manual acceptance or production
release as complete.

| Work item | Integrated evidence | Remaining acceptance |
|---|---|---|
| Inventory stock operations | ERP web PR #11 | Verify branch/warehouse scope, count approval, adjustment reasons and movement history. |
| RBAC administration | Core PR #30 + ERP web PR #12 | Run the authorization matrix, privilege-escalation and cross-tenant tests. |
| ZATCA console | ERP web PR #13 | Verify actual Phase 2 API lifecycle separately from Phase 1 QR generation; do not claim live clearance without sandbox evidence. |
| Master-data edit workflows | ERP web PR #15 | Complete field-level CRUD/detail audit and verify audit history. |
| Cost-centre and AR/AP GL console | ERP web PR #18 | Verify account validation, open-period rules, draft posting, idempotency and reconciliation. |
| Direct invoice creation | ERP web PR #19 | Test standard/simplified invoice types, seller tax profile, VAT calculations and issue workflow. |
| HR back-office localization | HR web PR #20 | Run Arabic RTL / English LTR regression at desktop and mobile widths. |
| Private payslip object storage | Core PR #31 | Verify encryption, tenant-scoped access, signed-download expiry, retention and migration of existing files. |
| Durable email queue | Integrations PR #1 | Configure provider, test retries/dead-letter/idempotency and add localized templates and operational alerts. |
| HR training and certifications | Core PR #35 + HR web PR #22 | Backend, migration, HR portal and API authorization are merged; PostgreSQL/Redis e2e suite is now enforced in CI. Complete business acceptance and role-matrix review. |
| Saudi WPS export preparation | Core PR #37 + HR web PR #23 | Legacy HRSD bank-file generation, validation, audit record and sensitive-data permission gate are merged. Confirm the current bank/Mudad SIF layout and obtain bank acceptance before use; no Mudad upload is implemented. |
| Tap + Moyasar payment adapters | Integrations PR #4 | Hosted-charge / Payment Intent APIs and signature-verified webhooks are merged; verified events are deduplicated and queued in Redis. Core event consumer, invoice settlement, refunds and sandbox acceptance remain open. |
| Revenue trend analytics | Core PR #39 + ERP web PR #21 | Monthly issued-invoice trend API and localized English/Arabic dashboard are in review; merge only after backend and UI CI pass. |
| PostgreSQL/Redis e2e CI | Core PR #36 | Dedicated database/cache service job, migration deploy and e2e suite are merged; maintain this as a required release gate. |
| Production deployment baseline | Infrastructure PR #2; container images merged in core PR #33, ERP web PR #17, HR web PR #21 and integrations PR #2 | Staging/production deployment, rollback, migration gate and health-check rehearsal remain unperformed. |
| Backup/restore baseline | Infrastructure PR #2 | Run restore drills; define and evidence RPO/RTO and retention. |

### Audits completed

- **Integrations source audit (follow-up 2026-12-10):** Tap and Moyasar are now registered in connector discovery. Provider webhooks are signature-verified and normalized events are deduplicated into a Redis Stream. The stream consumer that forwards events to core and settles ERP invoices is not implemented. The durable email queue is present, but delivery provider configuration and worker operations remain open. No SMS/OTP or delivery provider has been selected.
- **Infrastructure source audit:** production Compose/Caddy baseline and backup/restore scripts are present. It is a single-host baseline, not a high-availability deployment; centralized monitoring, alerting and tracing remain open.
- **WPS/Mudad:** core PR #37 now provides a legacy HRSD bank-file preparation format, employee/bank validation, audit metadata and secure download. It is not a certified current Mudad SIF and does not upload to Mudad or initiate bank transfers. Confirm the current bank/Mudad specification and complete bank acceptance testing before production use.

### Additional HRMS gap discovered

- **Training and certifications:** backend and HR portal are merged (core PR #35, HR web PR #22). The PostgreSQL/Redis e2e suite now runs in CI; complete role-matrix, Arabic/English and operational acceptance.

## Workstream A — ERP web completion

Repository: `restopos-erp-web` (with API work in `restopos-erp-core-v2` where needed).

### High priority
- [ ] **ZATCA e-invoicing console** — build a UI for invoice submission/status, clearance/reporting state, validation errors, retry/reconciliation, and audit history. First audit the available backend routes and distinguish Phase 1 QR support from Phase 2 integration.
- [ ] **Inventory stock operations** — consoles for stock counts, adjustments, and stock movements, with approval/confirmation, reason codes, branch/warehouse scoping, and a traceable movement ledger.
- [ ] **RBAC administration** — manage roles, permissions, and user-role assignments; enforce least privilege and prevent privilege escalation or cross-tenant access.

### Medium priority
- [ ] **Cost-centers CRUD** — list/create/edit/archive cost centers, validation, hierarchy if supported by the domain model, and assignment/reporting integration.
- [ ] **AR/AP GL configuration** — UI for ledger/account mappings, validation of required accounts, and safe change history.
- [ ] **Edit workflows across master data** — audit products, suppliers, warehouses, customers, and accounts; add missing edit/update/archive/detail flows. The initial audit reported create-without-edit patterns, but exact coverage needs a field-level audit.
- [ ] **AR invoice → GL posting** — audit the API and UI workflow; add posting action/status, idempotency, validation, reversal handling, and reconciliation visibility where missing.

### Low priority
- [ ] **Direct invoice creation** — provide a direct create flow where not already covered by sales-order conversion; verify tax, customer, line-item, and posting behavior.
- [ ] **Detail views** — fill the missing record detail pages and link related transactions/history.

## Workstream B — Localization completion

Repositories: `restopos-erp-web`, `restopos-hr-web`.

- [ ] **ERP feature pages** — translate all feature-page labels, forms, tables, validation messages, dialogs, empty/error states, and generated UI strings; current audit says navigation/chrome is translated but feature pages remain English.
- [ ] **HR back-office pages** — translate payroll runs, employees, recruitment, performance, and onboarding. Employee-facing time, payslips, leave, directory, scheduling, and goals were reported translated; verify consistency and missing strings.
- [ ] **Locale QA** — test Arabic RTL and English LTR at desktop/mobile widths; verify dates, numbers, currency, pluralization, long labels, and mixed Arabic/Latin identifiers.

## Workstream C — Blocked backend capabilities

Repository: `restopos-erp-core-v2` and supporting services.

- [x] **WPS export preparation (legacy HRSD format)** — merged in core PR #37 with employee/bank validation, payroll reconciliation, audit record and secure download. **Still blocked for statutory production use:** confirm the current Mudad/bank SIF specification and pass bank acceptance; direct Mudad upload is not implemented.
- [x] **S3 payslip storage foundation** — core PR #31 adds private object storage and tenant-scoped signed downloads. Verify encryption, expiry, retention/deletion, migration of existing files and production bucket policy before release.
- [ ] **Queues and email delivery** — encrypted durable email queue foundation is present. Finish worker/provider delivery, retry/backoff, dead-letter handling, delivery status, localized templates, idempotency and operational monitoring. Do not send duplicate payroll or employee notifications.

## Workstream D — Integration service audit and delivery

Repository: `restopos-erp-integrations`.

- [x] **Audit current implementation** — connector registry, configuration, health checks and provider adapters were re-audited on 2026-12-10. Tap and Moyasar are registered; email queue is present. Continue to verify each connector against live sandbox credentials and provider acceptance.
- [ ] **Connector framework hardening** — secrets management, tenant-aware configuration, timeouts, retries, rate limits, idempotency, structured logs, health/metrics, and contract tests.
- [x] **Payment connector foundation** — Tap and Moyasar adapters are merged in integrations PR #4. Remaining: sandbox acceptance, refunds/reconciliation, core event consumer and invoice settlement. SMS/OTP and delivery providers remain unselected pending requirements and credentials.
- [ ] **Webhooks and sync** — Tap/Moyasar inbound signatures and Redis event deduplication are implemented. Build the stream consumer, core-side idempotency, delivery retries/dead-letter handling and reconciliation tooling.

## Workstream E — Infrastructure and release readiness

Repository: `restopos-erp-infrastructure`.

- [ ] **Audit infrastructure repo** — inspect compose files, CI workflows, reusable templates, environments, secrets handling, deployment manifests, backup/restore, monitoring, alerting, and runbooks. README confirms local PostgreSQL/Redis and shared standards, but production readiness is not established by the README.
- [ ] **Production deployment** — repeatable staging/production deployment, environment separation, secret rotation, health checks, rollback, and migration gates.
- [ ] **Backups and disaster recovery** — encrypted backup/restore scripts and runbook are present. Run restore drills, define/evidence RPO/RTO and retention, and add automated backup verification.
- [ ] **Observability** — centralized structured logs, metrics, tracing/correlation IDs, alerting, queue health, and business-critical failure alerts.
- [ ] **Security and release QA** — dependency/security scans, tenant-isolation tests, authorization matrix, penetration review, load/performance tests, accessibility/localization checks, and release checklist.

## Recommended execution order

1. **Finish in-review work:** merge revenue trend backend/UI after CI; complete reporting acceptance. Reconcile all open PRs against the current main branches.
2. **Close high-severity ERP surfaces:** stock operations, RBAC administration, and ZATCA console (with Phase 2 scope explicitly validated).
3. **Complete master-data and finance workflows:** edit/detail surfaces, cost centers, AR/AP GL configuration, AR invoice posting, direct invoice flow.
4. **Finish localization:** ERP feature pages, HR back-office pages, then Arabic/English regression QA.
5. **Complete integrations:** build the payment Redis-stream consumer and core invoice settlement; validate WPS/Mudad bank format; select SMS/OTP and delivery providers; complete email delivery.
6. **Deliver production readiness:** monitoring/alerting, backup restore drills, security/load/accessibility review, staging deployment, rollback and production verification.

## Definition of done

A backlog item is done only when:
- API and UI behavior are implemented and documented;
- tenant, company, branch, and permission boundaries are tested;
- unit/integration/e2e tests pass in CI;
- Arabic and English behavior is verified where applicable;
- error, retry, audit, and reconciliation behavior is covered;
- operational/security implications are addressed;
- a reviewer can verify the result from the PR and acceptance evidence.

## Audit caveats

The initial ERP-web gaps were reported from endpoint-coverage analysis only. They identify likely missing UI surfaces, not field-level correctness or UX completeness. Infrastructure and integrations were previously unexamined; README review confirms their stated scope but does not substitute for source-level audit. WPS/Mudad, S3 storage, and queues/email are carried forward as blocked items from the prior implementation session and must be revalidated against the current branch state.
