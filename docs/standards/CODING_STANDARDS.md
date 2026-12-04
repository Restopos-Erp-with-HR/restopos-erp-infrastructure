# Coding & Contribution Standards

**Status:** Phase 01 baseline. **Last updated:** 2026-12-04

## 1. Languages & runtimes

- **Language:** TypeScript everywhere. `strict` mode on; no implicit `any`.
- **Node.js:** v20 LTS (pinned in each repo via `.nvmrc` / `engines`).
- **Package manager:** npm (lockfile committed; `npm ci` in CI).

## 2. Formatting & linting

- **Prettier** for formatting (config shared in spirit across repos).
- **ESLint** with `@typescript-eslint` for linting.
- CI fails on lint errors and on formatting drift (`prettier --check`).

## 3. Naming conventions

| Thing | Convention | Example |
|---|---|---|
| Files | kebab-case | `tenant-context.service.ts` |
| Classes / types | PascalCase | `TenantContextService` |
| Variables / functions | camelCase | `resolveTenant()` |
| Constants | SCREAMING_SNAKE_CASE | `MAX_PAGE_SIZE` |
| DB tables/columns | snake_case (via Prisma mapping) | `created_at` |
| REST paths | kebab-case, plural nouns | `/api/v1/employee-documents` |

## 4. Backend module structure (`restopos-erp-core`)

```
src/
  common/            # foundation: config, logging, errors, pagination
  modules/
    <module>/
      <module>.module.ts     # the only public surface
      <module>.controller.ts
      <module>.service.ts
      dto/
      ...
  main.ts
prisma/
  schema.prisma
test/
```

- A module's public surface is its `*.module.ts` + exported services. Do not import
  another module's internal files directly.

## 5. Frontend structure (Next.js apps)

- App Router (`app/`), TypeScript, Tailwind.
- API access goes through a single typed API client layer; components never call `fetch`
  to the backend ad hoc.
- No business rules in the frontend — validation beyond basic UX is the backend's job.

## 6. Testing

- **Unit tests** for services/business logic.
- **Integration tests** for controllers/DB where applicable.
- **E2E tests** for critical flows (grown per phase).
- A feature is **not done** if it is mocked, hard-coded, partially wired, or untested.
- CI runs the available test suite on every PR.

## 7. Git & review

- Never commit directly to `main`. Use feature branches + pull requests.
- Branch naming: `feature/<short-desc>`, `fix/<short-desc>`, or the assigned
  `claude/<session>` branch for agent work.
- PRs require review and must pass required CI checks before merge.
- Commits are small and reviewable; messages explain *why*, not just *what*.

## 8. Dependencies

- Add dependencies deliberately; prefer the platform baseline.
- Security/outdated scanning runs in CI where practical (e.g. `npm audit`).
- Major version bumps of core frameworks require an ADR.

## 9. Secrets & safety

- No secrets in code or history. Only `.env.example` with placeholders.
- Multi-record money/inventory operations use DB transactions.
- Money uses decimal-safe types; never floating point.
- Posted financial records are immutable; correct via reversal/adjustment entries.
- Never auto-deploy destructive DB migrations to production.
