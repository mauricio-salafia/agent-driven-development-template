---
name: build-dotnet
title: .NET build and guardrail commands
area: build
version: 1.0.0
target: skill
description: Exact dotnet CLI commands and pass conditions for the guardrail checks (build with warnings as errors, format, vulnerable packages, tests with TRX results, skips, discovery, bypass scan) and the target framework policy of a .NET solution. Use when running the guardrails, when the profile asks for build or test commands, or when a spec or plan touches project files, packages or the target framework.
requires: []
conflicts: []
stages: [tech-spec, plan, guardrails, implement, code-review]
detect: ["*.sln", "*.slnx", "*.csproj", "global.json", "Directory.Build.props"]
---

# .NET build and guardrail commands

Maps the generic guardrail checks in `.ai/rules/testing-strategy.md` to the dotnet CLI. Run from the repository root. `<out>` is the run's results folder.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `solution` | Solution the guardrails build | path | the single `*.sln` or `*.slnx` in the root |
| `test_projects` | Which projects hold unit and component tests? | glob | test projects under `tests/` except `*.E2E` |
| `test_platform` | Test platform of `dotnet test`, and how MTP writes TRX | vstest / mtp-xunit / mtp-trx-extension | vstest; an mtp option when `global.json` sets `test.runner` to `Microsoft.Testing.Platform` (mtp-xunit for xUnit v3, mtp-trx-extension with `Microsoft.Testing.Extensions.TrxReport`, included in MSTest.Sdk) |
| `audit_level` | Lowest advisory severity that fails | low / moderate / high / critical | low (any vulnerability fails) |
| `tfm_policy` | How is the target framework chosen? | fixed / per-work-item | fixed |
| `target_framework` | Target framework (fixed only) | TFM | the one the projects use today |

## Rules

- Install: `n/a: restore runs inside the build`.
- Build: `dotnet build {{solution}} --no-incremental -warnaserror`. Passes on exit 0. Restore runs inside it, so NuGet audit warnings (`NU19xx`) fail it too. Keep `--no-incremental`: an incremental build skips up-to-date projects and hides their warnings. Static analysis is part of this check.
- Format: `dotnet format {{solution}} --verify-no-changes --no-restore`. Passes on exit 0; exit 2 lists the files as `path(line,col)`. Never run it without `--verify-no-changes`.
- Dependency audit: `dotnet list {{solution}} package --vulnerable --include-transitive --format json`. Passes when no `vulnerabilities` entry at or above `{{audit_level}}` exists. It exits 0 even when it finds some, so read the JSON.
- (test_platform=vstest) Tests, per test project: `dotnet test <project> --no-build --logger "trx;LogFileName=<ProjectName>.trx" --results-directory <out>`. Exit 0 and `failed="0"` in the TRX `Counters`. A skipped test is a `UnitTestResult` with `outcome="NotExecuted"`; `notExecuted` stays 0, so count `total` minus `executed`. A project with no tests exits 0.
- (test_platform=mtp-xunit) Tests, per test project: `dotnet test --project <project> --no-build --results-directory <out> --report-xunit-trx --report-xunit-trx-filename <ProjectName>.trx`.
- (test_platform=mtp-trx-extension) Tests, per test project: `dotnet test --project <project> --no-build --results-directory <out> --report-trx --report-trx-filename <ProjectName>.trx`.
- (test_platform!=vstest) Exit 0 passes, 2 means failed tests and 8 means zero tests ran. Skipped tests set `notExecuted` and still exit 0.
- Discovery: the `executed` counter is not 0 for a project that executed tests in the baseline.
- Skips: the names of the `NotExecuted` results match the baseline.
- Never run E2E projects here; the e2e stage runs them.
- Record `dotnet --version` and `global.json` in every run.
- Bypass patterns (post runs): `#pragma warning disable`, `[SuppressMessage]`, `<NoWarn>`, `<WarningsNotAsErrors>`, `<MSBuildWarningsAsMessages>`, `<TreatWarningsAsErrors>false`, `<NuGetAudit>` or `<NuGetAuditLevel>`, an `.editorconfig` severity lowered to `none`, `silent` or `suggestion`, `Skip =` on a test, a file excluded from formatting.
- (tfm_policy=fixed) Every project targets `{{target_framework}}`. Changing it is its own work item.
- (tfm_policy=per-work-item) The tech-refiner asks for the target framework of every work item (`TQ-nn`). It proposes the highest `channel-version` with `support-phase` `active` or `maintenance` in `https://builds.dotnet.microsoft.com/dotnet/release-metadata/releases-index.json`, names the newest `release-type: lts`, and cites source and date. Unreachable: the highest SDK in `dotnet --list-sdks`, said so. The answer applies to that work item only.

## Spec inputs

- New or upgraded packages: exact version, licence, and the project that references it.
- (tfm_policy=per-work-item) The target framework chosen for the work item, with its source.

## Review checklist

- [ ] Package versions are exact and match the spec; central package management is used when the solution has it.
- [ ] No new item from the bypass patterns, unless the plan lists it with a reason.
- [ ] Project files keep `Nullable`, warnings as errors and the analyzers the solution enables.
- [ ] Target frameworks follow the policy.

## Verification

- Every check above ran with its exit code and evidence file in `06-guardrails.md`.
- The TRX counters and skipped test names are compared with the baseline run.
