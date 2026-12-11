---
name: build-node-npm
title: Node.js build and guardrail commands (npm)
area: build
version: 1.0.0
target: skill
description: Exact npm commands and pass conditions for the guardrail checks (install, build, type check, lint, format, dependency audit, tests, skips, discovery, bypass scan) in a Node.js or TypeScript project managed with npm. Use when running the guardrails, when the profile asks for build or test commands, or when a plan touches package.json, lock files or tool configuration.
requires: []
conflicts: []
stages: [tech-spec, plan, guardrails, implement, code-review]
detect: ["package-lock.json", "package.json", "tsconfig.json"]
---

# Node.js build and guardrail commands (npm)

Maps the generic guardrail checks in `.ai/rules/testing-strategy.md` to npm. Run every command from `{{package_dir}}`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `package_dir` | Folder that holds `package.json` and `package-lock.json` | path | repository root |
| `typecheck` | Run the TypeScript compiler as a separate check? | yes / no | yes when `tsconfig.json` exists |
| `lint_script` | npm script that lints | name / none | lint |
| `format_script` | npm script that checks formatting without writing | name / none | format:check |
| `audit_level` | Lowest audit severity that fails | low / moderate / high / critical | low (any vulnerability fails) |
| `audit_scope` | Audit which dependencies? | all / production | all |
| `test_results` | JUnit XML file the test run writes | path | `<out>/junit.xml` |

## Rules

- Install: `npm ci --no-audit --no-fund`. Passes on exit 0. It exits 1 when `package-lock.json` and `package.json` disagree; never fall back to `npm install`.
- Build: `npm run build --if-present`. Passes on exit 0. A missing `build` script also exits 0; report the check as `n/a: no build script`.
- (typecheck=yes) Type check: `npx tsc --noEmit`. Passes on exit 0; errors exit 2.
- (lint_script!=none) Lint: `npm run {{lint_script}} -- --max-warnings 0` (ESLint). Passes on exit 0. Without `--max-warnings 0`, ESLint exits 0 on warnings.
- (format_script!=none) Format: `npm run {{format_script}}` (for example `prettier --check .`). Passes on exit 0; unformatted files exit 1.
- (audit_scope=all) Dependency audit: `npm audit --json --audit-level={{audit_level}}`.
- (audit_scope=production) Dependency audit: `npm audit --json --omit=dev --audit-level={{audit_level}}`.
- Read `metadata.vulnerabilities` (counts per severity) and the `vulnerabilities` object (package names) from the audit JSON. The exit code is 1 when a vulnerability at or above the level exists, so also save the JSON for the report.
- Tests: `npm test -- <runner flags>`. The flags must write `{{test_results}}`, fail on a focused test (`.only`), and fail when no test runs. For Vitest: `--allowOnly=false --reporter=default --reporter=junit --outputFile.junit={{test_results}}`. Another runner needs flags with the same effect, recorded in the profile's Commands.
- Test counts: read the `<testsuites>` element (`tests`, `failures`, `errors`) and each `<testsuite skipped="n">`. Passes when the exit code is 0 and failures plus errors is 0.
- Skips: compare the skipped test names (`<testcase>` with a `<skipped/>` child) with the baseline. Skipped tests exit 0.
- Discovery: `tests` is not 0 when it was not 0 in the baseline. Vitest exits 1 when it finds no test file; never add `--passWithNoTests`.
- Record `node --version` and `npm --version` in every run.
- Bypass patterns (post runs): added `eslint-disable`, `@ts-ignore`, `@ts-expect-error` or `@ts-nocheck`; `"strict": false` or a removed strict option in `tsconfig*.json`; a rule turned `off` or `warn` in the ESLint config; new entries in `.eslintignore`, `.prettierignore` or the ESLint `ignores`; `.skip`, `.only`, `.todo`, `xit` or `xdescribe` in tests; `--passWithNoTests`; `overrides` or `resolutions` added to hide an audit finding.

## Spec inputs

- New or upgraded packages: exact version, licence, and whether they go in `dependencies` or `devDependencies`.
- A change to the Node.js version (`engines`, `.nvmrc`, `.node-version`) is a technical dependency with an owner.

## Review checklist

- [ ] `package.json` and `package-lock.json` change together; no lock file churn without a dependency change.
- [ ] New dependencies have an exact or caret version as the project requires, a licence check and the right dependency group.
- [ ] No new item from the bypass patterns, unless the plan lists it with a reason.
- [ ] Scripts the guardrails call (`build`, `{{lint_script}}`, `{{format_script}}`, `test`) still exist and keep their meaning.

## Verification

- Every check above ran with its exit code and evidence file in `06-guardrails.md`.
- The audit counts, test counts and skipped test names are compared with the baseline run.
