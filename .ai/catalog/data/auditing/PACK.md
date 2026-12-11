---
name: auditing
title: Audit trail
area: data
version: 1.0.0
target: skill
description: "Append-only audit records of who changed what and when, with before and after values, correlation and retention. Use when adding or changing security events, writes to audited entities, or the audit storage itself."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["AuditLog", "AuditEntry", "SaveChangesInterceptor", "IsTemporal", "TemporalAsOf"]
---

# Audit trail

What is audited, what each audit record holds, and how it is stored and kept.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `audit_scope` | What is audited? | security-events / sensitive-entities / all-writes | sensitive-entities (covers compliance needs without auditing every table) |
| `audit_mechanism` | How are audit records produced? | interceptor / temporal-tables / event-log | interceptor (one place, captures actor and correlation ID) |
| `audit_retention` | How long are audit records kept? | 90 days / 1 year / 7 years | 1 year (common baseline; follow legal requirements when longer) |

## Rules

- Always audit security events: sign-in success and failure, permission and role changes, and access to audit data.
- (audit_scope=sensitive-entities) Mark audited entities explicitly (attribute or marker interface) and list them in the spec.
- (audit_scope=all-writes) Audit every insert, update and delete through the data layer.
- Each record holds: actor ID and type (user or service), action, entity type and ID, UTC timestamp (`DateTimeOffset` from `TimeProvider`), correlation ID (see `traceability`), tenant ID when multi-tenant, and before and after values of the audited fields.
- Take the actor from the authenticated principal (`sub` or `ClaimTypes.NameIdentifier`), never from the request body, headers or query.
- Write audit records in the same transaction as the change they describe.
- Keep audit records append-only: the application role may only `INSERT` and `SELECT` on audit storage; no update or delete paths in code.
- Record no secrets, tokens or passwords; mask or omit personal data that the audit purpose does not need.
- (audit_mechanism=interceptor) Implement a `SaveChangesInterceptor` that reads `ChangeTracker.Entries()` in `SavingChangesAsync` and adds audit rows from `OriginalValues` and `CurrentValues`. `ExecuteUpdate`, `ExecuteDelete` and raw SQL bypass it: audit those explicitly or do not use them on audited entities.
- (audit_mechanism=temporal-tables) Map audited entities with `ToTable(t => t.IsTemporal())` (SQL Server). Add `ModifiedBy` and `CorrelationId` columns set on every write, record deletes separately (the history row does not say who deleted), and set `HISTORY_RETENTION_PERIOD` to match {{audit_retention}}.
- (audit_mechanism=event-log) Write immutable audit events to a dedicated store; never rewrite or delete events before the retention period ends.
- Delete or archive audit records older than {{audit_retention}} with a scheduled, logged job; nothing else deletes them.
- Read audit data through a dedicated role or endpoint protected by its own authorization policy.
- Application logs are not the audit trail; do not rely on them for audit queries.

## Spec inputs

- Audited entities and fields, the actions recorded, who may read the audit trail, and the retention period.

## Review checklist

- [ ] New writes to audited entities or security events produce an audit record.
- [ ] The actor comes from the authenticated principal only.
- [ ] Records carry UTC time, correlation ID and before/after of audited fields.
- [ ] No code path updates or deletes audit records, except the retention job.
- [ ] No secrets or unnecessary personal data are recorded.
- [ ] Bulk `ExecuteUpdate`/`ExecuteDelete` or raw SQL on audited entities is audited explicitly.

## Verification

- Integration test: change an audited entity as a test user; one audit record has that user, the correlation ID and the before/after values.
- Test: a request body that claims another user ID does not change the recorded actor.
- Database test: the application role cannot `UPDATE` or `DELETE` audit rows.
