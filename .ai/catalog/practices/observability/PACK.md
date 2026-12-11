---
name: observability
title: Observability
area: practices
version: 1.0.0
target: skill
description: "Logs, traces and metrics with OpenTelemetry and structured logging, including names, log levels and data that must never reach telemetry. Use when adding or changing log calls, an ActivitySource or Meter, OpenTelemetry setup, or logging on a hot path."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["OpenTelemetry.Extensions.Hosting", "OpenTelemetry.Exporter.OpenTelemetryProtocol", "ActivitySource", "IMeterFactory", "LoggerMessage", "Serilog"]
---

# Observability

How code emits logs, traces and metrics. Correlation IDs are in `traceability`; alerts and dashboards are in `monitoring-alerting`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `logging_library` | Which logging library? | microsoft-extensions-logging / serilog | microsoft-extensions-logging (built in, exports to OpenTelemetry directly) |
| `exporter` | How is telemetry exported? | otlp / other | otlp (vendor neutral) |
| `source_generated_logs` | Where to use the `[LoggerMessage]` source generator? | hot-paths / everywhere / none | hot-paths (speed where it matters, less ceremony elsewhere) |

## Rules

- Configure OpenTelemetry once, in the host, with `OpenTelemetry.Extensions.Hosting` (`AddOpenTelemetry()`); set `service.name` with `ConfigureResource`.
- Use instrumentation packages (`OpenTelemetry.Instrumentation.AspNetCore`, `OpenTelemetry.Instrumentation.Http`) rather than hand-written spans for the same work.
- (exporter=otlp) Export all signals with `UseOtlpExporter()` (`OpenTelemetry.Exporter.OpenTelemetryProtocol`). The endpoint comes from configuration (`OTEL_EXPORTER_OTLP_ENDPOINT`), never from code.
- (exporter=other) Only the host references exporter types.
- (logging_library=microsoft-extensions-logging) Log through an injected `ILogger<T>`.
- (logging_library=serilog) Configure Serilog only in the host (`Serilog.AspNetCore`, `Serilog.Sinks.OpenTelemetry`). Code logs through `ILogger<T>`, never the static `Log` class.
- Use constant message templates with PascalCase placeholders (`"Order {OrderId} shipped", orderId`). Never interpolate or concatenate values into them.
- Levels: `Trace`/`Debug` for diagnostics (off in production), `Information` for business and lifecycle events, `Warning` for handled anomalies, `Error` for a failed operation, `Critical` when the app cannot continue. Expected outcomes (validation, not found) are never `Error`.
- Log an exception once, where it is handled, passing it as the first argument (see `error-handling`).
- Never put secrets, tokens, connection strings or personal data (names, e-mail addresses, user free text) in messages, scopes, span attributes, baggage or metric tags. Log IDs instead.
- (source_generated_logs=hot-paths) Use `[LoggerMessage]` partial methods for logs that run per request, per message or in loops.
- (source_generated_logs=everywhere) Use `[LoggerMessage]` partial methods for every log call.
- Keep one `static readonly ActivitySource` per component and create its `Meter` with `IMeterFactory` (.NET 8+). Name both after the component (`Company.Product.Component`) and register them with `AddSource` / `AddMeter`.
- Use semantic convention names when they exist (`http.request.method`, `error.type`). Custom attribute and metric names are lowercase and dot-namespaced, with snake_case words (`orders.line_count`).
- Keep span names, metric names and tag values low-cardinality: no IDs, user input or timestamps. Record durations in seconds (`s`).
- On failure, call `activity.SetStatus(ActivityStatusCode.Error)` and set `error.type`.
- Never add trace or correlation IDs to messages by hand (see `traceability`).

## Spec inputs

- New log events (level, template), spans and metrics (name, unit, tags), and the data they must not contain.

## Review checklist

- [ ] Log calls use constant templates with placeholders; levels follow the rules; each exception is logged once.
- [ ] No secrets or personal data in messages, scopes, span attributes, baggage or metric tags.
- [ ] New `ActivitySource` and `Meter` names follow the scheme and are registered.
- [ ] Attribute and metric names follow semantic conventions; tag values have bounded cardinality.
- [ ] Hot-path logs use `[LoggerMessage]` as configured.

## Verification

- Analyzers as warnings: CA2254, CA2017 and CA2023 (message templates); CA1848 (LoggerMessage delegates) when every log must be source-generated.
- Unit tests: `FakeLogger<T>` (`Microsoft.Extensions.Diagnostics.Testing`) for level, template and absence of sensitive values; `MetricCollector<T>` for new instruments; an `ActivityListener` for new spans.
- Local check with the console exporter or the Aspire dashboard (optional).
