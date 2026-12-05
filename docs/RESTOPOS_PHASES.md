# Restopos ERP + HRMS — Phase Roadmap

**Status legend:** ✅ done & tested · 🔜 proposed (confirm scope before building)

> Phases 1–4 are factual — built, committed, and verified by live tests.
> Phases 5–9 are the **proposed** forward plan. Confirm/adjust scope at the
> start of each phase; do not treat 5–9 as a fixed spec.

> **Numbering note:** Phase 4 shipped as **Leave & time-off** (not Attendance).
> Leave was built first because it only needs its own working calendar, not an
> attendance system — so Attendance moved to Phase 5. See §Phase 4 / §Phase 5.

---

## ✅ Phase 1 — Foundations & scaffolding
All 5 repos scaffolded and runnable. Architecture docs, coding standards, local
dev stack (Postgres + Redis), CI. NestJS core boots; both Next.js apps build.

## ✅ Phase 2 — Identity, tenancy & access control
- Multi-tenant data model + migration with RLS.
- Two-layer tenant isolation: Prisma `$extends` scoping + PostgreSQL RLS.
- Authentication: Argon2id, JWT access tokens, rotating opaque refresh tokens
  (families + reuse detection), TOTP MFA (AES-256-GCM), throttling + Redis
  lockout.
- RBAC: scoped roles (PLATFORM/TENANT/ORGANIZATION/BRANCH), permission catalog,
  route + service-level guards, platform admin, audit log.
- Invite-only tenant membership.
- Frontend auth for both web apps (httpOnly-cookie BFF, no tokens in client JS).
- **29 e2e tests.**

## ✅ Phase 3 — Organization & employee foundation
- Org structure: business units, departments (tree), job grades/positions, work
  locations.
- Employee master records (can exist before a user account; collision-safe
  `EMP-#####` numbers), employment contracts & history, field-level
  sensitive-data gating, document foundation (authorization + download audit).
- ERP web: department/position admin. HR web: employee directory + profile.
- **38 e2e tests total · typecheck clean · 47 OpenAPI paths.**

## ✅ Phase 4 — Leave & time-off management
- Leave types + entitlement policies (**fixed annual quota + pro-rata on hire**;
  balance derived from requests, no separate ledger).
- Tenant-level **working calendar**: configurable weekend (**GCC Fri/Sat
  default**) + holidays; net working-day calculation with half-day support
  (UTC-only date math).
- Leave-request lifecycle (create / approve / reject / cancel) with
  **single-step manager approval** off `Employee.managerId`, modeled as an
  approval-step table so multi-step chains are additive later.
- Self-service (own requests / balance / approval inbox) + admin create-on-behalf.
- Guards: overlap, overdraw, minimum-request, segregation of duties (no
  self-approval). RBAC `leave.*` + role grants; both isolation layers + RLS on
  all 8 new tables.
- Also fixed a pre-existing fresh-DB RBAC seed race (advisory-lock serialization).
- **51 e2e tests total (13 new) · green on a fresh DB · 64 OpenAPI paths.**
- Backend only; the HR-web leave UI is not built yet (see gaps).

---

## 🔜 Phase 5 — Attendance & time tracking  *(proposed)*
Shifts/schedules, clock-in/out, time entries, overtime rules. Feeds payroll
later. Can **reuse/extend the Phase 4 working calendar** (weekend + holidays)
rather than introduce a parallel one. Decision to confirm: build-your-own vs.
integrate a device/provider; timezone & clock-in-trust model.

## 🔜 Phase 6 — Payroll  *(proposed)*
Pay components, earnings/deductions, tax/statutory rules (jurisdiction-specific —
scope carefully), payslip generation, pay runs. Consumes attendance + leave +
compensation. **Highest-risk phase** (correctness + compliance); sequence it only
after Leave (4) and Attendance (5) are solid.

## 🔜 Phase 7 — ERP operational core  *(proposed)*
The "ERP" half: product catalog, inventory/stock, suppliers, purchasing, orders.
Restaurant angle (if Restopos = restaurant POS): menus, recipes, stock depletion.
Confirm the exact business domain before starting — this is the biggest unknown.

## 🔜 Phase 8 — Reporting, dashboards & analytics  *(proposed)*
Cross-domain reporting, KPIs, exports, scheduled reports. Read models/materialized
views for performance without breaking tenant isolation.

## 🔜 Phase 9 — Integrations, notifications & hardening  *(proposed)*
Wire `restopos-erp-integrations`: email transport (invites/verification — currently
modeled, not sent), webhooks, 3rd-party connectors. Real object storage behind the
existing `StoragePort`. Security hardening pass, rate-limit review, observability.

---

## Carry-forward gaps
- **Leave UI not built** — hr-web request form / balance / approval inbox against
  the shipped Phase 4 endpoints (next natural frontend task).
- **Leave accrual** is fixed-annual + pro-rata only; periodic accrual, carryover
  execution and tenure tiers are deferred (schema leaves room).
- **Leave approvals** are single-step; multi-step chains deferred (step table ready).
- **Working calendar** is one tenant-level default; per-work-location deferred.
- Document **bytes** not stored yet — only metadata/authorization/audit (real
  S3-compatible adapter drops in behind `StoragePort`; Phase 9).
- No **email transport** wired (Phase 9).
- **No automated frontend tests** — both web apps verified by build/typecheck
  only. Consider a Playwright smoke test (login → gated page) before heavy UI work.

## Standing bar for every phase
Same isolation (app scope + RLS on every new tenant-owned table), RBAC
(route + service guards), migrations-carry-their-RLS-block, and
live-DB acceptance tests. Keep all existing tests green.
