---
name: architecture-tests
title: Architecture tests
area: testing
version: 1.0.0
target: skill
description: "Encodes the active architecture pack's dependency, boundary and naming rules as automated tests that run with the unit tests (ArchUnitNET or NetArchTest for .NET, dependency-cruiser or eslint-plugin-boundaries for TypeScript). Use when an architecture pack is active or a story adds a layer, module or slice."
requires: []
conflicts: []
stages: [plan, tests, code-review]
detect: ["TngTech.ArchUnitNET", "NetArchTest.Rules", "dependency-cruiser", ".dependency-cruiser.js", "eslint-plugin-boundaries"]
---

# Architecture tests

How the dependency and naming rules of the active architecture pack become tests that fail the build; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `dotnet_library` | Which library checks .NET assemblies? | archunitnet / netarchtest / none | archunitnet (maintained; NetArchTest.Rules has had no release since 2021) |
| `ts_library` | Which tool checks TypeScript imports? | dependency-cruiser / eslint-plugin-boundaries / none | none (dependency-cruiser when the repo has TypeScript) |

## Rules

- Encode every dependency, boundary and naming rule of the active architecture pack (`clean-architecture`, `n-tier`, `vertical-slice`, `modular-monolith`); with `layout=folders` these tests are the only guard.
- One test per rule, named after the rule (`Domain_does_not_depend_on_other_layers`), with a reason quoting the rule.
- Run them with the unit tests (same project or a `*.ArchitectureTests` project in the same `dotnet test`, or the `npm test` script); no separate opt-in step.
- Load production assemblies through a marker type (`typeof(Order).Assembly`), never a file path.
- (dotnet_library=archunitnet) Reference `TngTech.ArchUnitNET` plus the runner package (`TngTech.ArchUnitNET.xUnitV3`, `.xUnit`, `.NUnit`, `.MSTestV4`, `.TUnit`). Build one static `Architecture` with `new ArchLoader().LoadAssemblies(...).Build()`.
- (dotnet_library=archunitnet) Define layers with `Types().That().ResideInNamespaceOrBelow("Shop.Domain").As("Domain")` (`ResideInNamespace` matches the exact namespace only). End rules with `.Because("...").Check(Architecture)`.
- (dotnet_library=archunitnet) Check module or slice cycles with `Slices().Matching("Shop.Modules.(*)").Should().BeFreeOfCycles()`.
- (dotnet_library=netarchtest) Use `Types.InAssembly(asm).That().ResideInNamespace(...).ShouldNot().HaveDependencyOn(...).GetResult()`; assert `IsSuccessful` and print `FailingTypeNames` in the message.
- (ts_library=dependency-cruiser) Add one `forbidden` entry per rule to `.dependency-cruiser.js` (`name`, `severity: 'error'`, `from.path`, `to.path`), keep the generated `no-circular` rule, and run `depcruise src` in the test script.
- (ts_library=eslint-plugin-boundaries) Declare each layer or feature in `boundaries/elements` and set `boundaries/dependencies` to error with `default: 'disallow'` and explicit `allow` policies.
- Add each new layer, module or slice to the rules in the same change.
- A failing architecture test is a code defect: fix the dependency. Never skip the test, delete it, or widen an exclusion unless the plan records an architecture decision.

## Review checklist

- [ ] Every dependency rule of the active architecture pack has a test.
- [ ] Each test checks one rule and is named after it.
- [ ] Layer selectors include sub-namespaces or sub-folders.
- [ ] New layers, modules or slices are covered.
- [ ] No architecture test is skipped and no exclusion was widened without a recorded decision.

## Verification

- The architecture tests run in the normal unit test command and pass.
- A new rule is seen failing once against a deliberate violation, which is then removed.
