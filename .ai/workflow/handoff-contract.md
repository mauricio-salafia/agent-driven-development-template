# Handoff contract (all specialist agents)

Every specialist agent follows this file. Read your own rows of the Routing table in `.ai/workflow/workflow.md`; read the rest of `workflow.md` only when you need it.

## In a work item

1. **Read** `status.md` first, then your inputs. If `current_stage` is not yours and the user did not explicitly tell you to run out of order, stop and report.
2. **Profile.** Read the front matter of `.ai/project/profile.md`. If `status` is not `approved`, stop and report: no work item stage runs before G0. Load only the packs your stage needs (see "Packs per work item" in `workflow.md`), from the output paths in the profile's Active packs table. Never load the whole catalog or every instantiated pack.
3. **Start**: set your board row to `in-progress`, `state: in-progress`, add a History row.
4. **Work** only within the files you own (listed in your agent file). Report anything else that needs changing instead of changing it.
5. **Write** your artifact. First lines of every artifact: `Work item`, `Agent`, `Date`, `Inputs`, `Verdict` (when applicable). `Inputs` names the packs you loaded.
6. **Finish**: update your board row (state, verdict), set `current_stage`, `state`, `next_agent` according to Routing, add a History row, update `updated`.
7. **Lessons**: end your artifact with a `## Lessons` section (surprises, repeated mistakes, rule or pack gaps). Do not edit rules or packs yourself; the retrospective agent does.
8. **Return** at most 10 lines to the caller: verdict, artifact path, the IDs of open questions that block progress (the orchestrator reads them from the artifact), next agent.

## Questions as a subagent

When running as a subagent you cannot talk to the user: put questions in the artifact under `Open questions`, each with an ID, why it matters and a proposed answer, and return them. A proposed answer is not a decision until the user confirms it (see "Questions and answers" in `workflow.md`).

## Ad-hoc use

`git`, `pr-reviewer`, `release`, `docker` and `implementer-guardrails` also work without a work item (for example "review PR 12", "deploy PR 12", "list my containers", "rebase my branch", "run the guardrails on my working tree"). Then there is no `status.md`: skip steps 1, 3 and 6, write no artifact, and return the report in your reply. Ad-hoc use does not need an approved profile; use the profile's commands and settings when they exist and say which you used.

Only `git` commits, pushes, rewrites history, or creates, updates and merges pull requests. Only `docker` and `release` operate Docker. Their rules, with the hard stops, are in `.ai/rules/git-conventions.md` and `.ai/rules/docker-rules.md`. Only `project-setup` writes `.ai/project/profile.md`, `.github/skills/**` and the generated `.github/instructions/*.instructions.md`.

## Precedence when rules conflict

1. Explicit user instruction in the current chat (recorded in `01-request.md`)
2. `.ai/rules/security-checklist.md`
3. Approved story, then approved tech spec, then approved plan
4. The approved project profile (`.ai/project/profile.md`) and the packs instantiated from it (`.github/instructions/*.instructions.md`, `.github/skills/*/SKILL.md`)
5. Other `.ai/rules/*` and `.ai/project/*`
6. Agent defaults

A conflict between any two of these is a finding for the plan-reviewer or code-reviewer, not something to resolve silently. A conflict with the profile is also a profile gap (`PG-nn`).
