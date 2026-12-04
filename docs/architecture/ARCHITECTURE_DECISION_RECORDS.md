# Architecture Decision Records (ADRs)

Each ADR is immutable once accepted. To change a decision, add a new ADR that
supersedes the old one (reference it) rather than editing history.

**Format:** Context → Decision → Consequences → Status.

---

## ADR-0001 — Modular monolith, not microservices

- **Status:** Accepted (Phase 01)
- **Context:** The product must serve Restopos internally and as multi-tenant SaaS.
  The team is small and the domain is still being discovered. Microservices add
  operational and distributed-systems cost that is not yet justified.
- **Decision:** Build `restopos-erp-core` as a single deployable modular monolith with
  strict module boundaries that keep later extraction possible.
- **Consequences:** Simpler deploys, transactions, and local dev. Requires discipline
  on module boundaries (enforced by structure + lint). Extraction remains an option but
  is deferred.

## ADR-0002 — PostgreSQL + Prisma as the data layer

- **Status:** Accepted (Phase 01)
- **Context:** Need relational integrity for finance/inventory, strong transactions,
  and decimal-safe money. Team productivity matters.
- **Decision:** PostgreSQL 16 as the system of record; Prisma as ORM and migration tool.
- **Consequences:** Strong relational guarantees and typed DB access. Money uses
  `Decimal`, never floating point. Migrations are versioned; destructive migrations are
  never auto-applied to production (enforced in Phase 09 deploy process).

## ADR-0003 — Shared-database, shared-schema multi-tenancy

- **Status:** Accepted (Phase 01), detailed design in Phase 02
- **Context:** Many small tenants; per-tenant databases would be operationally heavy.
- **Decision:** One database/schema; every tenant-owned row carries tenant/org/branch
  scope columns; a server-side scoping layer enforces isolation on every query.
- **Consequences:** Efficient and simple to operate. Isolation correctness is critical
  and must be enforced centrally and tested. Alternative (DB-per-tenant) can be
  revisited for large enterprise tenants via a future ADR.

## ADR-0004 — REST + OpenAPI as the cross-repository contract

- **Status:** Accepted (Phase 01)
- **Context:** Multiple frontends and an integrations service must consume the backend
  without sharing code or the database.
- **Decision:** Versioned REST APIs (`/api/v1`) described by OpenAPI 3, generated from
  the backend and published for consumers.
- **Consequences:** Clear, language-neutral contracts. Clients generate types from the
  spec. GraphQL is not adopted in the initial plan (revisit via future ADR if needed).

## ADR-0005 — Next.js for both web applications

- **Status:** Accepted (Phase 01)
- **Context:** Two web apps (ERP + HR/ESS) need SSR-capable, responsive UIs sharing a
  design system.
- **Decision:** Next.js + TypeScript + Tailwind, consuming core APIs only.
- **Consequences:** Consistent frontend stack and shared tokens. No business logic in
  the frontend. Employee self-service is part of the responsive HR web app — no separate
  mobile app in the initial delivery.

## ADR-0006 — Redis for cache and queues

- **Status:** Accepted (Phase 01)
- **Context:** Need caching and reliable background/async processing for integrations.
- **Decision:** Redis 7 for caching and as the queue backend (e.g. BullMQ in later
  phases).
- **Consequences:** One dependency serves both needs in early phases. Queue durability
  and delivery guarantees are hardened in Phase 07.

## ADR-0007 — Create a clean-named `restopos-erp-core` repository

- **Status:** Proposed (Phase 01) — pending owner action
- **Context:** The core backend repository was initially created as `-restopos-erp-core`
  with a leading hyphen, which is parsed as an option flag by common CLI tools (`cd`,
  `cp`, Docker build contexts, CI scripts) and causes recurring breakage.
- **Decision:** Use the name `restopos-erp-core` (no leading hyphen). The initial
  empty `-restopos-erp-core` repository is to be renamed or removed by a repo owner
  (automated rename/create was blocked by platform permissions).
- **Consequences:** Avoids permanent tooling fragility. Requires a one-time manual action
  by a repository owner because the environment cannot perform repository settings writes.
