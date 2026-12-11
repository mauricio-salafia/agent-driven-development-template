---
name: resilience
title: Resilience
area: practices
version: 1.0.0
target: skill
description: "Timeouts, retries, circuit breakers and rate limits for outbound calls with Microsoft.Extensions.Http.Resilience and Polly v8. Use when adding or reviewing HttpClient registrations or any call to another service, database or broker."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Microsoft.Extensions.Http.Resilience", "Polly", "Polly.Core", "Polly.Extensions", "AddStandardResilienceHandler", "AddResilienceHandler"]
---

# Resilience

How outbound calls survive slow or failing dependencies without making the failure worse.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `defaults` | Which HTTP pipeline? | standard / custom | standard (tested defaults, one line) |
| `scope` | Where is the HTTP pipeline registered? | per-client / all-clients | per-client (explicit, easy to tune per dependency) |

## Rules

- Give every outbound call a timeout: a total timeout and a per-attempt timeout for HTTP, a command timeout for databases, a timeout for broker operations. Never rely on `HttpClient.Timeout` (100 s default) alone.
- (defaults=standard) Add `AddStandardResilienceHandler()` (package `Microsoft.Extensions.Http.Resilience`) and tune it through `HttpStandardResilienceOptions` (`TotalRequestTimeout`, `Retry`, `CircuitBreaker`, `AttemptTimeout`).
- (defaults=custom) Build the pipeline with `AddResilienceHandler(name, builder => ...)` in this order: total timeout, retry, circuit breaker, attempt timeout.
- (scope=per-client) Add the handler on each `AddHttpClient` registration.
- (scope=all-clients) Add the handler once in `ConfigureHttpClientDefaults`; a client that needs other settings calls `RemoveAllResilienceHandlers()` before adding its own.
- Never stack two resilience handlers on one client, and never retry in more than one layer: no retry loops in services around a client that already retries.
- Retry only transient failures: 5xx, 408, 429, `HttpRequestException` and timeouts. Never retry other 4xx responses.
- Retry only idempotent operations. Call `options.Retry.DisableForUnsafeHttpMethods()` unless the API accepts an idempotency key (see `idempotency`).
- Use exponential backoff with jitter and at most 3 to 5 attempts; keep `ShouldRetryAfterHeader` on so `Retry-After` is honoured.
- Use a circuit breaker per downstream dependency. While it is open, fail fast and return a fallback or 503 with `Retry-After`; never wait on an open circuit.
- Pass the caller's `CancellationToken` into every call so that timeouts and aborts stop the work (see `async`).
- For non-HTTP calls use the client's built-in retry (for example EF Core `EnableRetryOnFailure`) or a named pipeline from `AddResiliencePipeline` (package `Polly.Extensions`); never write hand-made retry loops.
- Do not log each retry yourself; Polly emits logs and the metrics `resilience.polly.strategy.events` and `resilience.polly.pipeline.duration` (see `observability`).

## Spec inputs

- Per dependency: timeout, retry policy, idempotency of each operation and the fallback when it is unavailable.

## Review checklist

- [ ] Every new outbound call has a timeout and receives the `CancellationToken`.
- [ ] Non-idempotent calls are not retried, or use an idempotency key.
- [ ] No 4xx other than 408 and 429 is retried.
- [ ] No second resilience handler or hand-made retry loop around an existing one.
- [ ] The fallback for an open circuit is defined.

## Verification

- Tests with a stub `HttpMessageHandler` (or WireMock.Net, optional): 503 then 200 is retried; 400 is not retried; POST is not retried; a slow response hits the timeout.
- Chaos tests with Polly `AddChaosFault`, `AddChaosLatency` and `AddChaosOutcome` (optional).
- Dashboards on the Polly metrics show retries and circuit state per dependency.
