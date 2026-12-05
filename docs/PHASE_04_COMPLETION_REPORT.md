# Phase 04 — Completion Report

**Date:** 2026-12-05
**Phase:** 04 — Leave & Time-off Management
**Branch (all repos):** `claude/restopos-phase-4-scope-85fhzt`

## 1. Summary

Phase 04 adds leave & time-off management on top of the Phase 03 employee
foundation: tenant-defined leave types with entitlement policies, a working
calendar (configurable weekend + holidays), per-employee entitlements with
balances, and a leave-request lifecycle with single-step manager approval and
self-service.

It is tenant-scoped on both isolation layers, permission-gated at route and
service level, and verified by **51 end-to-end tests against live PostgreSQL +
Redis** (13 new for Phase 04). The suite is green on a from-scratch database.

**Core recovery (resolved):** the long-standing `restopos-erp-core` push blocker
(SHA-256 remote) is gone. The backend was restored with full history to a
recreated SHA-1 repository, **`restopos-erp-core-v2`**, which is now the source
of truth. The old `restopos-erp-core` repository no longer exists.

## 2. Design decisions (chosen this phase)

| Decision | Choice | Rationale / extension point |
|---|---|---|
| Accrual model | Fixed annual quota + pro-rata on hire | Simplest correct model; balance derived from requests (no ledger table). A periodic-accrual engine can layer on later. |
| Approval workflow | Single-step, approver = `Employee.managerId` | Lowest integration risk. Modeled as an approval-**step** table so multi-step chains are additive. |
| Working week & holidays | Tenant-level calendar; weekend configurable, **GCC Fri/Sat default** | Avoids the Sat/Sun correctness trap. Per-work-location calendars deferred. |

## 3. Deliverables

| Deliverable | Where | Status |
|---|---|---|
| Leave data model (8 tables) + `LeaveStatus` enum | `core/prisma/schema.prisma` | ✅ |
| Migration with RLS for every new table | `core/prisma/migrations/20261205052403_add_leave_management` | ✅ |
| Leave types + entitlement policies | `core/src/modules/leave/leave-types.service.ts` | ✅ |
| Working calendar (weekend + holidays) + net working-day engine, half-day support | `core/src/modules/leave/leave-calendar.service.ts`, `leave.util.ts` | ✅ |
| Entitlement + balance (fixed annual, pro-rata on hire; balance derived from requests) | `core/src/modules/leave/leave-entitlement.service.ts` | ✅ |
| Leave-request lifecycle (create, approve, reject, cancel) with single-step manager approval | `core/src/modules/leave/leave-requests.service.ts` | ✅ |
| Self-service (own requests / balance / approval inbox) + admin create-on-behalf | `core/src/modules/leave/leave.controller.ts` | ✅ |
| RBAC catalog + role grants (`leave.*`) | `core/src/modules/rbac/permissions.catalog.ts` | ✅ |
| Both isolation layers for all 8 tables (`STRICT_TENANT_MODELS` + RLS) | `core/src/common/prisma/prisma.service.ts` + migration | ✅ |
| RBAC seed race fix (fresh-DB; advisory lock) | `core/src/modules/rbac/rbac-seed.service.ts` | ✅ |
| OpenAPI spec (64 paths, +17) | `core/openapi/openapi.json` | ✅ |
| Phase 04 e2e acceptance tests (13 new) | `core/test/phase4-leave.e2e-spec.ts` | ✅ |

## 4. Acceptance criteria

| Criterion | Result | Evidence (e2e) |
|---|---|---|
| Net leave days exclude weekends and holidays | ✅ | Sun–Sun span with Fri/Sat weekend + 1 holiday → 5 days |
| Half-day leave is supported | ✅ | start-half over 3 working days → 2.5 days |
| Fixed annual entitlement with pro-rata on hire | ✅ | full year → 30; hired 2026-07-01 → ≈15.12 |
| Approved leave is deducted from balance | ✅ | entitled 30, taken 5, available 25 |
| The assigned manager (a plain member) can approve their report | ✅ | member-manager approve → 200 APPROVED |
| Segregation of duties (no self-approval) | ✅ | employee approving own request → 403 |
| Over-budget requests are rejected | ✅ | 3 working days vs quota 2 → 400 |
| Overlapping requests are rejected | ✅ | overlap with approved leave → 400 |
| No-approval types auto-approve | ✅ | unpaid type → immediately APPROVED |
| Approvals are audited | ✅ | `leave.request.approved` audit row asserted |
| Tenant isolation holds for leave data | ✅ | tenant B sees 0 types / 0 requests; direct get → 404 |

**Test totals:** 51 backend e2e passing (38 prior + 13 new); green on a fresh DB.

## 5. Security & design notes

- **Isolation (two layers, unchanged model):** the Prisma extension scopes all 8
  new tenant-owned tables by `tenantId` (fail-closed); RLS `tenant_isolation`
  policies were added and verified enabled for all 8 tables.
- **Least privilege:** config (types/policies/calendars/entitlements) requires
  tenant/organization-scoped `leave.*` permissions; approvals require either the
  assigned manager identity or `leave.request.approve` in the request's org
  scope; self-service is bounded to the caller's own linked employee.
- **Segregation of duties:** a user can never decide on their own leave request.
- **Correctness guards:** overlap detection, balance overdraw check (creation and
  re-checked at approval), minimum-request enforcement, and UTC-only date math to
  avoid timezone drift in day counting.
- **Fresh-DB seeding fix:** `@@unique([tenantId, name])` does not prevent
  duplicate *system* roles because Postgres treats `NULL tenant_id` as distinct;
  concurrent seeders (parallel e2e workers) are now serialized with a
  transaction-scoped advisory lock.

## 6. Known gaps and deferrals

- **Frontend not yet built** for leave (hr-web request form / balance / approval
  inbox) — endpoints are ready behind the existing BFF proxy.
- **Accrual:** only fixed-annual + pro-rata; periodic accrual, carryover
  execution, and tenure tiers are deferred (schema leaves room).
- **Approvals:** single-step only; multi-step chains (HR countersign, escalation)
  are deferred (approval-step table already supports ordering).
- **Calendars:** one tenant-level default calendar; per-work-location calendars
  deferred.
- **Leave spanning a year boundary** is attributed to its start-date year
  (documented simplification).
- **Tenant-stamped create inputs** use the codebase's existing `as never` idiom,
  which disables type-checking on those payloads — a pre-existing pattern worth a
  type-safe follow-up across all modules.

## 7. Repository status (end of Phase 04)

| Repo | State |
|---|---|
| `restopos-erp-core-v2` | ✅ restored (full history) + Phase 04 committed |
| `restopos-erp-infrastructure` | ✅ this report |
| `restopos-erp-web` | unchanged this phase |
| `restopos-hr-web` | unchanged this phase (leave UI is the next step) |
| `restopos-erp-integrations` | unchanged this phase |
