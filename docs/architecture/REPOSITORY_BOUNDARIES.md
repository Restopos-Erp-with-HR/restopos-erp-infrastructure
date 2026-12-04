# Repository Boundaries

**Status:** Phase 01 baseline. **Last updated:** 2026-12-04

Five repositories, each with a single clear responsibility. This document defines what
each repository **owns**, what it **must not do**, and how they depend on each other.

## 1. `restopos-erp-core` (backend — source of truth)

**Owns:** domain modules, business rules, data model (Prisma schema + migrations),
REST API, OpenAPI spec, server-side tenant/org/branch scope enforcement, transactional
integrity for money and inventory.

**Must not:** contain UI; expose the database directly to clients; duplicate logic that
belongs in a frontend's presentation layer.

**Depends on:** PostgreSQL, Redis. Nothing in the other repos.

## 2. `restopos-erp-web` (main ERP UI)

**Owns:** operational ERP user interface, presentation and client-side state, calls to
documented core APIs.

**Must not:** connect to the database; re-implement backend business rules; call
integration systems directly (it goes through core).

**Depends on:** `restopos-erp-core` REST API; shared design tokens.

## 3. `restopos-hr-web` (HR + employee self-service)

**Owns:** HR administration UI and the **responsive** employee self-service portal
(there is no separate employee mobile app in the initial plan).

**Must not:** connect to the database; re-implement backend business rules.

**Depends on:** `restopos-erp-core` REST API; shared design tokens.

## 4. `restopos-erp-integrations` (external adapters)

**Owns:** adapters/connectors to external systems, webhook receivers, outbound sync
jobs, queue consumers. Translates between external formats and core's documented APIs.

**Must not:** own domain business rules; write directly to core's database. It depends on
stable core API contracts and interacts through them (or through published events).

**Depends on:** `restopos-erp-core` API contracts; Redis (queues); external systems.

## 5. `restopos-erp-infrastructure` (infra + docs)

**Owns:** local dev stack, CI/CD templates, deployment, monitoring, backup config, and
cross-repository architecture/standards documentation.

**Must not:** contain application business logic.

**Depends on:** nothing at runtime; consumed by all repos for CI/infra.

## 6. Dependency rules (hard constraints)

- Frontends depend on the backend **API only** — never the database.
- Integrations depend on backend **contracts** — never the database schema.
- The backend depends on **no other repository**.
- Business rules exist in exactly **one** place: `restopos-erp-core`.
- No repository reaches into another's internal code; integration is via published
  APIs, contracts, and (later) events.

## 7. Allowed vs. forbidden communication

| From → To | Allowed | Forbidden |
|---|---|---|
| web / hr-web → core | REST over HTTPS, OpenAPI-described | Direct DB access; private endpoints |
| integrations → core | REST + webhooks + queues | Direct DB writes |
| core → integrations | Published events / outbound webhooks (later phases) | Synchronous hard dependency on an adapter |
| any → infrastructure | Consume CI/infra templates | Put business logic here |
