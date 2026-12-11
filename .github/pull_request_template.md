<!--
Filled in by the git agent. Work item folders are local, so this body must stand on its own.
-->

## Summary

<!-- What changed and why, in 1–3 sentences. -->

## Ticket / task

<!-- Closes #123 | Ticket: ABC-123 | Ticket: none – <the task in words> -->

## Acceptance criteria

<!-- One line per criterion with status and evidence (test name or file). -->
- [ ] S1-AC1 – … – evidence: …

## Public contract and non-functional requirements

<!-- From the approved tech spec. Public contract added or changed (API, endpoints, events, schema, UI), compatibility impact (SemVer major / minor / patch or API version) and breaking changes, and one line per NFR with a target: status and evidence. Or "No public contract change" / "n/a". -->
- Compatibility impact: …
- [ ] NFR-01 – … – evidence: …

## Changes

- …

## How it was verified

- Build and test guardrails (build, static analysis, format, dependency audit, unit tests, no new skipped tests): …
- Unit / component tests: …
- End-to-end and accessibility: …
- Local Docker deployment: …
- Manual checks: …

## Risks and rollback

- …

## Checklist

- [ ] Title is a Conventional Commit subject
- [ ] Tests added or updated
- [ ] Docs and changelog updated (or not needed: …)
- [ ] No secrets, debug code or generated artifacts
- [ ] Breaking changes called out with migration steps
