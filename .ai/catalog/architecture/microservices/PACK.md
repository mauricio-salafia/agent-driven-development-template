---
name: microservices
title: Microservices
area: architecture
version: 1.0.0
target: skill
description: "Independently deployable services that own their data and talk through versioned APIs and events. Use when adding or changing a service, a call or contract between services, data ownership, or a workflow that spans services."
requires: [resilience, traceability]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["docker-compose.yml", "compose.yaml", "Yarp.ReverseProxy", "Aspire.Hosting.AppHost", "k8s", "charts"]
---

# Microservices

How services own data, communicate, fail and deploy independently of each other.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `gateway` | How do external clients reach the services? | none / api-gateway / bff | api-gateway (one place for edge concerns) |
| `state_change` | How does a service change another service's state? | events / sync-api | events (no temporal coupling) |

## Rules

- Give each service its own database or schema and credentials; no other service reads or writes it, not even read-only.
- Share data only through the owner's API or events, and code only as versioned contract packages (DTOs, event schemas, clients); never share tables, views or domain libraries.
- Version every public API (see `api-versioning`) and event (see `event-driven`); keep changes backward compatible, or publish a new version and keep the old one until its consumers have moved.
- Build, version and deploy each service on its own; a release never requires deploying another service at the same time.
- Never span a transaction across services (no two-phase commit, no `TransactionScope` over several services' resources); run multi-service workflows as sagas with compensating actions (see `event-driven`, `outbox`).
- (state_change=events) Change another service's state only by publishing an event or sending a command message; use synchronous calls for reads only.
- (state_change=sync-api) Make every state-changing call to another service idempotent so it can be retried (see `idempotency`).
- Give every call to another service a timeout and a resilience policy (see `resilience`), and define what happens when it is down.
- Propagate trace context on every call and message (see `traceability`); export traces, metrics and logs (see `observability`).
- Expose a liveness endpoint that checks only the process and a readiness endpoint that checks the dependencies needed to serve traffic; return no internal details.
- Read service addresses, connection strings and settings from per-environment configuration (environment variables, `appsettings.{Environment}.json`, a secret store); build one artefact for every environment.
- (gateway=api-gateway) External clients call only the gateway; it does routing, TLS, authentication and rate limiting, and holds no business logic.
- (gateway=bff) Give each frontend its own backend-for-frontend that aggregates calls for that UI and keeps tokens server-side; it holds no business logic.
- (gateway=none) Each public service does its own authentication and rate limiting; internal services are not publicly reachable.

## Spec inputs

- Services touched and, for each, the contracts changed (endpoints or events, with versions) and their consumers.
- Data ownership: the service that owns each new or moved piece of data.
- Behaviour when each called service is slow or down.

## Review checklist

- [ ] No code or configuration reaches another service's database, schema or tables.
- [ ] Contract changes are backward compatible or ship as a new version.
- [ ] Every new call to another service has a timeout and a resilience policy.
- [ ] No transaction spans services; cross-service workflows use a saga with compensation.
- [ ] New addresses and settings come from configuration.
- [ ] New dependencies are covered by the readiness check.

## Verification

- Contract tests between consumer and provider (optional: PactNet), or a breaking-change check of OpenAPI documents in CI (optional: `oasdiff breaking <base> <revision>`).
- Architecture tests (see `architecture-tests`): a service references another service only through its contract package.
- Integration test with each dependency stubbed (optional: WireMock.Net) to fail or delay: the service applies its fallback within its timeout.
- Health test: readiness returns `200` when healthy and `503` when a required dependency is down (ASP.NET Core defaults).
