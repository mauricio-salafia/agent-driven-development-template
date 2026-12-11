---
name: outbox
title: Transactional outbox
area: data
version: 1.0.0
target: skill
description: "Reliable message publishing with a transactional outbox: messages are stored with the state change and dispatched afterwards. Use when a command or handler both changes data and publishes an event or sends a command."
requires: [messaging]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Outbox", "AddEntityFrameworkOutbox", "EnableOutbox", "UseDurableOutbox"]
---

# Transactional outbox

How state changes and the messages they cause are stored together and published reliably.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `outbox_impl` | Outbox implementation | masstransit / nservicebus / wolverine / custom | custom (no licence dependency; pick the library's outbox when `messaging` already uses that library) |
| `retention_days` | Days to keep sent messages | 7 / 30 | 7 (enough to investigate; keeps the table small) |
| `max_unsent_age` | Alert when the oldest unsent message is older than | 1 min / 5 min / 15 min | 5 min (catches a stopped dispatcher before users notice) |

## Rules

- Save the state change and its outgoing messages in the same database transaction. Never publish to the broker directly from code that also writes data.
- Give each message a unique ID when it is stored; the dispatcher sends it as the broker message ID.
- Delivery is at least once: every consumer deduplicates by message ID with an inbox (see `idempotency`).
- Store message type, schema version, payload, aggregate ID, a database-generated sequence number, `OccurredAtUtc` and the trace context (see `traceability`).
- Mark a message sent only after the broker confirms it.
- Dispatch messages of one aggregate in sequence order: run one active dispatcher, or one per partition of aggregate IDs. Promise no order across aggregates.
- (outbox_impl=custom) Keep an outbox table in the business database. A hosted dispatcher (see `background-workers`) claims batches with `FOR UPDATE SKIP LOCKED` (PostgreSQL) or `WITH (UPDLOCK, READPAST, ROWLOCK)` (SQL Server), publishes, sets `SentAtUtc`, retries with backoff and parks a message after the configured attempts.
- (outbox_impl=masstransit) Register `AddEntityFrameworkOutbox<TDbContext>(o => { o.UseSqlServer(); /* or UsePostgres() */ o.UseBusOutbox(); })`, map `AddInboxStateEntity`, `AddOutboxMessageEntity` and `AddOutboxStateEntity`, and add `UseEntityFrameworkOutbox<TDbContext>(context)` to receive endpoints. MassTransit v9 needs a commercial licence; v8 is Apache 2.0.
- (outbox_impl=nservicebus) Call `endpointConfiguration.EnableOutbox()` with persistence in the business database. Outside a message handler (HTTP endpoints), use the NServiceBus Transactional Session. NServiceBus needs a commercial licence in production.
- (outbox_impl=wolverine) Call `PersistMessagesWithSqlServer` or `PersistMessagesWithPostgresql`, `UseEntityFrameworkCoreTransactions()`, `UseDurableOutboxOnAllSendingEndpoints()`, `UseDurableInboxOnAllListeners()` and `Policies.AutoApplyTransactions()`.
- Delete sent messages older than {{retention_days}} days in a scheduled job; keep parked messages until someone handles them.
- Publish a metric for the age of the oldest unsent message and alert when it exceeds {{max_unsent_age}}; alert on any parked message (see `monitoring-alerting`).
- Put no secrets in payloads and only the personal data consumers need.

## Spec inputs

- For each message: the command that stores it, the aggregate ID that orders it, and its consumers.

## Review checklist

- [ ] Data and messages are saved in one transaction; no direct publish next to a write.
- [ ] Each message has a unique ID that reaches the broker.
- [ ] Consumers deduplicate by message ID.
- [ ] Messages of one aggregate keep their order.
- [ ] Cleanup job and oldest-unsent alert are configured.

## Verification

- Integration test against the real database and broker: when the transaction rolls back, no message is published; when it commits, exactly one message arrives (see `testcontainers`).
- Test: stop the broker, save a change, restart; the message is delivered and the oldest-unsent metric returns to zero.
- Consumer test: the same message delivered twice changes state once.
