<!-- ai-template:begin (managed by scripts/ai-template.sh; edits here are overwritten on update) -->
## Where things live

| What | Where |
|------|-------|
| Project profile: stacks, active rule packs, commands, baselines, delivery | `.ai/project/profile.md` (written by `project-setup`, approved at G0) |
| Project facts, architecture, owners | `.ai/project/overview.md`, `architecture.md`, `owners.md` |
| Rule packs in use (loaded per work item or by file type) | `.github/skills/*/SKILL.md`, `.github/instructions/*.instructions.md` |
| Catalog of available packs | `.ai/catalog/` |
| Generic checklists and process rules | `.ai/rules/` |
| Workflow, status model, gates | `.ai/workflow/workflow.md`, `.ai/workflow/handoff-contract.md` |
| One folder per change (local, git-ignored) | `.ai/work/WI-NNN-slug/` (index: `.ai/work/INDEX.md`) |
| What we learned | `.ai/lessons/` |
| Specialist agents | `.github/agents/` |
| Git and Docker safety rules | `.ai/rules/git-conventions.md`, `.ai/rules/docker-rules.md` (**Hard stops**) |
| Ticket tracker connectors | `.ai/connectors/` (the active one is in the profile's Delivery table) |

## How changes are made

Run `project-setup` once per project before the first work item; it asks which rules apply and writes the profile (gate G0). Features, behaviour changes and bug fixes then go through the `orchestrator` agent, which runs the specialists in order: story-refiner (functional story), tech-refiner (technical spec and the rule packs it needs), planner, plan-reviewer, implementer-guardrails (builds and runs the tests before and after every implementation round; a failure blocks the implementer), implementer, code-reviewer, test-writer, e2e-tester, documenter, git (commits, pushes and opens the pull request), pr-reviewer, release (deploys the PR to local Docker), retrospective, and git again (merges, only after your approval).

`git` and `docker` also work on their own for version-control and Docker tasks. Trivial edits (typos, comments, formatting) and questions do not need a work item.

## Always

- When working on a work item, read its `status.md` before acting and update it when you finish.
- Load only the rule packs the work item's plan tags, plus the instructions that apply automatically to the files you touch.
- Stay within the files your agent role owns; report anything else instead of changing it.
- Never commit secrets. Never skip, delete or weaken a failing test to get green.
- Build and test with the commands in the profile's Commands table before saying work is complete, and report what you actually ran.
- Subagents cannot see the chat: everything they need must be in the work item folder.
- Agents other than `git` do not commit, push, rewrite history, or create, update or merge pull requests. Agents other than `docker` and `release` do not operate Docker. Hand off to them instead.
- Never force-push, commit to the default branch, merge a pull request, or delete or prune Docker resources you did not create unless the user explicitly asked in the current chat.
<!-- ai-template:end -->
