---
status: draft
revision: 0
approved:
template_version:
updated: YYYY-MM-DD
---

# Project profile

> Written by the `project-setup` agent and approved by the user at G0. Every agent reads it; only `project-setup` changes it (modes `init`, `amend`, `upgrade`). `status`: `draft` (never approved), `amending` (a change is waiting for G0) or `approved`. `revision` goes up by one at every approval. `approved`: `YYYY-MM-DD by <name>`.

## Summary

<!-- What the project is, who uses it, what it delivers (library, web app, API, desktop app, worker, …), and the repository layout, in at most five lines. Details: overview.md and architecture.md. -->

## Stacks

| Area | Choice | Version | Evidence |
|------|--------|---------|----------|
| Language and runtime | | | |
| UI | | | |
| API | | | |
| Architecture style | | | |
| Data access | | | |
| Databases | | | |
| Migrations | | | |
| Messaging | | | |
| Unit and component tests | | | |
| End-to-end tests | | | |
| Build and packages | | | |
| CI | | | |
| Hosting | | | |

<!-- Evidence: a path (and line) that proves the choice, `user` when the user stated it, or `planned` for a new project. Use `none` for an area the project does not have. -->

## Decisions

| ID | Decision | Why | Evidence or source | By | Date |
|----|----------|-----|--------------------|----|------|

<!-- PD-nn: every answer to a setup question that differs from the pack default, every resolved conflict, every project adaptation of a pack. IDs are never reused. -->

## Active packs

| Pack | Area | Version | Target | Output | Options | Adaptations |
|------|------|---------|--------|--------|---------|-------------|

<!-- Version: the catalog version the output was generated from (`local` for project-<topic> packs). Output: .github/instructions/<pack>.instructions.md or .github/skills/<pack>/SKILL.md. Options: key=value for every setup question. Adaptations: the PD-nn IDs added to the output. -->

## Area map

| Paths | Packs |
|-------|-------|

<!-- Path globs (as in applyTo) → the packs a change there needs. The tech-refiner maps work items with it, and the code-reviewer flags changed files whose packs were not tagged in the plan. -->

## Commands

| Purpose | Command | Source |
|---------|---------|--------|
| Build | | |
| Format check | | |
| Unit and component tests | | |
| End-to-end tests | | |
| Install end-to-end browsers | | |
| Start the app locally (base URL) | | |

<!-- The guardrail checks come from the build packs; this table is what humans and the other agents run. Source: build pack, package.json script, README, user. -->

## Baselines

| Item | Value |
|------|-------|
| Accessibility | WCAG 2.2 AA |
| Browsers or platforms | |
| Render modes or hosting models | |
| Supported runtime versions | |
| Locales and text direction | |
| Performance budgets | |
| Design system | |

## Delivery

| Item | Value |
|------|-------|
| Ticket connector | `.ai/connectors/<name>.md` or `none` |
| Default branch | |
| Dockerfile and build context | |
| Image repository | |
| Container name prefix | |
| Label namespace | |
| Container port | |
| Health path | |

<!-- The docker and release agents read the Docker rows; .ai/rules/docker-rules.md refers to them as <dockerfile>, <context>, <image-repo>, <container-prefix>, <label-ns>, <container-port> and <health-path>. Write the Dockerfile and context as paths relative to the repository root, for example `deploy/docker/Dockerfile`, `.`. Use `none` for all Docker rows when the project has no local Docker deployment. -->

## Tech debt

| ID | Rule (pack) | Where | Impact | Fix |
|----|-------------|-------|--------|-----|

<!-- DEBT-nn: existing code that breaks an active rule. Rules apply to new and changed code; debt is fixed only through its own work item (Fix: a PW-nn or WI-NNN). -->

## Proposed work items

| ID | Title | Why | Status |
|----|-------|-----|--------|

<!-- PW-nn: enforcement (analyzers, lint rules, CI gates, architecture tests) and scaffolding (test projects, end-to-end setup, Dockerfile) that project-setup recommends. Status: proposed, accepted (→ WI-NNN), declined. project-setup never implements them. -->

## Open TODOs

| ID | Question | Blocks | Owner |
|----|----------|--------|-------|

<!-- TODO-nn: questions the user chose to answer later. A TODO that blocks a work item turns into a PG-nn in its tech spec. -->

## History

| Revision | Date | Mode | Change | Approved by |
|----------|------|------|--------|-------------|
