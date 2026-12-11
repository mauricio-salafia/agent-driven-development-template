---
name: event-driven
title: Event-driven architecture
area: architecture
version: 1.0.0
target: skill
description: "Events as versioned, immutable facts, and how they are published, consumed, ordered and coordinated. Use when producing or consuming an event, changing an event schema, or designing a workflow that relies on eventual consistency."
requires: [idempotency, outbox]
conflicts: []
stages: [story, tech-spec, plan, implement, code-review, tests]
detect: ["IntegrationEvent", "IDomainEvent", "asyncapi.yaml", "asyncapi.json", "CloudNative.CloudEvents", "Outbox"]
---

# Event-driven architecture

How components and services communicate through events, and how the resulting eventual consistency is made explicit.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `event_style` | What does an event carry? | notification / state-transfer | state-transfer (consumers need no call back) |
| `coordination` | How are multi-step workflows coordinated? | choreography / orchestration | choreography (no central coordinator for short flows) |
| `envelope` | Which event envelope? | cloudevents / custom | cloudevents (standard attributes, SDKs in many languages) |

## Rules

- Name events as past-tense facts in the ubiquitous language (`OrderPlaced`, `PaymentRefunded`), never as commands (`PlaceOrder`).
- Make event types immutable (`sealed record`); never change the meaning of a published event type.
- Give every event a unique ID, type, schema version, UTC occurrence time, source and the key of its entity; carry the trace identifiers (see `traceability`).
- (envelope=cloudevents) Use CloudEvents 1.0: set `id`, `source`, `type`, `time` and `subject`; carry the schema version in `type` or `dataschema`.
- (envelope=custom) Wrap every event in one envelope type with `eventId`, `eventType`, `version`, `occurredAt`, `source` and `subject`.
- Within a version, only add optional fields. Removing, renaming or retyping a field creates a new version, published alongside the old one until every consumer has moved.
- Consumers ignore unknown fields and accept missing optional ones.
- (event_style=notification) Carry IDs and only the data needed to decide relevance; consumers read current state from the owner.
- (event_style=state-transfer) Carry the state consumers need, so they never call the producer while handling the event; include nothing they do not need.
- (coordination=choreography) Each component reacts to events and publishes its own; document each flow end to end in the event catalogue.
- (coordination=orchestration) Give each long-running process one saga that persists its state, sends commands, handles replies and timeouts, and triggers compensating actions.
- Write the eventual consistency into the story's acceptance criteria: which data lags, the maximum delay and what the user sees meanwhile.
- Make every consumer idempotent, deduplicating by event ID (see `idempotency`).
- Keep order per key: publish with the entity ID as partition, session or message-group key; never rely on order across keys; when events carry the entity version, ignore any older than the stored one.
- Publish through the outbox in the same transaction as the state change (see `outbox`); never publish directly after the commit.
- Document every event in the event catalogue: name, version, schema, key, producer and consumers (optional: an AsyncAPI 3.x document).

## Spec inputs

- Events produced and consumed: name, version, schema (fields, types, required), key, producer and consumers.
- The consistency window to state in the acceptance criteria.
- (coordination=orchestration) Saga steps, timeouts and compensating actions.

## Review checklist

- [ ] New events are past-tense, immutable, and carry ID, type, version, time and key.
- [ ] Schema changes are additive, or a new version is published alongside the old one.
- [ ] Events are published through the outbox.
- [ ] New consumers are idempotent and tolerate unknown fields.
- [ ] The event catalogue is updated.
- [ ] Acceptance criteria state the consistency window.

## Verification

- Architecture tests (see `architecture-tests`): event types are sealed, immutable and in the contracts namespace.
- Schema test: serialised events match the stored schema or snapshot; stored samples of every supported older version still deserialise.
- Consumer test: the same event delivered twice has one effect; an older entity version after a newer one changes nothing.
- (optional) `asyncapi validate asyncapi.yaml` in CI (AsyncAPI CLI).
