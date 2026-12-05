# Phase 02 — Completion Report

**Date:** 2026-12-05
**Phase:** 02 — Identity, Multi-Tenancy, and Access Control
**Branch (all repos):** `claude/new-session-y79prq`

## 1. Summary

Phase 02 delivered the platform's identity and access foundation: a multi-tenant
data model with two-layer tenant isolation, a complete authentication system
(password + MFA + refresh-token rotation), scoped role-based access control, a
cross-tenant platform-administration surface, an audit trail, and secure
frontend authentication for both web apps.

Everything is **runnable and verified**, not mocked. The backend is proven by **29
end-to-end tests against live PostgreSQL + Redis**; the frontend auth chain was
**verified live end-to-end** against the running backend.

As in Phase 01, `restopos-erp-core` is complete locally but **cannot be pushed**
because its pre-existing remote is a SHA-256 repository (see §6). The two web
apps and this infrastructure repo are pushed.

## 2. Deliverables

| Deliverable | Where | Status |
|---|---|---|
| Multi-tenant data model + migration | `core/prisma/schema.prisma`, `core/prisma/migrations` | ✅ built & verified (push blocked) |
| App-layer tenant scoping (Prisma `$extends` + `AsyncLocalStorage`) | `core/src/common/prisma`, `core/src/common/tenant` | ✅ |
| PostgreSQL Row-Level Security (defense-in-depth) | migration SQL (`restopos_app` role, GUC policies) | ✅ available; runtime use documented |
| Authentication (Argon2id, JWT access, opaque rotating refresh, reuse detection) | `core/src/modules/auth` | ✅ |
| TOTP MFA (AES-256-GCM encrypted secrets) | `core/src/modules/auth/mfa.service.ts` | ✅ |
| Failed-login lockout + throttling | `core/src/modules/auth`, `ThrottlerModule` | ✅ |
| Scoped RBAC (catalog, system roles, scope coverage, guards) | `core/src/modules/rbac` | ✅ |
| Platform administration (tenant provisioning, activate/suspend, admins, audit view) | `core/src/modules/platform` | ✅ |
| First-platform-admin bootstrap (env-driven, idempotent) | `core/src/modules/platform/platform-bootstrap.service.ts` | ✅ |
| Audit trail (immutable, correlation-id aware) | `core/src/modules/audit` | ✅ |
| Users / organizations / branches (tenant-scoped, permission-gated) | `core/src/modules/{users,organizations,branches}` | ✅ |
| OpenAPI spec (31 paths) + generator | `core/openapi/openapi.json`, `npm run openapi:gen` | ✅ |
| Frontend auth — ERP (BFF, httpOnly cookies, permission-aware shell) | `restopos-erp-web` | ✅ pushed |
| Frontend auth — HR (BFF, self-service portal) | `restopos-hr-web` | ✅ pushed |
| Phase 02 acceptance tests (29 e2e) | `core/test/*.e2e-spec.ts` | ✅ |

## 3. Acceptance criteria

| Criterion (from the master plan) | Result | Evidence |
|---|---|---|
| A tenant cannot read another tenant's data | ✅ | `rbac-platform.e2e` isolation test; `tenant-isolation.e2e` (app scope + RLS) |
| No access to a resource without a valid scoped assignment | ✅ | `rbac-platform.e2e` (route gate denies before assignment) |
| Instance-level scope is enforced (not just "has permission") | ✅ | branch_manager bound to one branch: 200 on its branch, 403 on a sibling |
| Custom tenant roles are enforced | ✅ | custom role grants exactly `organization.view`, nothing more |
| Platform and tenant are distinct scopes | ✅ | tenant owner 403 on `/platform/*`; platform admin 403 on `/rbac/*` |
| Forged / tampered tokens are rejected | ✅ | tampered access token → 401 |
| Refresh-token theft is contained | ✅ | `auth.e2e` reuse-detection revokes the family |
| MFA can be enrolled and is enforced at login | ✅ | `auth.e2e` MFA enroll/confirm/verify |
| A suspended tenant blocks its users | ✅ | login → 403 after suspend |
| Tenant membership is invite-only | ✅ | self-registration into a tenant → 403, no user created |

**Test totals:** 29 backend e2e passing (tenant-isolation 4, app 2, auth 10, rbac-platform 13).

## 4. Security posture

- **Isolation is two-layered.** The primary control is app-layer: every tenant-owned
  query is scoped by a Prisma client extension reading the request's tenant context
  from `AsyncLocalStorage`; it **fails closed** when no context is present and the call
  is not an explicit bypass. RLS policies and a non-owner `restopos_app` role provide
  defense-in-depth at the database.
- **Credentials:** Argon2id password hashing; refresh tokens are opaque, stored only as
  SHA-256 hashes, rotated on every use, grouped into families with reuse detection;
  TOTP secrets encrypted at rest (AES-256-GCM).
- **Frontend holds no tokens.** Both web apps use a Backend-for-Frontend: tokens live in
  `httpOnly`, `SameSite=Lax` cookies (`Secure` in production); the browser talks only to
  a same-origin proxy that attaches the bearer server-side and rotates on 401. This
  removes the XSS token-theft surface.
- **Least privilege in the UI:** navigation and actions are gated on the user's effective
  permission set from `/auth/me`. A platform admin is deliberately **not** a blanket
  override, so the client never shows actions the backend would reject.
- **Audit:** administrative and auth events are recorded immutably with actor, scope and
  correlation id; secrets are never logged.

## 5. Live verification (frontend)

Driven against the running core API via the ERP app's BFF:

1. Login → `httpOnly` `rp_at` + `rp_rt` cookies issued; no tokens in the response body.
2. `/api/proxy/auth/me` → 200 with the user's permissions (proxy attached the bearer).
3. `/api/proxy/platform/tenants` → 200 for a platform admin.
4. Unauthenticated `/dashboard` → 307 redirect to `/login?next=/dashboard` (middleware).
5. Platform admin on a tenant route (`/rbac/roles`) → 403 (scope separation end-to-end).
6. Corrupted access cookie + valid refresh → proxy transparently rotated and returned 200.

## 6. Known gaps and deferrals

- **`restopos-erp-core` is not pushed.** Its remote is a SHA-256 repository; a SHA-1 client
  cannot push to it, and renaming does not change the object format. **Action required:**
  delete the existing `restopos-erp-core` repo and create a fresh (empty, SHA-1) one, then
  the local branch (now 5 commits) pushes normally. A `git bundle` backup is kept current
  in the session scratchpad.
- **RLS runtime enforcement.** The running backend connects as the DB owner, so RLS is
  verified and available (via `runInTenantContext`) but not the live enforcement path;
  running the app as `restopos_app` is production hardening deferred to a later phase.
- **Email transport is not wired.** Email-verification and password-reset tokens are
  returned in dev responses so the flows are testable; a real mail provider must replace
  this before production, and the reset UI already assumes a link carrying `userId`+`token`.
- **New-tenant self-signup is intentionally absent.** Tenants are provisioned by platform
  admins. If public signup is wanted later, it must be a distinct provisioning flow (tenant
  + owner + verification/billing), never the `/auth/register` endpoint.

## 7. Repository status (end of Phase 02)

| Repo | Object format | State |
|---|---|---|
| `restopos-erp-infrastructure` | SHA-1 | ✅ pushed (this report) |
| `restopos-erp-web` | SHA-1 | ✅ pushed |
| `restopos-hr-web` | SHA-1 | ✅ pushed |
| `restopos-erp-integrations` | SHA-1 | ✅ pushed (unchanged this phase) |
| `restopos-erp-core` | SHA-256 (defective remote) | ⛔ local only — 5 commits, bundle backed up |
