# Testing strategy (test-writer, e2e-tester, implementer-guardrails, implementer)

Generic rules. The tools, locations and commands come from the project profile (`.ai/project/profile.md`: Stacks, Commands) and its active testing and build packs.

## Pyramid

| Level | Proves | Where the tool and location come from |
|-------|--------|---------------------------------------|
| Unit | Logic of one unit in isolation | the active unit test pack (for example `xunit`, `vitest-testing-library`) |
| Component | Rendering, parameters, events, state and disposal of one UI component | the active component test pack (for example `bunit`, `vitest-testing-library`) |
| Integration | A slice with its real infrastructure (database, HTTP pipeline, broker) | the active integration packs (for example `testcontainers`) |
| End-to-end | User-visible behaviour in a real browser or app against the running application | the active end-to-end pack (for example `playwright-dotnet`, `playwright-ts`) |
| Architecture | Dependency and layering rules of the profile | `architecture-tests`, when active |

## Rules

- Every acceptance criterion has at least one test at the lowest level that can prove it. Use end-to-end tests only for what needs the running application (focus, keyboard, layout, real browser APIs, cross-component flows).
- Test names state behaviour and the criterion they prove: `Button_WhenLoading_DisablesClick` / `S1-AC2 loading button ignores click`.
- Tests are deterministic and independent: no sleeps, no order dependence, no real external network.
- A failing test is never deleted, skipped or weakened to get green. Report a defect instead.
- Flaky = bug. Investigate; do not add retries.
- UI work: the accessibility checks of the active accessibility pack run in the end-to-end tests.

## Guardrail checks (implementer-guardrails, implementer)

The `implementer-guardrails` agent runs these before and after every implementation round, and the implementer runs checks 1 to 6 before handing off. Any failure blocks. Run them in this order. Each active build pack (`area: build`) gives the exact command, how to read its result, the tool versions to record and its bypass patterns. A check the pack marks `n/a` is reported as `n/a: <reason>`.

| # | Check | Passes when |
|---|-------|-------------|
| 1 | Install | Dependencies restore exactly from the lock files. |
| 2 | Build | Everything compiles with warnings treated as errors. Incremental shortcuts that hide warnings are not allowed. |
| 3 | Static analysis | Type checking and linting report no error and no warning. |
| 4 | Format | The formatter in verify mode reports no change. |
| 5 | Dependency audit | No known vulnerability at or above the pack's audit level, direct or transitive. Read the report: some tools exit 0 when they find vulnerabilities. |
| 6 | Unit and component tests | Every test project or suite (not end-to-end) exits successfully and its results file shows 0 failed. End-to-end tests belong to the `e2e-tester`. |
| 7 | No new skipped tests | Every skipped test in the results files was already skipped in the baseline. Skipped tests do not fail the run, so read the results. |
| 8 | Test discovery | The executed count is not 0 for a project or suite that executed tests in the baseline. |
| 9 | Bypass scan (post runs only) | `git diff --no-renames -U0 <baseline-fingerprint> <current-fingerprint>` adds nothing from the build packs' bypass patterns, unless `04-plan.md` lists it with a reason. |

**Working-tree fingerprint.** It identifies exactly which code a run checked. It includes untracked files, honours `.gitignore`, ignores `.ai/`, and does not touch the real git index:

```sh
idx="$(mktemp -u)"; GIT_INDEX_FILE="$idx" git add -A -- . ':(exclude).ai' && GIT_INDEX_FILE="$idx" git write-tree; rm -f "$idx"
```

The output is a tree ID. The same code gives the same ID, and `git diff <id1> <id2>` shows what changed between two runs.
