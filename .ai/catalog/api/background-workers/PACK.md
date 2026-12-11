---
name: background-workers
title: Background workers
area: api
version: 1.0.0
target: skill
description: "Background and scheduled work with BackgroundService, Hangfire or Quartz.NET: cancellation, scopes, failure handling, idempotency, retries, single-instance locking and metrics. Use when adding or changing hosted services, queued jobs or scheduled jobs."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["BackgroundService", "IHostedService", "Hangfire.Core", "Quartz.Extensions.Hosting", "PeriodicTimer"]
---

# Background workers

How work that runs outside a request is hosted, stopped, retried and observed.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `host` | What runs background work? | background-service / hangfire / quartz | background-service (built in; pick a scheduler for persisted or cron jobs) |
| `max_attempts` | Attempts before a job is marked failed | 3 / 5 / other | 5 (rides out short outages) |

## Rules

- Pass the stopping or job cancellation token to every async call and leave loops promptly when it is cancelled.
- Before .NET 10, do no synchronous work before the first `await` in `ExecuteAsync`: it blocks host start-up.
- Create a scope per unit of work (`IServiceScopeFactory.CreateAsyncScope()`); never inject scoped services such as a `DbContext` into a hosted service.
- Catch, log and record failures per unit of work inside the loop. An exception that escapes `ExecuteAsync` stops the host (.NET 6+, `BackgroundServiceExceptionBehavior.StopHost`); never set `Ignore`, which leaves the worker silently dead.
- Run intervals with `PeriodicTimer` and `WaitForNextTickAsync(stoppingToken)`, not `Task.Delay` loops or timer callbacks.
- Make every job idempotent: running it twice for the same input has the same effect (see `idempotency`).
- Retry transient failures with exponential backoff and jitter, at most {{max_attempts}} attempts, then mark the item failed and keep it for inspection (see `resilience`).
- Guard work that must run on one instance at a time with a distributed lock or a scheduler with cluster locking; never assume a single replica.
- Pass IDs to jobs, never entities or large payloads; load fresh data inside the job.
- (host=background-service) Register with `AddHostedService<T>()`. Feed queued work through a bounded `Channel<T>`; persist work that must survive a restart (see `outbox`).
- (host=hangfire) Give job methods a `CancellationToken` parameter. Set `[AutomaticRetry(Attempts = {{max_attempts}})]` (the default is 10) and `[DisableConcurrentExecution(…)]` on jobs that must not overlap. Protect the dashboard with an authorization filter.
- (host=quartz) Use a persistent store with clustering (`UsePersistentStore`, `UseClustering`) for more than one instance, `[DisallowConcurrentExecution]` on jobs that must not overlap, and `AddQuartzHostedService(o => o.WaitForJobsToComplete = true)`.
- Set `HostOptions.ShutdownTimeout` above the longest unit of work, or make work resumable.
- Emit metrics for job duration, outcomes and queue length (see `observability`).

## Spec inputs

- Each job: trigger or schedule, input, idempotency key, retry policy, concurrency (single instance or parallel) and the metric or alert that shows it failing.

## Review checklist

- [ ] Cancellation tokens flow to every async call; loops stop on shutdown.
- [ ] Scoped services are resolved from a scope per unit of work.
- [ ] One failing item cannot stop the worker; failures are recorded and retried with a limit.
- [ ] Jobs are idempotent and take IDs, not entities.
- [ ] Single-instance work is protected by a lock or the scheduler.

## Verification

- Unit tests run one unit of work with fakes, and drive timers with `FakeTimeProvider` (`Microsoft.Extensions.TimeProvider.Testing`; `PeriodicTimer` takes a `TimeProvider` on .NET 8+).
- Tests that a cancelled token stops the service promptly and that a failing item does not end the loop.
- Running two instances against a shared store executes a single-instance job once (optional).
