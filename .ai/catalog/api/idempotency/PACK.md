---
name: idempotency
title: Idempotency
area: api
version: 1.0.0
target: skill
description: "Making retried requests and redelivered messages safe: the Idempotency-Key header for non-idempotent HTTP calls and inbox deduplication for message consumers. Use when an endpoint, job or consumer has side effects that a retry or duplicate must not repeat."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests, docs]
detect: ["Idempotency-Key", "IdempotencyKey", "InboxMessage", "ProcessedMessages"]
---

# Idempotency

How a repeated request or message produces its effect once.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `key_ttl` | How long are idempotency keys and responses kept? | 24h / 7d / other | 24h (covers client retry windows) |
| `missing_key` | What happens when a required `Idempotency-Key` is missing? | reject / process | reject (retries stay safe) |

## Rules

- Accept an `Idempotency-Key` header on each non-idempotent `POST` and `PATCH` the spec marks as retryable (IETF `draft-ietf-httpapi-idempotency-key-header`, an Internet-Draft, not an RFC). Clients send a new UUID per operation and reuse it on retries.
- (missing_key=reject) Reject a request without the key with `400` Problem Details.
- (missing_key=process) Process a request without the key normally, without deduplication.
- Scope keys per client (authenticated principal or API client) and per endpoint.
- Claim the key atomically before processing (unique constraint or insert-if-absent), storing a fingerprint of the request (hash of method, path and body).
- Store the final status, relevant headers and body with the key for {{key_ttl}}, in the same transaction as the side effect where possible. Purge expired keys with a job.
- Replay the stored response for a repeat with the same key and fingerprint; never run the operation again.
- Return `422` Problem Details when a key is reused with a different fingerprint.
- Return `409` Problem Details when a request arrives while the first one with the same key is still in progress.
- Store and replay `2xx` and `4xx` outcomes. Release the key when processing fails with a server error so a retry runs again.
- Document the header and the `409` and `422` responses in OpenAPI (see `openapi`).
- Never use a correlation or trace ID as an idempotency key (see `traceability`).
- Deduplicate message consumers by message ID in an inbox table (unique on consumer name and message ID), written in the same transaction as the side effect (see `messaging`).
- Prefer naturally idempotent operations: upserts, conditional updates (`WHERE Version = @expected`) and absolute state changes ("set status to Shipped") over increments.
- Send an idempotency key derived from the inbound key or message ID to external APIs that support one (payments, e-mail).
- Keep inbox entries longer than the broker's maximum redelivery window.

## Spec inputs

- Operations that need idempotency, the key source (client header or message ID), retention and the replay behaviour.

## Review checklist

- [ ] Retryable non-idempotent endpoints accept `Idempotency-Key`, scoped per client.
- [ ] Keys are claimed atomically; replay, `409` and `422` follow the rules.
- [ ] Idempotency records commit with the side effect.
- [ ] Consumers deduplicate by message ID in an inbox or use naturally idempotent writes.
- [ ] Outgoing calls with side effects pass an idempotency key when the API supports one.

## Verification

- Tests: the same key twice gives the same status and body with one side effect; a different body gives `422`; a concurrent duplicate gives `409`.
- A consumer test delivers the same message twice and asserts one side effect.
