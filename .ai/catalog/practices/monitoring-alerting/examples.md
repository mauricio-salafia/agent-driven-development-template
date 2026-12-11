# Monitoring and alerting – examples

**Do: a fast-burn SLO alert with full metadata** (Prometheus, 99.9% availability).

```yaml
groups:
  - name: purchasing-api-slo
    rules:
      - record: job:http_request_errors:ratio_rate1h
        expr: |
          sum by (job) (rate(http_server_request_duration_seconds_count{http_response_status_code=~"5.."}[1h]))
          / sum by (job) (rate(http_server_request_duration_seconds_count[1h]))
      # ...and the same for 5m
      - alert: PurchasingApiErrorBudgetFastBurn
        expr: |
          job:http_request_errors:ratio_rate1h{job="purchasing-api"} > (14.4 * 0.001)
          and
          job:http_request_errors:ratio_rate5m{job="purchasing-api"} > (14.4 * 0.001)
        for: 2m
        labels:
          severity: page
          team: purchasing
        annotations:
          summary: "Purchasing API is spending its monthly error budget 14.4x too fast"
          runbook_url: "https://runbooks.example.com/purchasing-api/error-budget-burn"
          dashboard_url: "https://grafana.example.com/d/purchasing-api-slo"
```

**Do: liveness without dependencies, readiness with them** (ASP.NET Core).

```csharp
builder.Services.AddHealthChecks()
    .AddCheck<DatabaseHealthCheck>("database", tags: ["ready"]);

app.MapHealthChecks("/health/live", new HealthCheckOptions { Predicate = _ => false });
app.MapHealthChecks("/health/ready", new HealthCheckOptions { Predicate = c => c.Tags.Contains("ready") });
```

**Don't:** page on `node_cpu > 80%`, add an alert without a runbook, or check the database in the liveness probe (every instance restarts when the database blips).
