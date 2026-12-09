# Phase 01 — Repository Audit Report

**Date:** 2026-12-04
**Scope:** All repositories named in the master build plan.

## 1. Method

Inspected each repository via the GitHub API and local checkouts: default branch, size,
commit history, branches, and contents.

## 2. Findings

| Repository | Exists | Commits | Contents | Default branch |
|---|---|---|---|---|
| `restopos-erp-core` *(see note)* | created in Phase 01 | 0 at audit time | empty | `main` |
| `restopos-erp-web` | yes | 0 | empty | `main` |
| `restopos-hr-web` | **created in Phase 01** | 0 | empty | `main` |
| `restopos-erp-integrations` | yes | 0 | empty | `main` |
| `restopos-erp-infrastructure` | yes | 0 | empty | `main` |

### Key observations

1. **All repositories were empty at audit time.** This is a **greenfield** build. The
   master plan's caution to "not assume an empty repository" was verified rather than
   assumed — there is no pre-existing Restopos code in these repositories to preserve.
   (Other, unrelated Restopos repositories exist in other GitHub orgs/accounts but are
   out of this plan's scope and were not modified.)

2. **`restopos-hr-web` did not exist** and was created (private) during Phase 01, because
   the plan treats it as a first-class repository that Phase 04 depends on.

3. **Core repository naming.** The core backend repository was initially created as
   `-restopos-erp-core` (leading hyphen), which breaks common CLI tooling. A rename or
   clean re-creation is required; automated rename/create was blocked by platform
   permissions, so this is a one-time manual action by a repository owner. Tracked in
   [ADR-0007](architecture/ARCHITECTURE_DECISION_RECORDS.md#adr-0007--create-a-clean-named-restopos-erp-core-repository).

## 3. Risks & open items

| Item | Severity | Status |
|---|---|---|
| Core repo leading-hyphen name | Medium | Pending owner rename/recreate (ADR-0007) |
| No pre-existing code to reuse | Low (informational) | Greenfield confirmed |
| Production topology undefined | Low | Owned by Phase 09 |

## 4. Conclusion

No existing functionality was removed or replaced (there was none). Phase 01 proceeds to
establish architecture docs, standards, local-dev stack, CI, and runnable scaffolds.


## Follow-up source audit — 2026-12-10

This follow-up supersedes the earlier connector-registry finding below where the implementation has since changed.

### Integrations

- Tap and Moyasar payment adapters are now registered with the connector registry.
- Tap hosted-charge creation and Moyasar Payment Intent creation use server-side credentials; internal routes use the shared internal service token.
- Tap HMAC-SHA256 and Moyasar shared-secret webhooks are verified before normalization.
- Verified payment events are deduplicated and written to the Redis Stream `restopos:integration:payment-events`.
- **Not complete:** there is no stream consumer that forwards events to core, creates ERP receipts, settles invoices, or reconciles refunds. No provider sandbox acceptance has been recorded.
- The encrypted email queue foundation exists, but a configured delivery provider/worker, retry/dead-letter operations and delivery monitoring remain open.
- SMS/OTP and delivery providers have not been selected; do not assume an adapter exists.

### HR / payroll

- Training courses, employee training assignments and certifications are merged in core and the HR portal; PostgreSQL/Redis e2e tests are enforced in CI.
- WPS export preparation is merged using a legacy HRSD bank-file layout with employee/bank validation and an audit record. It is **not** a certified current Mudad SIF and does not submit files to Mudad or initiate bank transfers. Bank acceptance and current-spec validation remain mandatory.
- Payslip object-storage foundation is merged; bucket policy, encryption, retention and restore/expiry acceptance remain release gates.

### Reporting and analytics

- A monthly issued-invoice revenue trend API and localized English/Arabic ERP dashboard are in review. The report groups by currency and executes within the tenant context; it must pass backend e2e and UI CI before merge.

### Release posture

The repositories now contain more than a scaffold, but the platform is not production-ready solely because code and CI are present. Live provider credentials, sandbox/bank acceptance, payment event settlement, email delivery, observability, restore drills, staging rollout and rollback rehearsal remain outstanding.

