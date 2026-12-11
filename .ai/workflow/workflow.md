# Workflow and status model

Single source of truth for how work moves between agents. If an agent file disagrees with this file, this file wins (and the `retrospective` agent fixes the agent file). Every specialist agent follows `.ai/workflow/handoff-contract.md` and reads only its own rows of the Routing table below.

## Project profile and rule packs

The template is stack-agnostic. What a project builds with, and which rules apply, lives in the **project profile** `.ai/project/profile.md`, written by the `project-setup` agent.

- **Catalog.** `.ai/catalog/<area>/<pack>/PACK.md` holds reusable rule packs (UI and UX, accessibility, API, architecture, practices, data, testing, build). The format is in `.ai/catalog/README.md`. The catalog is template-owned; projects never edit it.
- **Setup.** `project-setup` explores the repository, asks the user which packs and options apply, records the answers as decisions (`PD-nn`), and instantiates every active pack once: target `instructions` → `.github/instructions/<pack>.instructions.md` (applied by path), target `skill` → `.github/skills/<pack>/SKILL.md`. It also writes the project block of `.github/copilot-instructions.md`. Modes: `init` (first run), `amend` (change the profile), `upgrade` (a newer catalog version).
- **G0 – project profile approved.** The user approves the profile; `project-setup` records it in the profile front matter (`status: approved`, `revision`, `approved`). No work item starts and no work item stage runs while the profile is not approved. Ad-hoc requests (see the handoff contract) still work.
- **Area map.** The profile maps path globs to packs (for example `src/**/*.razor` → `ui-blazor`, `accessibility`). It tells the agents which packs a changed file needs.
- **Rule scope.** Packs apply to new and changed code. Existing code that breaks them is recorded in the profile as tech debt (`DEBT-nn`), not fixed in passing. `project-setup` proposes enforcement and scaffolding as work items (`PW-nn`); it never changes product code.

### Packs per work item

Agents load only the packs a work item needs, never the whole set:

1. **tech-spec**: the tech-refiner maps the work item's areas to active packs in `03-tech-spec.md` (`## Profile mapping`: pack, why, the `TR`/`NFR` it serves). A needed rule that no active pack covers, an option the work item must change, or a profile `TODO` that blocks the spec is a profile gap (`PG-nn`) and the verdict is `PROFILE_GAP`.
2. **plan**: the planner lists the packs in `04-plan.md` (`## Packs`) and tags every step with the packs it needs (`[packs: rest-controllers, problem-details]`). The plan-reviewer checks the tags against the area map and the paths each step changes.
3. **implement**: the implementer reads the packs tagged on its steps, plus `.ai/rules/security-checklist.md` and `.ai/rules/performance-checklist.md`. Instructions packs also apply automatically by path.
4. **guardrails**: the commands come from the active build packs (`area: build`); with several, run each.
5. **code-review**: the review checklists of the tagged packs. A changed file whose area-map packs were not tagged is a finding.
6. **tests and e2e**: the active testing packs and, for UI work, the accessibility pack.
7. **retro**: proposes pack changes (see the `retrospective` agent).

### Profile changes

- A `PG-nn` stops the work item: `project-setup` runs in `amend` mode, the user approves the new revision (G0 again), then the tech-spec runs again.
- `status.md` records the `profile_revision` a work item was specified with. After an amend, the orchestrator lists the in-flight work items that use a changed pack; for each, the user decides whether it continues (the changed packs apply from its current stage on) or goes back to `plan`. Either way its `profile_revision` moves to the new revision. While the profile is `amending`, no work item stage runs.
- A conflict between the profile and an approved spec or plan is a finding, never resolved silently.

## Work item layout

Every change that alters product behaviour gets a folder `.ai/work/WI-NNN-kebab-slug/`. Trivial edits (typos, comments, formatting) do not need one.

Work items are **local working state**. `.ai/work/*` is git-ignored (only `.gitkeep` is tracked), so they are never committed or pushed. Everything a reviewer needs must therefore be in the pull request itself: the `git` agent writes the PR body from the work item. The orchestrator creates `.ai/work/INDEX.md` from `.ai/templates/INDEX.md` when it is missing.

```
WI-001-button-loading-state/
├── status.md              # orchestrator + every agent (see below)
├── 01-request.md          # orchestrator  – verbatim request, ticket, chat decisions, Answers, Amendments
├── 02-story.md            # story-refiner – functional: outcome, acceptance criteria, dependencies
├── 03-tech-spec.md        # tech-refiner  – technical: requirements, API contract, NFRs, dependencies
├── 04-plan.md             # planner
├── 05-plan-review.md      # plan-reviewer
├── 06-guardrails.md       # implementer-guardrails – build and test gate, one section per run (pre and post)
├── guardrails/            # implementer-guardrails – raw results per run (build output, TRX files)
├── 07-implementation.md   # implementer
├── 08-code-review.md      # code-reviewer
├── 09-tests.md            # test-writer
├── 10-e2e.md              # e2e-tester
├── 11-docs.md             # documenter
├── 12-pull-request.md     # git
├── 13-pr-review.md        # pr-reviewer
├── 14-release.md          # release
└── 15-retro.md            # retrospective
```

The file number equals the stage number. Subagents do **not** see the chat. Anything decided in chat must be written to `01-request.md` (or its `Answers` or `Amendments` section) before delegating.

`01-request.md` names the ticket as a reference in the active connector's format (see `.ai/connectors/`), or `none`.

### IDs

| ID | Meaning | Written by |
|----|---------|------------|
| `S1`, `S1-AC1` | story, acceptance criterion | story-refiner |
| `SQ-nn`, `DEP-nn`, `EV-nn` | story question, functional dependency, AI evaluation case | story-refiner |
| `TR-nn`, `NFR-nn`, `TD-nn` | technical requirement, non-functional requirement, technical dependency | tech-refiner |
| `TQ-nn`, `CX-nn`, `SF-nn`, `PG-nn` | technical question, contradiction, story finding, profile gap | tech-refiner |
| `PD-nn`, `DEBT-nn`, `PW-nn` | profile decision, tech debt, proposed work item (in `.ai/project/profile.md`) | project-setup |
| `P-nn`, `C-nn`, `PR-nn` | plan, code and pull-request review findings | plan-reviewer, code-reviewer, pr-reviewer |
| `G-nn` | build and test guardrail failure | implementer-guardrails |
| `T-nn`, `E-nn`, `D-nn` | defects from tests, e2e and release | test-writer, e2e-tester, release |

## Stages

| # | Stage | Agent | Reads | Produces | Verdict |
|---|-------|-------|-------|----------|---------|
| 1 | request | orchestrator | chat | `01-request.md` | – |
| 2 | story | story-refiner | 01, ticket | `02-story.md` (+ ticket comment after G1) | READY / NEEDS_INPUT |
| 3 | tech-spec | tech-refiner | 01, 02, profile | `03-tech-spec.md` (+ ticket comment after G2) | READY / NEEDS_INPUT / STORY_CHANGES / PROFILE_GAP |
| 4 | plan | planner | 01, 02, 03 | `04-plan.md` | – |
| 5 | plan-review | plan-reviewer | 01–04 | `05-plan-review.md` | APPROVED / CHANGES_REQUESTED |
| 6 | guardrails | implementer-guardrails | 04, 06, 07, 09, build packs | `06-guardrails.md` (a pre run before and a post run after every implementation round) | PASS / FAIL |
| 7 | implement | implementer | 02–06, 08–10, 13, 14 | code + `07-implementation.md` | – |
| 8 | code-review | code-reviewer | diff, 02, 03, 04, 06, 07 | `08-code-review.md` | APPROVED / CHANGES_REQUESTED |
| 9 | tests | test-writer | 02, 03, 04, 07, 08 | tests + `09-tests.md` | PASS / FAIL |
| 10 | e2e | e2e-tester | 02, 03, 04, 07, 09 | end-to-end tests + `10-e2e.md` | PASS / FAIL |
| 11 | docs | documenter | all | docs + `11-docs.md` | – |
| 12 | pr | git | 01, 02, 03, 06–11 | branch, commits, pull request + `12-pull-request.md` | – |
| 13 | pr-review | pr-reviewer | PR, 01–04 | `13-pr-review.md` | APPROVED / CHANGES_REQUESTED / NEEDS_INPUT |
| 14 | release | release | PR | local Docker deployment + `14-release.md` | PASS / FAIL |
| 15 | retro | retrospective | all, lessons | `15-retro.md` + project edits, profile amend requests, template proposals | – |
| 16 | merge | git | status, 12–15 | merged PR (no artifact) | – |

To reorder stages (for example code-review after tests), change this table and the routing below only.

Stage 6 runs twice around every implementation round: `guardrails-pre` before the implementer starts and `guardrails-post` after it finishes (see Routing).

`docker` and `project-setup` are not stages. `docker` serves ad-hoc Docker requests; `project-setup` runs per project, before any work item and on every amend (see "Project profile and rule packs").

## Human gates

The orchestrator stops and asks the user at:

- **G0 – project profile approved**: before the first work item, and after every amend or upgrade. The user sees the stacks found with their evidence, the active packs with their options, the conflicts and how they were decided, the open `TODO`s, the tech debt and the proposed work items. `project-setup` records the approval in the profile, not in `status.md`.
- **G1 – story approved**: after story-refiner returns READY. The user sees the outcome, the acceptance criteria count, the dependencies with owners, the split decision, and the warnings (dependencies without a link).
- **G2 – tech spec approved**: after tech-refiner returns READY. The user sees the public contract with its compatibility impact, the NFR targets, the technical dependencies with owners, the packs from the profile mapping, the runtime or framework version when a build pack asks for one per work item, and the warnings.
- **G3 – plan approved**: after plan-reviewer returns APPROVED. The user sees the steps with their pack tags.
- **G4 – merge approved**: after retro. The user sees the PR link, the pr-review verdict, the release result and the retro summary (including its profile amend requests and template proposals), and approves merging the pull request. After the merge the orchestrator offers to run `project-setup` (amend) for the amend requests.

Approvals are recorded in `status.md` (`approvals:`) only after an explicit user "approved". Never infer approval. Opening a PR needs no gate; merging always does. When a gated stage runs again (rework or amendment), its approval and every later approval go back to `pending`.

**Publishing.** After G1 and after G2, the orchestrator runs the same refiner again in `publish` mode, which posts the approved story or tech spec as a comment on the ticket through the active connector (`.ai/connectors/`). No ticket or no connector: the stage is skipped and logged. A failed post is reported to the user, who chooses to retry or continue unpublished. A re-approved revision is posted as a new comment; the ticket itself is never edited.

## Questions and answers

- Agents ask with IDs: `SQ-nn` (story-refiner), `TQ-nn` (tech-refiner), each with why it matters, the options and a **proposed answer**. Questions from other agents use their findings or `Open questions`.
- The orchestrator shows the open questions with their proposed answers and asks the user. The user may answer one by one, or bulk-accept proposed answers by naming them ("accept the proposed answers for SQ-01 to SQ-04", "accept all proposed answers").
- The orchestrator appends every answer to `01-request.md` under `## Answers`:

  | ID | Answer | By | Date | How |
  |----|--------|----|------|-----|
  | SQ-01 | Only users with the admin role can reset. | user | 2026-05-02 | answered in chat |
  | SQ-02 | (proposed answer, verbatim) | user | 2026-05-02 | bulk accept "SQ-01 to SQ-04" |

- A proposed answer is never a decision until the user confirms it. Silence, "ok, continue" or approval of something else is not an answer. The orchestrator records a bulk accept per ID, covering exactly the open questions it showed the user.
- The refiner re-runs, moves each answer into its Decisions table and into the criteria or spec, and closes the question. IDs are never reused.
- **Split.** When the user accepts a story-refiner split proposal, this work item keeps the item the proposal names, and the orchestrator creates one new work item per other item. Each gets its own story, spec, plan and pull request. The new ones wait at stage `story` in `INDEX.md` until the user starts them.

## Routing

| After | Verdict | Next |
|-------|---------|------|
| request | recorded | story |
| story | READY | G1, then story (publish), then tech-spec |
| story | NEEDS_INPUT | ask user, record answers, re-run story |
| story | NEEDS_INPUT, split accepted | create the new work items, then re-run story for this one |
| tech-spec | READY | G2, then tech-spec (publish), then plan |
| tech-spec | NEEDS_INPUT | ask user, record answers, re-run tech-spec |
| tech-spec | STORY_CHANGES | story (`rework.story` +1), G1, publish, then tech-spec |
| tech-spec | PROFILE_GAP | `state: blocked`, `next_agent: project-setup`; project-setup (amend, with the `PG-nn`), G0, then tech-spec (`rework.spec` +1) |
| plan-review | CHANGES_REQUESTED, a finding owned by `story` | story (`rework.story` +1), G1, publish, tech-spec, G2, publish, plan (revise), plan-review |
| plan-review | CHANGES_REQUESTED, a finding owned by `spec` | tech-spec (`rework.spec` +1), G2, publish, then plan (revise), then plan-review |
| plan-review | CHANGES_REQUESTED, only findings owned by `plan` | planner (`rework.plan` +1), then plan-review |
| plan-review | APPROVED | G3, then guardrails-pre |
| guardrails-pre | PASS | implement |
| guardrails-pre | FAIL (any cause) | `state: blocked`, `next_agent: human`; the implementer does not start. The user fixes the failure, or opens a separate work item for it and this one waits. Then guardrails-pre again |
| implement | done | guardrails-post |
| guardrails-post | PASS | code-review (delta after the first round) |
| guardrails-post | FAIL (code) | implement (`rework.guard` +1), then guardrails-post |
| guardrails-post | FAIL (environment) | `state: blocked`; the user fixes the environment, then guardrails-post again |
| code-review | CHANGES_REQUESTED | guardrails-pre, implement (`rework.code` +1), guardrails-post, code-review (delta) |
| code-review | APPROVED | tests |
| tests | FAIL (product defect) | guardrails-pre (the defect tests may fail), implement (`rework.defects` +1), guardrails-post, code-review (delta), tests |
| tests | PASS | e2e |
| e2e | FAIL (product defect) | guardrails-pre, implement (`rework.defects` +1), guardrails-post, code-review (delta), tests, e2e |
| e2e | PASS | docs |
| docs | done | pr |
| pr | PR created or updated | pr-review |
| pr-review | APPROVED | release |
| pr-review | CHANGES_REQUESTED | PR fix loop (`rework.pr` +1) |
| pr-review | NEEDS_INPUT | ask user, re-run pr-review |
| release | PASS | retro |
| release | FAIL (product defect) | PR fix loop (`rework.defects` +1) |
| release | FAIL (environment) | `state: blocked`; the user fixes the environment, then re-run release |
| retro | done | G4, then merge |
| merge | merged | done |
| merge | head changed beyond process files | pr-review (delta), then release, then G4 again |

Rules:

- **Guardrails wrap every implementation round.** Whatever sends work to `implement` (including the PR fix loop and a failed release), guardrails-pre runs first and the implementer always hands off to guardrails-post. The implementer never starts after a failed or missing pre run, and its work never moves on after a failed post run. A round started by a failed guardrails-post needs no new pre run: that post run already checked the same code. In a pre run, only the tests named by open `T-nn` defects may fail.
- Any product-code change made after a code-review APPROVED requires a delta code-review before moving on.
- **PR fix loop**: route each open finding to the stage that owns the affected artifact (product code → guardrails-pre, then implement, tests → tests, e2e tests → e2e, docs → docs, PR title, body, commits or branch → pr). Then re-run every stage from the earliest affected one through release, reviewers in delta mode. Stage `pr` pushes to the existing pull request; it never opens a second one.
- After pr-review is APPROVED and release has passed, only **process files** may change before merge: `.ai/**`, `.github/agents/**`, `.github/instructions/**`, `.github/skills/**`, `.github/copilot-instructions.md`, `.github/pull_request_template.md`. Any other change needs a delta pr-review and a new release first. The `git` agent enforces this at merge time against the reviewed and the released commit, with `git diff --name-only --no-renames` so that renames cannot hide a changed product file.
- Each rework counter has a limit of **2**. Exceeding it sets `state: blocked` and escalates to the user with a summary of why the loop is not converging.
- When a plan-review has findings for several owners, route to the earliest owner (story before spec before plan); later owners address their findings in the same pass.
- A review is APPROVED only when no Blocker or Major finding is open.
- Severity scale for all findings: **Blocker** (must fix, unsafe or wrong), **Major** (should fix before merge), **Minor** (fix if cheap), **Nit** (optional).

## `status.md`

Copy `.ai/templates/status.md`. Front matter fields:

| Field | Values |
|-------|--------|
| `current_stage` | request, story, tech-spec, plan, plan-review, guardrails-pre, implement, guardrails-post, code-review, tests, e2e, docs, pr, pr-review, release, retro, merge, done |
| `state` | pending, in-progress, awaiting-human, needs-rework, blocked, done |
| `next_agent` | agent that should act next (or `human`) |
| `rework` | counters `story`, `spec`, `plan`, `guard`, `code`, `defects`, `pr` |
| `approvals` | `story` (G1), `spec` (G2), `plan` (G3), `merge` (G4): pending or approved |
| `profile_revision` | `revision` of the approved profile the work item was specified with; set by the orchestrator when the work item starts and after a PROFILE_GAP amend |
| `pr` | pull request number, set by `git` when the PR is opened |
| `branch` | working branch, set by `git` |
| `updated` | ISO date of last change |

Board row states: pending, in-progress, done, rework, blocked, skipped. When a loop goes back, set the target row to `rework` and reset later rows to `pending`.

`.ai/work/INDEX.md` lists every work item (local, git-ignored); the orchestrator keeps it in sync and fills its PR column from `status.md`.

## Handoff contract, ad-hoc use and precedence

See `.ai/workflow/handoff-contract.md`. Agents read that file instead of this whole one.
