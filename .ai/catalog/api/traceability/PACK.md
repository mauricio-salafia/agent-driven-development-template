---
name: traceability
title: Request traceability
area: api
version: 1.0.0
target: skill
description: Correlation and trace context for HTTP APIs, outgoing calls and messages (X-Correlation-ID, W3C Trace Context). Use when adding or changing an endpoint, an outgoing HTTP call, a message producer or consumer, or logging around them.
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["X-Correlation-ID", "traceparent", "CorrelationId", "OpenTelemetry", "ActivitySource"]
---

# Request traceability

How a request is identified from the first inbound call through every log line, outgoing call and message it causes.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `id_scheme` | Which identifiers do you propagate? | correlation-header / trace-context / both | both (business ID for support, trace context for tooling) |
| `header_name` | Name of the correlation header | X-Correlation-ID / X-Request-ID / other | X-Correlation-ID (most common) |
| `max_length` | Longest accepted inbound correlation ID | 64 / 128 | 128 |
| `inbound_trace` | Trust an inbound `traceparent`? | accept / restart-at-edge | accept (restart-at-edge for public endpoints) |

## Rules

- (id_scheme!=trace-context) Read `{{header_name}}` from every inbound request. Accept it only when it is at most {{max_length}} characters of `A-Z a-z 0-9 - _ . :`; otherwise ignore it and generate a new one. Never reject the request because of it.
- (id_scheme!=trace-context) When the header is missing or rejected, generate a new ID (GUID or ULID) once, at the first entry point, and reuse it for the whole request.
- (id_scheme!=trace-context) Return `{{header_name}}` on every response, including error responses.
- (id_scheme!=trace-context) Put the ID in the logging scope for the whole request (`CorrelationId`), not in individual messages.
- (id_scheme!=trace-context) Send `{{header_name}}` on every outgoing HTTP call through one shared handler (a `DelegatingHandler` registered on the `HttpClient`), never per call site.
- (id_scheme!=correlation-header) Use W3C Trace Context (`traceparent`, `tracestate`). In .NET, use `Activity` and `ActivitySource` with the default W3C ID format; do not invent another trace header.
- (id_scheme!=correlation-header) Let the platform propagate `traceparent` on outgoing HTTP calls (`HttpClient` does it when an `Activity` is current); do not copy it by hand.
- (id_scheme=both) Also record the correlation ID as the `correlation.id` tag on the current `Activity`.
- (inbound_trace=restart-at-edge) At public entry points, start a new trace and keep the caller's trace only as a link; do not continue an external trace.
- Copy the identifiers into the headers of every message you publish, and restore them in the consumer before it logs anything.
- Include the identifier in error responses: keep the `traceId` member that ASP.NET Core's ProblemDetails adds and do not remove it; add `correlationId` when a correlation header is used.
- Never use a correlation or trace ID for authentication, authorization, idempotency or as a database key.
- Never put personal data or secrets in a correlation ID, a trace tag or baggage.

## Spec inputs

- For each new entry point (endpoint, consumer, scheduled job): where the identifiers come from and where they go (HTTP calls, messages, logs).

## Review checklist

- [ ] New entry points read, validate or generate the identifiers as configured.
- [ ] New `HttpClient` registrations use the shared propagation handler.
- [ ] New message producers set the identifier headers; new consumers restore them before logging.
- [ ] Responses, including errors, return the correlation header and keep `traceId`.
- [ ] No identifier is used for security or as a key, and none carries personal data.

## Verification

- Integration test: a request with a valid correlation header gets the same value back; one with an invalid or missing header gets a newly generated one.
- Integration test: an outgoing call made while handling a request carries the identifiers (assert on a fake handler or a test server).
- Messaging test (when messaging is active): a consumed message logs with the producer's identifiers.
