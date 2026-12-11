---
name: feature-flags
title: Feature flags
area: practices
version: 1.0.0
target: skill
description: "Release feature flags with safe defaults, an owner and removal date per flag, server-side evaluation and tests for both paths. Use when adding, checking or removing a feature flag, or when rolling out a risky change gradually."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Microsoft.FeatureManagement", "Microsoft.FeatureManagement.AspNetCore", "OpenFeature", "LaunchDarkly.ServerSdk", "feature_management", "@openfeature/web-sdk"]
---

# Feature flags

How flags are defined, evaluated, tested and removed.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `provider` | Which flag provider? | microsoft-featuremanagement / openfeature / launchdarkly / configuration | microsoft-featuremanagement (built for .NET, configuration-based, no vendor) |
| `max_flag_age_days` | Maximum days a release flag may live | 30 / 60 / 90 | 60 (long enough to roll out, short enough to clean up) |

## Rules

- Use a flag only to release unfinished or risky changes. Permanent settings belong in options; access control belongs in authorization.
- Declare each flag once in one `FeatureFlags` class, with its name, owner, creation date, removal date (at most {{max_flag_age_days}} days later) and removal ticket. Never use string literals at call sites.
- Default every flag to off: a missing flag, missing configuration or provider error gives the old behaviour.
- Evaluate a flag once per request or operation at the outermost decision point and pass the result down; do not re-check it in lower layers.
- Never nest flags: code inside one flag's path does not check another flag.
- Evaluate flags that affect security, pricing or data access on the server; clients get only the result they need for display.
- Never use a flag as a permission. Authorization checks run in both paths.
- Keep both paths compatible with the same database schema and contracts (expand first, contract after removal).
- Test both paths: every flag has tests with the flag on and off.
- Remove the flag, its configuration and the losing path by the removal date, and close the removal ticket.
- (provider=microsoft-featuremanagement) Register with `AddFeatureManagement()`, define flags in the `feature_management` section (`feature_flags` with `id` and `enabled`), check with `IVariantFeatureManager.IsEnabledAsync(name, ct)`, and gate controllers with `[FeatureGate]` (package `Microsoft.FeatureManagement.AspNetCore`).
- (provider=openfeature) Set the provider once at startup with `Api.Instance.SetProviderAsync` (or `AddOpenFeature` from `OpenFeature.Hosting`), evaluate with `GetBooleanValueAsync(key, false, context)`, and use `InMemoryProvider` in tests.
- (provider=launchdarkly) Use one `LdClient` singleton, evaluate with `BoolVariation(key, context, false)` with a `Context` built from server-side identity, and never send the SDK key to a client.
- (provider=configuration) Bind flags to one options class of `bool` properties that default to `false`, read through `IOptionsMonitor<T>`.

## Spec inputs

- Per flag: name, owner, removal date, removal ticket, rollout plan and behaviour when off.

## Review checklist

- [ ] New flags are declared in `FeatureFlags` with owner, removal date and ticket.
- [ ] The default and the error path are off.
- [ ] No nested flag checks and no flag used for authorization.
- [ ] Tests cover the flag on and off.
- [ ] Removed flags leave no configuration, constant or dead path behind.

## Verification

- Tests run each flagged path with the flag on and off.
- A unit test reads the `FeatureFlags` metadata and fails when a flag is past its removal date.
- Search for flag names in code and configuration before closing a removal ticket.
