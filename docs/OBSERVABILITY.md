# Restopos observability baseline

The optional monitoring profile provides private Prometheus scraping and a provisioned
Grafana operations dashboard for the core and integrations APIs.

## What is collected

Both NestJS services expose `GET /api/v1/metrics` with:

- HTTP request counters grouped by method, route template and response status.
- Request-duration sum and count, allowing average latency calculations.
- Process uptime, resident memory and V8 heap usage.

Prometheus scrapes the core API and integrations API every 15 seconds. The supplied
rules evaluate service availability, elevated HTTP 5xx ratio and average request
latency. Grafana provisions a read-only dashboard automatically.

## Security boundaries

- Metrics endpoints are not routed publicly: the API Caddy site returns 404 for
  `/api/v1/metrics`.
- Prometheus and Grafana host ports bind to `127.0.0.1`, not all interfaces.
- Keep `GRAFANA_ADMIN_PASSWORD` in the production environment file or secret store;
  never commit a real value.
- Access the dashboard through an SSH tunnel. Do not add public DNS or Caddy routes
  for Grafana or Prometheus.

## Enable on the production host

1. Add a long random `GRAFANA_ADMIN_PASSWORD` to `.env.production`.
2. Pull the current application images and start the optional profile:

```bash
docker compose --env-file .env.production -f docker-compose.production.yml \
  --profile monitoring up -d prometheus grafana
```

3. Create an SSH tunnel from an administrator workstation:

```bash
ssh -L 3030:127.0.0.1:3030 -L 9090:127.0.0.1:9090 deploy@YOUR_SERVER
```

4. Open Grafana at `http://127.0.0.1:3030` and sign in with the configured admin
   credentials. The **Restopos Operations** dashboard and Prometheus datasource are
   provisioned automatically.
5. Check Prometheus targets at `http://127.0.0.1:9090/targets`; both `core` and
   `integrations` should be healthy.

## Current limitations and release gates

- This is a metrics baseline, not full observability. It does not yet provide distributed
  tracing, centralized log aggregation, business-event metrics, queue-depth metrics or
  database connection-pool metrics.
- Request counters are held in process memory and reset when a service restarts.
  Prometheus handles counter resets during rate calculations.
- Duration sum/count provides average latency, not p95/p99 latency histograms.
- Prometheus alert rules are evaluated, but no Alertmanager receiver or notification
  destination is configured. Alerts will appear in Prometheus but will not page an
  operator.
- Set and test alert destinations, retention, volume backups and an on-call runbook
  before treating this as production alerting.
