# Environments

**Status:** Phase 01 baseline. **Last updated:** 2026-12-04

## 1. Environment tiers

| Tier | Purpose | Data | Notes |
|---|---|---|---|
| `local` | Developer machine | Disposable | Docker Compose (postgres+redis) from this repo |
| `ci` | Automated checks on PRs | Ephemeral | Spun up per job; no persistent data |
| `staging` | Pre-production verification | Synthetic/anonymized | Mirrors prod config; finalized in Phase 09 |
| `production` | Live platform | Real | Managed DB/Redis; strict change control (Phase 09) |

## 2. Configuration strategy

- All configuration comes from **environment variables**. No secrets in source control.
- Each repository ships a `.env.example` with **placeholders only**.
- Local developers copy `.env.example` → `.env` (git-ignored) and fill values.
- CI injects values via GitHub Actions secrets/variables.
- Staging/production use the secret manager chosen in Phase 09.

## 3. Standard variables

Backend (`restopos-erp-core`):

| Variable | Example (placeholder) | Purpose |
|---|---|---|
| `NODE_ENV` | `development` | Runtime mode |
| `PORT` | `3001` | HTTP port |
| `DATABASE_URL` | `postgresql://restopos:pass@localhost:5432/restopos` | Prisma connection |
| `REDIS_URL` | `redis://localhost:6379` | Cache/queues |
| `API_PREFIX` | `api/v1` | Global route prefix |
| `CORS_ORIGINS` | `http://localhost:3000,http://localhost:3002` | Allowed web origins |
| `LOG_LEVEL` | `info` | Logging verbosity |

Web apps (`restopos-erp-web`, `restopos-hr-web`):

| Variable | Example (placeholder) | Purpose |
|---|---|---|
| `NEXT_PUBLIC_API_BASE_URL` | `http://localhost:3001/api/v1` | Backend API base |
| `PORT` | `3000` / `3002` | Dev server port |

Integrations (`restopos-erp-integrations`):

| Variable | Example (placeholder) | Purpose |
|---|---|---|
| `NODE_ENV` | `development` | Runtime mode |
| `PORT` | `3003` | HTTP port |
| `CORE_API_BASE_URL` | `http://localhost:3001/api/v1` | Backend API base |
| `REDIS_URL` | `redis://localhost:6379` | Queues |

## 4. Default local ports

| Service | Port |
|---|---|
| `restopos-erp-web` | 3000 |
| `restopos-erp-core` | 3001 |
| `restopos-hr-web` | 3002 |
| `restopos-erp-integrations` | 3003 |
| PostgreSQL | 5432 |
| Redis | 6379 |

## 5. Secrets handling

- `.env` and `.env.*` are git-ignored in every repo (except `.env.example`).
- Rotate any credential that is ever committed by mistake and purge it from history.
- Production secrets never appear in CI logs, PRs, or documentation.
