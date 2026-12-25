# Production deployment and operations baseline

This is a single-host Docker Compose baseline, not a claim that the platform is production-certified. It becomes deployable only after real image tags, DNS, secrets, S3 settings, and an email provider are configured and a staging rehearsal passes.

## Topology

- Caddy terminates TLS and routes the API, ERP, and HR domains.
- Core API, ERP web, HR web, and integrations run as separate containers.
- PostgreSQL and Redis are on an internal Docker network and are not published to the internet.
- Core uses private S3-compatible storage in production. The core application intentionally refuses the local filesystem storage adapter in production.
- Integrations email delivery is disabled until a provider endpoint, token, internal token, and AES-256 queue key are configured.

## First deployment

1. The application repositories publish GHCR images on merges to `main` and version tags (`v*`). Pin all image variables to the same tested version tag for a release; do not deploy `latest`.
2. Copy `.env.production.example` to `.env.production` on the host and replace every placeholder using a secret manager.
3. Create DNS A/AAAA records for all three domains pointing to the host. Open inbound TCP 80/443 and UDP 443 only.
4. Configure a private S3 bucket with default server-side encryption, versioning, a retention/lifecycle policy, and CORS limited to the ERP/HR origins for the required methods and headers.
5. The database user in `DATABASE_URL` runs both the migrations and the application, and needs the right to create roles (the bundled PostgreSQL user has it; on a managed database grant `CREATEROLE`). Migrations create `restopos_tenant`, the role that confines each client's queries to their own rows.
   Verify `DATABASE_URL` and `REDIS_URL` credentials match the PostgreSQL and Redis service credentials. Keep passwords URL-safe or percent-encode reserved characters in URLs.
6. Pull the pinned images and start only the data services:
   ```bash
   docker compose --env-file .env.production -f docker-compose.production.yml pull
   docker compose --env-file .env.production -f docker-compose.production.yml up -d postgres redis
   ```
7. Run the dedicated one-off migration image. This is an explicit release step; migrations are not run automatically on application startup:
   ```bash
   docker compose --env-file .env.production -f docker-compose.production.yml --profile migrate run --rm migrate
   ```
8. Start the application services and Caddy:
   ```bash
   docker compose --env-file .env.production -f docker-compose.production.yml config
   docker compose --env-file .env.production -f docker-compose.production.yml up -d
   docker compose --env-file .env.production -f docker-compose.production.yml ps
   ```
9. Verify API readiness, ERP login, HR login, S3 upload/download, payroll PDF retrieval, email queue delivery, and ZATCA sandbox behavior before routing users to the release.

## Onboarding a client

1. Set `PLATFORM_BOOTSTRAP_EMAIL` and `PLATFORM_BOOTSTRAP_PASSWORD` for the first start only. Sign in to the ERP with them (leave the workspace code empty), then clear the password from `.env.production`.
2. On the Platform page create the client with its owner's email. The owner receives an activation link that is valid for 7 days; the page shows whether the email was accepted and can send a new one. If it was not delivered, fix SMTP and resend: in production the link is never shown to the operator.
3. The owner signs in and follows Setup: VAT profile, branch, chart of accounts, fiscal year, team, payroll mapping. Several legal entities each have their own checklist.
4. When `ZATCA_ONBOARDING_ENABLED=true`, the client connects each legal entity from the ZATCA page with a one-time password generated in their own Fatoora portal. They never give us their Fatoora sign-in. Rehearse with `ZATCA_ENVIRONMENT=simulation` first; the environment applies to the whole deployment.

`MFA_ENC_KEY` also encrypts every client's ZATCA private key. If it is lost or changed, every client has to connect to ZATCA again and all authenticator apps have to be set up again. Back it up separately from the database.

## Backups and recovery

- Install the `age` CLI on the deployment host.
- Generate an age recipient/identity pair. Store the public recipient in `.env.production`; keep the private identity offline or in a separate secure backup location.
- Schedule `bash scripts/backup-postgres.sh` daily with the host scheduler. The script streams a PostgreSQL custom-format dump directly into age encryption; it does not write an unencrypted dump to disk. It also reports to the core service; without a report for 26 hours the operator is alerted (see OBSERVABILITY.md).
- Verify every backup with `scripts/verify-backup.sh`. It reads the whole file, so damage anywhere in it is found, and it touches no database.
- Perform a restore drill at least quarterly in an isolated environment:
  ```bash
  BACKUP_FILE=./backups/restopos-postgres-YYYYMMDDTHHMMSSZ.dump.age \
  AGE_IDENTITY=/secure/path/backup-identity.txt \
  CONFIRM_RESTORE=YES bash scripts/restore-postgres.sh
  ```
- The restore script recreates the database roles first. Do not run `pg_restore` by hand on a new server without them: the data returns but every permission is missing and clients cannot work.
- A restore is all or nothing: if the file is damaged or anything else fails, the database stays as it was. `POSTGRES_USER` must have the same name as on the server the backup came from.
- Measured on 2026-12-25 in a test container: 332,424 rows (18 MB encrypted) backed up in 1.8 s and restored into an empty server in 3.0 s; every table was compared row for row. That is the database step only, not the time to notice a failure, get a server and point DNS at it.
- A daily backup means up to 24 hours of entries can be lost. If that is too much, back up more often or use a managed PostgreSQL with point-in-time recovery.
- Define business-approved RPO/RTO targets before production. A database backup alone is not a complete disaster-recovery plan; include S3 object retention/versioning and Caddy data/config volumes.

## Security controls

- Keep `.env.production`, age identity files, S3 credentials, JWT secrets, `MFA_ENC_KEY`, SMTP credentials, and email-provider tokens out of Git and container images.
- Use separate, randomly generated secrets for access tokens, refresh tokens, TOTP encryption, internal service authentication, and queue payload encryption.
- Restrict S3 IAM credentials to the required bucket/prefix and operations. Keep the bucket private; do not enable public ACLs.
- Restrict PostgreSQL and Redis to the internal Docker network. Use unique credentials and rotate them on a documented schedule.
- Keep `ZATCA_ONBOARDING_ENABLED=false` in production until a real connection, a cleared B2B invoice and a reported B2C invoice have succeeded against ZATCA's simulation environment and ZATCA's own validator accepts our XML.
- Configure host firewall, OS security updates, Docker updates, SSH key-only access, and restricted operator accounts.
- Keep application logs free of credentials, private keys, payslip content, and email bodies.

## Health checks and release gates

- Compose health checks gate service startup and expose container readiness state.
- Before each release: run CI, deploy to staging, apply migrations using a reviewed step, run tenant-isolation and role-permission tests, verify backups, test restore, exercise Arabic RTL/English LTR, and run smoke tests.
- Roll back by pinning the previous known-good image tags and redeploying. Database rollback must be planned separately; never assume application rollback reverses a schema migration.
- Monitor container health, disk usage, PostgreSQL storage, Redis memory/queue depth, S3 errors, email dead-letter count, TLS renewal, and backup age. Add an external uptime/alerting service before production traffic.

## Known prerequisites not solved by this baseline

- Cloud host sizing, high availability, managed database/Redis, multi-zone failover, WAF, centralized logs/metrics, and automated deployment credentials require a deployment-provider decision.
- Email delivery needs a selected provider endpoint/token and a shared internal API token plus queue encryption key. Payslip-ready messages are queued when an approved payroll run is marked paid; failed queue calls are logged and do not reverse the payroll payment state.
- WPS/Mudad output in the application is a legacy HRSD bank-file draft, not a certified current Mudad SIF. Obtain the establishment bank's current input template and validate it before payroll use.
- The ZATCA integration has only been exercised against a local stand-in gateway. That is not proof of compliance.
