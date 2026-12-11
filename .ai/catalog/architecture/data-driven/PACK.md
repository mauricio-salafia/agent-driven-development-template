---
name: data-driven
title: Data-driven design
area: architecture
version: 1.0.0
target: skill
description: "Behaviour configured by validated, versioned metadata (rules, forms, workflows), and features measured with success metrics, analytics events and experiments. Use when adding or changing metadata that drives behaviour, a success metric, analytics instrumentation or an experiment."
requires: []
conflicts: []
stages: [story, tech-spec, plan, implement, code-review, tests]
detect: ["*.schema.json", "JsonSchema.Net", "NJsonSchema", "Microsoft.FeatureManagement", "tracking-plan", "analytics"]
---

# Data-driven design

Two meanings: behaviour configured by metadata (metadata-driven) and decisions based on measured product data (data-informed).

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `scope` | Which meaning applies? | metadata-driven / data-informed / both | both (each rule applies only to code that uses it) |
| `metadata_store` | Where is behaviour metadata kept? | repository / database / none | repository (reviewed and versioned through pull requests); none when `scope` is data-informed |

## Rules

- (scope!=data-informed) Give each kind of metadata (rule, form, workflow) a schema (JSON Schema 2020-12 or a typed model); validate documents on save and on load, and reject invalid ones on save.
- (scope!=data-informed) Version every metadata document and record the version used with each decision or record it produced.
- (metadata_store=repository) Change metadata only through pull requests, and validate every document in CI.
- (metadata_store=database) Change metadata only through an authorised API that records who changed what and when, with old and new values (see `auditing`); never through direct SQL.
- (scope!=data-informed) Cache loaded metadata and invalidate it when a new version is saved (see `caching`).
- (scope!=data-informed) Never execute metadata as code: no `eval`, `new Function`, C# scripting, dynamic LINQ strings or SQL built from metadata; interpret a closed set of operators defined in code.
- (scope!=data-informed) When metadata is missing or invalid at runtime, use the documented safe default (deny, hide or the last valid version) and log an error; never fail open.
- (scope!=data-informed) Reference fields, rules and steps by stable keys, never by display labels.
- (scope!=metadata-driven) Every story states one success metric with its definition, baseline, target and measurement window.
- (scope!=metadata-driven) Instrument the feature with analytics events named `<object>_<action>` in the past tense (`order_submitted`), each documented in the tracking plan (properties, types, trigger) before the code is written.
- (scope!=metadata-driven) Send analytics events through one tracking abstraction, asynchronously; a tracking failure never fails the user action.
- (scope!=metadata-driven) Put no personal data (names, e-mail or IP addresses, free text) in analytics events without a recorded legal basis and any required consent; use pseudonymous IDs.
- (scope!=metadata-driven) Run experiments behind feature flags (see `feature-flags`); assign variants deterministically per user and track an exposure event with flag and variant.
- (scope!=metadata-driven) Fix the decision rule (metric, minimum sample or duration) before an experiment starts; remove the flag and the losing variant after the decision.

## Spec inputs

- (scope!=data-informed) Metadata schema changes: fields, new version, migration of existing documents and the safe default.
- (scope!=metadata-driven) The success metric, the analytics events (name, properties, trigger) and any experiment with its flag and decision rule.

## Review checklist

- [ ] Metadata schema changes bump the version and keep validation on save and on load.
- [ ] No metadata value is executed as code or concatenated into a query.
- [ ] Missing or invalid metadata falls back to the safe default.
- [ ] New analytics events match the tracking plan and carry no personal data.
- [ ] Experiments use a feature flag and track exposure.

## Verification

- Test: every stored metadata document validates against its schema; an invalid one yields the safe default (optional in CI: `check-jsonschema` or `ajv-cli`).
- Test: tracked events match their documented schema (assert on a fake tracker).
- Architecture tests (see `architecture-tests`): no reference to scripting packages such as `Microsoft.CodeAnalysis.CSharp.Scripting`; only the tracking adapter references the analytics SDK.
