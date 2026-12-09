# restopos-erp-infrastructure

Docker, CI/CD, infrastructure, deployment, monitoring and backup configuration for the
Restopos ERP + HRMS platform.

This repository is the **operational and architectural home** of the platform:

- Local development stack (`docker-compose.yml`) — PostgreSQL + Redis.
- Single-host production baseline (`docker-compose.production.yml`) — Caddy TLS ingress, isolated app/data networks, health checks, S3-only production storage, and a dedicated one-off Prisma migration image.
- GHCR image publishing workflows in each application repository, with SBOM and provenance attestations.
- Encrypted PostgreSQL backup, verification, and restore scripts using age.
- Cross-repository **architecture documentation** (`docs/architecture/`).
- Shared **engineering standards** (`docs/standards/`).
- Reusable **CI templates** (`.github/workflows/`, `ci-templates/`).

> It does **not** contain application business logic. The backend
> (`restopos-erp-core`) is the source of truth for business rules.

## Repository map

| Repository | Responsibility |
|---|---|
| `restopos-erp-core` | NestJS backend: domain modules, APIs, business rules, DB access |
| `restopos-erp-web` | Main ERP web application (Next.js) |
| `restopos-hr-web` | HR management + responsive employee self-service portal (Next.js) |
| `restopos-erp-integrations` | Adapters/connectors for external systems (NestJS) |
| `restopos-erp-infrastructure` | **This repo** — infra, CI/CD, docs |

## Quick start (local dev)

Prerequisites: Docker + Docker Compose v2.

```bash
cp .env.example .env            # placeholders only — edit locally, never commit .env
docker compose up -d            # starts postgres + redis with health checks
docker compose ps               # verify both are "healthy"
```

PostgreSQL is then available on `localhost:5432` and Redis on `localhost:6379`
using the credentials in your local `.env`.

Each application repository connects to this stack via its own `.env` (see each
repo's `.env.example`). Run the apps from their own repositories.

To stop and remove the stack (data volumes persist):

```bash
docker compose down
```

To also remove development data volumes:

```bash
docker compose down -v
```

## Production baseline

See [Production operations](docs/PRODUCTION_OPERATIONS.md) before using the production Compose stack. It is a single-host deployment baseline, not a high-availability or cloud-provider-specific architecture. Replace every placeholder in `.env.production.example`, pin all images to one tested release tag, rehearse migrations and restores in staging, and configure external alerting before production traffic.

The application repositories publish images to GHCR on pushes to `main` and version tags. The core repository publishes a separate migration image; run it explicitly before starting a new application release.

## Documentation

- [System architecture](docs/architecture/SYSTEM_ARCHITECTURE.md)
- [Repository boundaries](docs/architecture/REPOSITORY_BOUNDARIES.md)
- [Module dependencies](docs/architecture/MODULE_DEPENDENCIES.md)
- [Architecture decision records](docs/architecture/ARCHITECTURE_DECISION_RECORDS.md)
- [Environments](docs/architecture/ENVIRONMENTS.md)
- [API standards](docs/standards/API_STANDARDS.md)
- [Coding standards](docs/standards/CODING_STANDARDS.md)
- [Phase 01 audit report](docs/PHASE_01_AUDIT_REPORT.md)

## Security

Never commit real secrets. Only `.env.example` files with placeholders belong in
source control. Production migrations are never deployed destructively or automatically.

Optional private Prometheus/Grafana metrics and dashboard setup: see [Observability](docs/OBSERVABILITY.md). It is an opt-in monitoring profile and is not exposed through Caddy.

