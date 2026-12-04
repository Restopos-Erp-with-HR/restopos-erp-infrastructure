# System Architecture

**Status:** Phase 01 baseline — approved architecture for incremental delivery.
**Last updated:** 2026-12-04

## 1. Overview

Restopos ERP + HRMS is a **modular monolith**: a single deployable backend
(`restopos-erp-core`) organized into strongly bounded domain modules, fronted by
separate web applications and supported by an integrations service and shared
infrastructure.

The architecture is deliberately **not** microservices. Clear module boundaries
are maintained so that a module *could* be extracted into its own service later
if scale demands it, but extraction is not part of the initial delivery.

```
                 ┌──────────────────────┐   ┌──────────────────────┐
                 │   restopos-erp-web    │   │    restopos-hr-web    │
                 │   (Next.js ERP UI)    │   │  (Next.js HR + ESS)   │
                 └───────────┬──────────┘   └───────────┬──────────┘
                             │  HTTPS / REST (OpenAPI)   │
                             └─────────────┬─────────────┘
                                           ▼
                           ┌───────────────────────────────┐
                           │        restopos-erp-core        │
                           │      (NestJS modular monolith)   │
                           │  identity · org · hr · payroll   │
                           │  finance · erp-ops · reporting   │
                           └───────┬───────────────┬─────────┘
                                   │               │
                       ┌───────────▼──┐      ┌──────▼───────────┐
                       │  PostgreSQL  │      │      Redis        │
                       │ (source of   │      │ (cache / queues) │
                       │   record)    │      └──────────────────┘
                       └──────────────┘
                                   ▲
                                   │ REST / webhooks / queues
                     ┌─────────────┴──────────────┐
                     │  restopos-erp-integrations  │
                     │  (adapters to external sys) │
                     └─────────────────────────────┘

   restopos-erp-infrastructure: docker-compose, CI/CD, docs, deployment, monitoring
```

## 2. Core principles

1. **Backend is the source of truth.** All business rules live in `restopos-erp-core`.
   Frontends never embed business logic or access the database directly.
2. **Server-enforced scope.** Tenant → organization → branch scoping is enforced on
   the server for every request. The client is never trusted for authorization.
3. **Explicit module boundaries.** Modules communicate through well-defined
   service interfaces, not by reaching into each other's internals or tables.
4. **Dependency direction flows inward.** Shared/common and domain-core modules do
   not depend on feature modules.
5. **Financial and inventory integrity.** Multi-record money/stock operations run in
   database transactions; money uses decimal-safe types; posted records are immutable
   (corrected via reversal/adjustment, never edited in place).
6. **Contracts over coupling.** Cross-repository communication uses versioned REST
   APIs described by OpenAPI. Integrations depend on stable domain contracts.

## 3. Technology baseline

| Concern | Choice |
|---|---|
| Backend | NestJS + TypeScript |
| Web apps | Next.js + TypeScript |
| Database | PostgreSQL 16 |
| ORM | Prisma |
| Cache / queues | Redis 7 |
| API | REST + OpenAPI 3 |
| UI | Tailwind CSS + shared design tokens |
| Local dev | Docker Compose |
| CI/CD | GitHub Actions |
| Object storage | S3-compatible (introduced when a feature requires it) |

See [ARCHITECTURE_DECISION_RECORDS.md](./ARCHITECTURE_DECISION_RECORDS.md) for the
rationale behind these choices.

## 4. Runtime topology

- **Local development:** apps run on the host (or in containers); PostgreSQL and
  Redis run via `restopos-erp-infrastructure/docker-compose.yml`.
- **Production (future phases):** containerized backend + web apps behind a reverse
  proxy/load balancer; managed PostgreSQL and Redis; object storage for files.
  Production topology is finalized in Phase 09.

## 5. Multi-tenancy model

Tenancy is a **shared-database, shared-schema** model with a mandatory `tenantId`
(and organization/branch scoping) on tenant-owned tables, enforced by a server-side
scoping layer. The detailed data-isolation design is delivered in **Phase 02** and is
out of scope for Phase 01. This document records only that:

- Every tenant-owned row carries tenant/organization scope columns.
- A single request is always resolved to exactly one tenant context server-side.
- No cross-tenant read or write is possible through the documented APIs.

## 6. What Phase 01 establishes vs. defers

**Established now:** architecture, repository boundaries, module dependency rules,
technology baseline, API/coding standards, local dev stack, CI foundation, runnable
scaffolds with health endpoints.

**Deferred:** authentication, tenant management, HR/payroll/finance/ERP features,
reporting, production deployment topology. Each is owned by a later phase.
