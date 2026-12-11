# Definition of Ready (story-refiner, tech-refiner, plan-reviewer)

Two checklists, one per gate. Each item is checked as **pass**, **fail** or **n/a: reason** in the artifact. Only items marked *(warning)* may fail without blocking; the orchestrator shows them at the gate.

## Story ready (`02-story.md`, story-refiner, gate G1)

1. **Clear outcome.** The story states the exact behaviour change or user outcome (today → after), not a bare title or summary. A ticket with only a title is NEEDS_INPUT. When a ticket exists, its body and every comment were read.
2. **One behaviour per work item.** Independent behaviours are split into separate work items (proposed as a question and accepted by the user). Each story is *As a / I want / so that* and small enough to build, test and review in about 1–2 days.
3. **Scope.** In scope and out of scope are explicit.
4. **Testable acceptance criteria.** Every criterion is Given/When/Then, numbered (`S1-AC1`), uses concrete values (no "fast", "nice", "appropriate", "etc."), and can be verified by a test without interpretation.
5. **Coverage.** Each category is covered by criteria or marked n/a with a reason: permissions and roles; state transitions; error states and recovery; validation and messy input (whitespace, casing, unicode, very long, pasted, invalid format); repeat and edge actions (double submit, re-opening a saved item or view, refresh/back, concurrent change); boundaries (empty, one, maximum, overflow); UI states (default, hover, focus, disabled, loading, error, empty); accessibility at the profile's baseline (keyboard, roles and labels, focus, announcements). UI categories are n/a for a work item without a user interface.
6. **Security.** Security-relevant inputs or data are called out (user-provided HTML or URLs, auth, storage, personal data).
7. **Zero open questions.** Every `SQ-nn` question was answered by the user (one by one or by an explicit bulk accept), is recorded under Decisions with who and when, and is written into the criteria or scope. A proposed answer is not a decision until the user confirms it.
8. **Dependencies have owners.** Every API change, schema or permission update, shared contract, other work item or external team the story needs is listed as `DEP-nn` with a named owner from `.ai/project/owners.md`. An unknown owner is an open question.
9. *(warning)* Every `DEP-nn` has a tracking link (ticket, PR or document).
10. **AI guardrails** (only when the story builds AI behaviour; otherwise n/a): an evaluation set with standard, edge-case and adversarial or out-of-scope inputs and the expected behaviour of each; quality and hallucination thresholds with how they are measured; the fallback when confidence is low. Every value comes from the user; there are no defaults.
11. **Assumptions** are explicit, each with its source (`path:line`, ticket comment URL or decision ID).

## Tech spec ready (`03-tech-spec.md`, tech-refiner, gate G2)

1. **Approved story.** `approvals.story` is approved and the story has not changed since.
2. **Traceability.** Every acceptance criterion maps to at least one technical requirement (`TR-nn`), and every `TR-nn` traces to a criterion or an NFR. No orphans in either direction.
3. **No contradictions.** Story, architecture, the project profile and its packs, rules, existing code, the project's design system and the spec itself agree. Each contradiction found is resolved by a recorded decision, or sent back to the story as a story finding (`SF-nn`).
4. **Profile mapping.** Every area the work item touches maps to active packs of `.ai/project/profile.md`, and no profile gap (`PG-nn`) is open.
5. **Public contract** is complete: every surface the work item adds or changes is described with every field the mapped packs' `## Spec inputs` ask for. The compatibility impact (SemVer major, minor, patch, or API version) and every breaking change are stated.
6. **Non-functional requirements.** All ten categories are present (accessibility, performance, security, compatibility, design fidelity, backward compatibility, reliability, internationalisation, observability, testability), each with a measurable target and a verification method, or n/a with a reason. Targets do not fall below the profile's Baselines.
7. **Technical dependencies.** Every package (exact version), runtime version, design-system asset, platform or browser API, internal module, other service and its contract, schema change and tool or CI change is listed as `TD-nn` with a named owner from `.ai/project/owners.md` and a status (available, to add, blocked).
8. *(warning)* Every `TD-nn` has a tracking link (ticket, PR, release notes or document).
9. **Runtime version settled.** When an active build pack asks for the runtime or framework version per work item, the user chose it, and the proposal and its source follow the pack. Otherwise n/a: the pack's fixed version applies.
10. **Feasibility evidence.** Every existing file, type, package or API the spec relies on is verified: `path:line` in this repository, or an official source URL.
11. **Zero open questions.** Every `TQ-nn` is answered by the user and recorded under Decisions with who and when.
12. **Constraints and assumptions** are explicit, each with its source.
