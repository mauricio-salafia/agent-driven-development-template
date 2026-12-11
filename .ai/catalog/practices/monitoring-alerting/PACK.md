---
name: monitoring-alerting
title: Monitoring and alerting
area: practices
version: 1.0.0
target: skill
description: "Operational monitoring: SLOs, symptom-based and burn-rate alerts, alert metadata, health check endpoints, dashboards and alert rule tests. Use when a feature adds or changes SLIs, alerts, dashboards or health checks, or when reviewing alert quality."
requires: [observability]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests, docs]
detect: ["prometheus.yml", "alertmanager.yml", "*.rules.yml", "AddHealthChecks(", "MapHealthChecks("]
---

# Monitoring and alerting

What is watched in production, when a human is paged, and how alerts stay useful. Emitting metrics is in `observability`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `platform` | Where are alert rules defined? | prometheus / grafana / azure-monitor / datadog / other | prometheus (rules as code, unit-testable with promtool) |
| `availability_slo` | Availability target of user-facing services, over 30 days | 99.9 / 99.5 / 99.95 / other | 99.9 (about 43 minutes of errors a month) |
| `latency_slo` | Latency target over 30 days | 99% under 500 ms / 95% under 300 ms / other | 99% under 500 ms |

## Rules

- Define SLIs and SLOs for every user-facing service: availability {{availability_slo}}% (share of requests without a `5xx`) and latency {{latency_slo}}.
- Page on symptoms users feel (errors, latency, SLO burn), not on causes such as CPU, memory or a restarted instance; causes go to dashboards or tickets.
- Alert on error-budget burn with multiwindow, multi-burn-rate rules: page at 14.4× over 1 h and 5 m, page at 6× over 6 h and 30 m, ticket at 1× over 3 d and 6 h.
- Give every alert a severity (`page` or `ticket`), an owning team, a summary and a runbook link.
- Make every alert actionable; turn "wait and see" alerts into tickets or delete them.
- Set a pending duration (`for`, or the pending period in Grafana) so short spikes do not page, and a keep-firing duration against flapping.
- Alert when a critical signal stops reporting (`absent()` or no-data handling); missing data is not healthy.
- Route and group alerts by service and team, and inhibit lower-severity alerts while a higher one fires for the same service.
- Link every alert to a dashboard showing its signal, the threshold and recent deployments.
- Expose `/health/live` with no dependency checks (a failing dependency must not restart the process) and `/health/ready` with the dependencies needed to serve traffic, using ASP.NET Core health checks with tags. Return no details on public endpoints.
- Keep alert rules, routes and dashboards as code, reviewed like code.
- (platform=prometheus) Keep rule files next to the service and route through Alertmanager.
- (platform=grafana) Provision Grafana-managed alert rules and contact points from files or Terraform.
- (platform=azure-monitor) Define alert rules and action groups per severity in Bicep or Terraform.
- (platform=datadog) Manage monitors and SLOs as code with the Datadog Terraform provider.
- Run an always-firing heartbeat alert into an external dead man's switch, so a broken alerting pipeline is noticed.

## Spec inputs

- New SLIs (query), SLO targets, alerts (condition, severity, owner, runbook) and dashboards for the feature.

## Review checklist

- [ ] New alerts page on symptoms or burn rate, not causes.
- [ ] Every alert has severity, owner, summary, runbook and dashboard links.
- [ ] Pending durations and no-data handling are set.
- [ ] Liveness checks no dependencies; readiness covers the required ones.
- [ ] Rules and dashboards are code and the rules have tests.

## Verification

- `promtool check rules` and `promtool test rules` in CI for Prometheus rules (optional for other platforms).
- An integration test shows `/health/live` returns `200` and `/health/ready` returns `503` while a required dependency is down.
- Trigger a test alert outside production and confirm it reaches the on-call route (optional).
