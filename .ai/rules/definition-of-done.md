# Definition of Done (orchestrator, documenter, git)

## Ready for PR (checked by the documenter)

1. Every acceptance criterion, and every non-functional requirement with a target, maps to at least one passing unit, component or integration test, end-to-end scenario or recorded verification (traceability matrices in `09-tests.md` / `10-e2e.md`).
2. The latest guardrails post run in `06-guardrails.md` passed every check in "Guardrail checks" of `.ai/rules/testing-strategy.md` for the active build packs (build, static analysis, format, dependency audit, unit and component tests, no new skipped tests, no bypasses). All tests pass (`09-tests.md`, `10-e2e.md`).
3. The last code review is APPROVED with no open Blocker or Major finding.
4. No code changed after the last APPROVED review without a delta review.
5. No secrets, debug output or commented-out code committed.
6. Docs, usage examples and `CHANGELOG.md` are updated; breaking changes have migration notes.
7. The new public contract matches the approved tech spec and is documented as the tagged packs require (for example XML doc comments, JSDoc, OpenAPI descriptions).

## Ready to merge (checked by the orchestrator at G4 and by `git` before merging)

8. A pull request exists, targets the base branch, and its title and body follow `.ai/rules/git-conventions.md`.
9. The latest `13-pr-review.md` is APPROVED for the PR head, with no open Blocker or Major finding.
10. The latest `14-release.md` is PASS for the PR head, or the user skipped the release stage (logged in History).
11. Required CI checks are green (or the PR has none, and the report says so).
12. The retrospective ran and its changes are logged in `.ai/lessons/rules-changelog.md`.
13. The user approved the merge (G4, `approvals.merge`).

Commits made after the review or the release that touch only process files (see `.ai/workflow/workflow.md`) do not invalidate items 9 and 10.

After the merge, `status.md` shows `current_stage: done` and `INDEX.md` is updated.
