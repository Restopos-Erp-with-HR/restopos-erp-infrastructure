# API Standards

**Status:** Phase 01 baseline. **Last updated:** 2026-12-04

These conventions apply to every HTTP API in the platform (primarily
`restopos-erp-core`, and `restopos-erp-integrations` where it exposes endpoints).

## 1. Versioning

- Base path: `/api/v1`. The major version changes only on breaking changes.
- Additive, backward-compatible changes do **not** bump the version.
- Deprecations are announced in the OpenAPI spec and in release notes before removal.

## 2. OpenAPI

- The backend generates an OpenAPI 3 document from code (NestJS Swagger).
- Served at `/api/docs` (UI) and `/api/docs-json` (raw spec) in non-production.
- Consumers (web, hr-web, integrations) generate client types from the published spec;
  they do not hand-write request/response types that duplicate the contract.

## 3. Error envelope

All error responses share one shape:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Human-readable summary.",
    "details": [
      { "field": "email", "issue": "must be a valid email" }
    ],
    "correlationId": "c1a2b3d4-....",
    "timestamp": "2026-12-04T12:00:00.000Z"
  }
}
```

- `code` is a stable, machine-readable string (SCREAMING_SNAKE_CASE).
- `details` is optional and used for field-level validation errors.
- `correlationId` echoes the request's correlation id (see §6).
- HTTP status codes are used correctly (400/401/403/404/409/422/429/500…).

## 4. Success responses

- Single resource: the resource object directly, or `{ "data": { ... } }` for
  endpoints that also return metadata.
- Collections: paginated envelope (see §5).
- `201 Created` returns the created resource and a `Location` header where applicable.

## 5. Pagination, filtering, sorting

- **Pagination** (page-based default):
  - Query: `?page=1&pageSize=20` (`pageSize` max 100, default 20).
  - Response:
    ```json
    {
      "data": [ /* items */ ],
      "pagination": { "page": 1, "pageSize": 20, "total": 137, "totalPages": 7 }
    }
    ```
- **Filtering:** explicit, allow-listed query params per endpoint (e.g. `?status=active`).
  No arbitrary/unsafe query passthrough.
- **Sorting:** `?sort=field` ascending, `?sort=-field` descending. Only allow-listed
  fields are sortable.

## 6. Correlation IDs

- Every request accepts an `X-Correlation-Id` header; if absent, the server generates
  one (UUID v4).
- The id is attached to logs and returned in the `X-Correlation-Id` response header and
  in error envelopes.

## 7. Authentication & context (contract expectations)

> Full implementation is Phase 02. Phase 01 only fixes the **contract shape** so other
> repos can build against it.

- Authentication uses a bearer token (HTTP `Authorization: Bearer <token>`) and/or a
  secure, httpOnly session cookie. The exact mechanism is decided in Phase 02.
- Tenant/organization/branch context is resolved **server-side** from the authenticated
  principal — never trusted from client-supplied body fields.
- Endpoints document the scopes/permissions they require.

## 8. General rules

- Timestamps are ISO-8601 UTC.
- Money is returned as a decimal string (e.g. `"19.99"`) with an explicit currency
  field — never a float.
- Idempotency: unsafe retriable operations (e.g. certain POSTs in integrations) accept
  an `Idempotency-Key` header where relevant (detailed in Phase 07).
- Breaking changes require a new ADR and a version strategy.
