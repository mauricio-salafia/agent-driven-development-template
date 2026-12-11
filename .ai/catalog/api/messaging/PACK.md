---
name: messaging
title: Asynchronous messaging
area: api
version: 1.0.0
target: skill
description: "Message-based integration through a broker: contracts, naming, metadata, idempotent consumers, retries and dead-lettering, ordering, schema evolution and limits. Use when adding or changing message contracts, publishers, consumers or broker configuration."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests, docs]
detect: ["MassTransit", "NServiceBus", "WolverineFx", "RabbitMQ.Client", "Azure.Messaging.ServiceBus", "Confluent.Kafka", "AWSSDK.SQS"]
---

# Asynchronous messaging

How services exchange events and commands through a message broker.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `broker` | Which message broker? | rabbitmq / azure-service-bus / kafka / amazon-sqs-sns / other | rabbitmq (open source, runs anywhere) |
| `library` | Which library? Licences: MassTransit v9+ commercial (v8 Apache-2.0), NServiceBus RPL 1.5 or commercial, Wolverine MIT | masstransit / nservicebus / wolverine / native-sdk | wolverine (MIT; outbox, retries and dead-lettering built in) |
| `delivery` | Which delivery guarantee do consumers assume? | at-least-once / at-most-once | at-least-once (nothing lost; consumers deduplicate) |

## Rules

- Define contracts as immutable records in a versioned contracts namespace (`Company.Purchasing.Contracts.V1`); never send domain entities.
- Name events in the past tense (`PurchaseOrderPlaced`) and commands in the imperative (`PlacePurchaseOrder`). Publish events to any subscriber; send a command to the one queue that owns it.
- Give every message a unique message ID, a correlation ID, a causation ID (the ID of the message or request that caused it) and a UTC timestamp (see `traceability`).
- Evolve contracts additively: add optional fields only; never remove, rename or retype a field or change its meaning. Publish a breaking change as a new contract version side by side until consumers have moved.
- Never deserialize types named in the payload (`TypeNameHandling` other than `None`, `BinaryFormatter`).
- Publish through the transactional outbox together with the state change; never write to the database and the broker separately or use distributed transactions (see `outbox`).
- (delivery=at-least-once) Make every consumer idempotent: record the message ID in an inbox in the same transaction as the side effect (see `idempotency`). Acknowledge only after the commit.
- (delivery=at-most-once) Use it only for messages whose loss is acceptable (cache invalidation, telemetry) and say so in the contract.
- Retry transient failures a few times with backoff, then dead-letter. Dead-letter poison and invalid messages at once, without retries.
- Alert on dead-letter queue depth and document how to inspect and replay messages (see `monitoring-alerting`).
- Assume no ordering unless the contract states it; then use a version number the consumer checks or the broker's mechanism below.
- (broker=rabbitmq) Order with a single active consumer (`x-single-active-consumer`) that handles one message at a time.
- (broker=azure-service-bus) Order with sessions (`SessionId` per entity).
- (broker=kafka) Order by partition key per entity; commit offsets only after processing; dead-letter to a separate topic.
- (broker=amazon-sqs-sns) Order with FIFO queues and topics (`MessageGroupId` per entity).
- Keep messages small: put large payloads in storage and send a reference (claim check). Send only the personal data consumers need.
- Set consumer concurrency and prefetch explicitly, sized to downstream capacity.
- Finish or abandon a handler within the broker's lock or visibility timeout and pass the cancellation token to every call.
- (library=native-sdk) Wrap the SDK behind one publisher and consumer abstraction that adds metadata, retries and dead-lettering.

## Spec inputs

- Message contracts: name, kind (event or command), version, fields, producer, consumers, ordering key, idempotency key and expected volume.

## Review checklist

- [ ] New contracts are versioned records, named by kind, with all metadata.
- [ ] Contract changes are additive or ship as a new version.
- [ ] Publishing goes through the outbox; consumers are idempotent.
- [ ] Retry limits, dead-lettering and ordering assumptions are explicit.
- [ ] Consumer concurrency is bounded; messages carry no unneeded personal data.

## Verification

- Contract tests deserialize stored sample messages of every published version.
- Consumer tests deliver the same message twice (one side effect) and a poison message (dead-lettered without retries).
- Integration tests against the real broker in a container (Testcontainers) (optional).
