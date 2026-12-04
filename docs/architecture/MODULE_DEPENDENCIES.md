# Module Dependencies (within `restopos-erp-core`)

**Status:** Phase 01 baseline. **Last updated:** 2026-12-04

The backend is a modular monolith. This document defines the module layers and the
**allowed direction of dependencies**. Dependencies always flow from feature modules
inward toward shared foundations — never the reverse.

## 1. Layers

```
  ┌─────────────────────────────────────────────────────────────┐
  │ Feature / domain modules (added in later phases)              │
  │   identity · organization · hr · payroll · finance ·          │
  │   erp-operations · reporting                                   │
  └───────────────────────────┬─────────────────────────────────┘
                              depends on ▼  (never upward)
  ┌─────────────────────────────────────────────────────────────┐
  │ Platform modules                                              │
  │   tenant-context · auth-guards · audit · events               │
  └───────────────────────────┬─────────────────────────────────┘
                              depends on ▼
  ┌─────────────────────────────────────────────────────────────┐
  │ Common / foundation                                           │
  │   config · logging · correlation-id · error envelope ·        │
  │   pagination · prisma (DB access) · redis                     │
  └─────────────────────────────────────────────────────────────┘
```

## 2. Rules

1. **Common/foundation** depends on nothing internal. It is imported everywhere.
2. **Platform modules** may depend on common/foundation only.
3. **Feature modules** may depend on platform + common, and on each other **only
   through published service interfaces**, never by importing another feature's
   internal repositories/entities.
4. **No cycles.** If two feature modules need to share logic, that logic moves down
   into a platform module or a shared service with an explicit interface.
5. A feature module owns its own database tables. Cross-module data access happens
   through the owning module's service, not by querying another module's tables.

## 3. Phase 01 reality

Only the **common/foundation** layer and a minimal **health** module are scaffolded in
Phase 01:

- `common` — config, logging, correlation-id middleware, global error-envelope filter,
  pagination DTOs.
- `health` — liveness/readiness endpoints (`GET /api/v1/health`).

Feature modules are introduced by their owning phases:

| Module | Introduced in |
|---|---|
| identity / tenancy / access | Phase 02 |
| organization / employee | Phase 03 |
| hr operations | Phase 04 |
| payroll / finance / accounting | Phase 05 |
| erp operations | Phase 06 |
| reporting / analytics | Phase 08 |

## 4. Enforcement

- Module boundaries are enforced by code review and by directory structure
  (`src/modules/<module>` with an `index.ts`/module file as the only public surface).
- A dependency-boundary lint rule (e.g. an import-restriction ESLint config) is added
  as feature modules appear, so illegal imports fail CI rather than review.
