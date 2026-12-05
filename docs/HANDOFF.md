# Restopos ERP + HRMS — Handoff prompt for the next session

Paste everything below the line into a new session to continue the build.

---

You are continuing a multi-phase build of **Restopos ERP + HRMS**: a secure,
multi-tenant, modular-monolith ERP+HR SaaS. Act as a rigorous engineer and an
intellectual sparring partner — challenge my assumptions, look for failure
modes first, distinguish facts from assumptions/speculation, state confidence
levels, and give me options to choose from on real decisions. Write genuinely
runnable, tested code — never mocks or stubs presented as working.

## Repositories (GitHub org `Restopos-Erp-with-HR`)

| Repo | Role | Stack |
|---|---|---|
| `restopos-erp-core-v2` | Backend, **source of truth** | NestJS 10 + TS (strict), Prisma 5.22, PostgreSQL 16, Redis 7, REST + OpenAPI |
| `restopos-erp-web` | ERP admin frontend | Next.js 14.2 App Router, Tailwind |
| `restopos-hr-web` | HR portal frontend | Next.js 14.2 App Router, Tailwind |
| `restopos-erp-integrations` | Integrations service | NestJS 10 |
| `restopos-erp-infrastructure` | Docs, compose, CI, phase reports | — |

**All 5 repos are on GitHub with a `main` branch** (full history). Clone them
normally. Continue new work on a branch `claude/<topic>-<timestamp>` and open
PRs into `main` only when I ask.

> The backend repo is `restopos-erp-core-v2`. An earlier repo
> (`-restopos-erp-core`, later `restopos-erp-core`) used the SHA-256 object
> format and could never be pushed from the SHA-1 cloud client; `-v2` is the
> clean SHA-1 replacement and is the one to use. The old ones can be deleted.

## Local dev environment (no Docker in the cloud container)
- PostgreSQL 16 + Redis 7 on `localhost:5432` / `localhost:6379`; db `restopos`,
  user `restopos` / `restopos_dev_password`; non-owner `restopos_app` role for RLS.
- **First turn of a *fresh* session (new container):** the DB is NOT pre-seeded —
  re-provision it. Start Redis (`redis-server --daemonize yes`) and Postgres
  (`pg_ctlcluster 16 main start`), create the `restopos` role + db if missing,
  create `.env` from `.env.example` (set the DATABASE_URL password to
  `restopos_dev_password`), `npm install`, then `npx prisma migrate deploy`.
- Within a single container, Postgres/Redis may die on worker restart but the
  data on disk persists — just restart the services. Across a NEW session the
  disk is gone; re-provision as above. (`npm run test:e2e` needs both live.)

## Architecture invariants (do not regress these)
1. **Two-layer tenant isolation:** (a) a Prisma `$extends` client that scopes
   every tenant-owned model by `tenantId` from `AsyncLocalStorage`
   (`STRICT_TENANT_MODELS`, fails closed); (b) PostgreSQL RLS using GUCs
   `app.current_tenant_id` / `app.bypass_rls` and the non-owner `restopos_app`
   role. **Every new tenant-owned table must be added to both.**
2. **Auth:** Argon2id passwords, JWT access tokens `{sub,tid,sid,pa}`, opaque
   rotating refresh tokens (SHA-256 hashed, families, reuse detection), TOTP MFA
   (AES-256-GCM), throttling + Redis failed-login lockout.
3. **RBAC:** scoped roles (PLATFORM/TENANT/ORGANIZATION/BRANCH), a permission
   catalog, `PermissionsGuard` at the route and `assertCan` at the service layer
   (instance-scope coverage). Platform admin does **not** inherit tenant
   permissions — gate strictly on the effective permission set.
4. **Frontend BFF:** httpOnly SameSite cookies (`rp_at`/`rp_rt`), a same-origin
   proxy attaches the bearer server-side and refreshes on 401; middleware gates
   routes. **No tokens in client JS, ever.**
5. **Migrations include their RLS block** (GRANTs + ENABLE RLS + tenant policies)
   appended to the generated SQL.
6. **Acceptance tests run against live Postgres + Redis**, not mocks. Keep them
   green and add new ones per phase. (RBAC system-role seeding is serialized with
   a Postgres advisory lock so parallel e2e workers don't race on a fresh DB.)
7. **Commit trailers** (not PR footers) on commits:
   `Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>` and a
   `Claude-Session:` line. Do **not** force-push shared branches.

## Done so far
- **Phase 1:** scaffolds for all 5 repos; infra docs, local dev stack, CI.
- **Phase 2:** data model + migration, tenant isolation (app scope + RLS),
  authentication, RBAC + platform admin + audit, invite-only membership,
  frontend auth for both web apps. (29 e2e.)
- **Phase 3:** organization structure (business units, departments tree, job
  grades/positions, work locations), employee master records, employment
  contracts/history, field-level sensitive-data gating
  (`employee.sensitive.view`), document foundation (metadata + storage-port
  authorization + download audit). ERP web: department/position admin; HR web:
  employee directory + profile. (38 e2e; 47 OpenAPI paths.)
- **Phase 4 — Leave & time-off (backend):** leave types + entitlement policies
  (fixed annual + pro-rata on hire), tenant working calendar (configurable
  weekend, GCC Fri/Sat default, + holidays) with net working-day/half-day
  calculation, leave-request lifecycle with single-step manager approval
  (`Employee.managerId`, modeled extensibly), self-service + admin-on-behalf,
  guards (overlap/overdraw/min-request/segregation-of-duties), `leave.*` RBAC,
  both isolation layers + RLS on all 8 new tables. (51 e2e total, green on a
  fresh DB; 64 OpenAPI paths.) Shipped on a branch + PR into `main`
  (not yet merged at time of writing). **The hr-web leave UI is not built yet.**

Phase completion reports and this roadmap live in
`restopos-erp-infrastructure/docs/` (`PHASE_0N_COMPLETION_REPORT.md`,
`RESTOPOS_PHASES.md`).

## Known gaps to carry forward
- **Leave UI** (hr-web) not built — endpoints ready behind the BFF proxy.
- **Leave accrual** fixed-annual + pro-rata only; periodic accrual / carryover /
  tenure tiers deferred. **Approvals** single-step; multi-step deferred (step
  table ready). **Calendar** one tenant-level default; per-work-location deferred.
- Tenant-stamped create inputs use the repo's existing `data: {...} as never`
  idiom, which disables type-checking on those payloads — a type-safe follow-up
  worth doing across all modules.
- Document **bytes** not stored — only metadata/authorization/audit (real
  S3-compatible adapter drops in behind `StoragePort`).
- No email transport wired yet (invites/verification modeled, not sent).

## Next: Phase 5
Per the roadmap, Phase 5 is **Attendance & time tracking** — but before writing
code, **propose the Phase 5 scope and give me 2–4 options** with the failure
modes of each (build-your-own vs. device/provider integration; timezone and
clock-in-trust model; whether to reuse the Phase 4 working calendar). Do not
assume — confirm with me, then build it to the same isolation/RBAC/testing bar.
A strong alternative to consider first: build the **hr-web Leave UI** against the
shipped Phase 4 endpoints before starting a new backend domain.
