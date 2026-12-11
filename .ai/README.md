# `.ai/` – agent-driven development

Knowledge and state for the specialist agents defined in `.github/agents/`.

```
scripts/ai-template.sh             install or update the template in another repository (run from the template)
scripts/catalog-index.sh           regenerate (or --check) the catalog index after a pack changes (template repository only)

.github/
├── copilot-instructions.md        always-on entry point: template block + project-setup block
├── pull_request_template.md       PR body, filled in by the git agent
├── instructions/                  generated: file-scoped packs, auto-applied by glob (project-owned)
├── skills/                        generated: packs loaded on demand, <pack>/SKILL.md (project-owned)
└── agents/
    ├── project-setup.agent.md     explores the project, asks, writes the profile and the packs (G0)
    ├── orchestrator.agent.md      drives the flow, owns status
    ├── story-refiner.agent.md     request or ticket → functional story, zero open questions
    ├── tech-refiner.agent.md      story → technical spec: packs, requirements, contract, NFRs, dependencies
    ├── planner.agent.md           story + spec → plan, steps tagged with packs
    ├── plan-reviewer.agent.md     finds gaps and contradictions
    ├── implementer-guardrails.agent.md  build and test gate before and after every implementation round
    ├── implementer.agent.md       plan → code
    ├── code-reviewer.agent.md     security, performance, packs, correctness
    ├── test-writer.agent.md       unit / component / integration tests
    ├── e2e-tester.agent.md        end-to-end UI and accessibility tests
    ├── documenter.agent.md        docs and changelog
    ├── git.agent.md               commit, push, rebase, squash, merge, pull requests
    ├── pr-reviewer.agent.md       PR matches the user, ticket or task
    ├── release.agent.md           deploys a PR to local Docker and checks it
    ├── docker.agent.md            any local Docker operation (not a workflow stage)
    └── retrospective.agent.md     learns from a work item: project edits, amend requests, template proposals

.ai/
├── VERSION                        template version; role source (template) or installed (project)
├── template-manifest.txt          installed projects only: checksums of the template-owned files
├── project/                       this project (project-owned): profile.md, overview.md, architecture.md, owners.md
├── catalog/                       rule packs by area (ui, api, architecture, practices, data, testing, build)
├── connectors/                    how to read and comment on tickets, one file per tracker (default: GitHub Issues)
├── rules/                         generic checklists and definitions (ready, done, security, performance,
│                                  testing, git-conventions, docker-rules)
├── workflow/
│   ├── workflow.md                stages, gates G0–G4, IDs, routing, profile and packs, status.md
│   └── handoff-contract.md        what every agent reads and writes, ad-hoc use, precedence
├── templates/                     status.md, INDEX.md, profile.md, project/* and lessons/* seeds
├── work/                          one folder per change + INDEX.md; local, git-ignored
└── lessons/                       lessons-learned.md, rules-changelog.md
```

## Use

1. Once per project: install the template (`scripts/ai-template.sh install <repo>` from the template repository), then select `project-setup` and say `Set up this project`. Answer its rounds and approve the profile (G0).
2. Select the `orchestrator` agent and describe the change, or name a ticket.
3. It creates `.ai/work/WI-NNN-slug/`, runs the specialists, and stops at four human gates: story approved (G1), tech spec approved (G2), plan approved (G3), merge approved (G4). The refiners' questions come to you with proposed answers; nothing counts as answered until you say so. After G1 and G2 the approved story and spec are posted as comments on the ticket. Later, `git` opens the pull request, `pr-reviewer` checks it against the ticket or task, and `release` runs it in your local Docker.
4. To resume later (new chat, new day): `continue WI-NNN`. All state is in files.
5. You can also run a single specialist directly, for example `plan-reviewer` on `WI-003`; it reads and updates the same `status.md`. `git`, `pr-reviewer`, `release`, `docker` and `implementer-guardrails` also work without a work item (`commit my changes`, `review PR 12`, `deploy PR 12`, `list my containers`, `run the guardrails on my working tree`).

## Design notes

- **Files are the shared memory.** Subagents run in separate contexts and do not see the chat.
- **One owner per file.** Each agent lists what it may edit; reviewers only write their report.
- **Rules live in one place.** Stack and practice rules are packs: the source in `.ai/catalog/`, the project's instantiated copy in `.github/instructions/` or `.github/skills/`. Generic checklists are in `.ai/rules/`. Agents link to them; they do not copy them.
- **Only the rules a ticket needs.** The profile says which packs a project uses and which folders they apply to; the tech-refiner maps a work item to packs and the planner tags each step, so the implementer and the code-reviewer read only those packs. Rules such as "document the endpoint in OpenAPI" or "version the API" come from the packs, not from the ticket.
- **Template and project are separate.** Template-owned files (agents, workflow, rules, templates, connectors, catalog) are overwritten by `scripts/ai-template.sh update`; project-owned files (`.ai/project/`, the generated packs, lessons) are never touched. A project changes its rules through `project-setup` (amend), not by editing template files.
- **G0 before any work item.** The orchestrator starts no work item until the profile is approved, and delegates no stage while it is being amended. Ad-hoc agent use (git, docker, guardrails on the working tree) works without a profile.
- **Two refiners, two gates.** The `story-refiner` settles *what* (outcome, acceptance criteria, edge cases, dependency owners, AI guardrails); the `tech-refiner` settles the technical requirements (API contract, NFRs, technical dependencies) before any plan. Agents propose answers but never accept their own proposals.
- **Trackers are pluggable.** Agents never hard-code a ticket tool: they follow the active connector in `.ai/connectors/`. Add one file per tracker (Jira, Azure Boards, …) from the skeleton there.
- **Guardrails wrap the implementer.** `implementer-guardrails` runs the build packs' checks (build, static analysis, format, dependency audit, unit tests, skipped tests, bypasses) before and after every implementation round. The implementer cannot start on a red baseline, and its work cannot reach code review until the post run passes. The guardrail changes nothing and never re-runs a failing test. It records a fingerprint of the exact code it checked, which the implementer and the code-reviewer compare with the current code. The checks are in `rules/testing-strategy.md` ("Guardrail checks"); the commands come from the active build packs.
- **Self-improvement is audited.** The retrospective agent edits project facts and local packs, sends profile changes to `project-setup` as amend requests, lists changes to template-owned files as template proposals (it edits them only in the template repository, `role: source`), logs each change in `lessons/rules-changelog.md`, and must ask before loosening security rules, pack rules, gates, tool access, or the Hard stops in `git-conventions.md` and `docker-rules.md`.
- **Tool lists are not a sandbox.** Reviewers have `edit` only to write their report; the instruction not to touch source is a convention. Check `git diff` after review stages.
- **Hard stops are instructions, not enforcement.** `git`, `release` and `docker` can run shell commands. Their Hard stops make them refuse risky operations, but the real guard is you: approve each `git push`, `gh pr merge` and Docker removal in the terminal prompt rather than auto-approving them.
- **Work items stay local.** `.ai/work/*` is git-ignored, so the audit trail is on your machine only. The pull request body carries the story summary and acceptance criteria, because reviewers cannot see the work item.
- **One agent commits.** Only `git` stages, commits, pushes and merges; it stages explicit paths, never `git add -A`.
