---
name: ux-design
title: UX design rules
area: ui
version: 1.0.0
target: skill
description: "Interaction rules for UI states, forms, feedback, destructive actions, responsive layout, perceived performance, theming, navigation and RTL. Use when writing stories, specs or code for new or changed screens, and when reviewing them."
requires: []
conflicts: []
stages: [story, tech-spec, plan, implement, code-review, e2e]
detect: []
---

# UX design rules

What every screen must handle and how it responds to users. Checks are in `accessibility`; formatting of dates and numbers is in `localization`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `design_system` | Which design system do screens use? | none / a design-system name | the organization's system if one exists (consistent tokens and patterns) |
| `theme_modes` | Which themes are supported? | light / light-dark / light-dark-high-contrast | light-dark (follows the OS preference) |
| `spinner_delay_ms` | Delay before a loading indicator appears (ms) | a number | 300 (no flash on fast responses, well under the 1 s flow limit) |
| `destructive_pattern` | How are destructive actions protected? | confirm / undo / both | both (undo when reversible, confirm when not) |
| `rtl_support` | Support right-to-left languages? | yes / no | no (unless an RTL locale is planned) |
| `breakpoints` | Layout breakpoints | the design system's / a px list | 640, 768, 1024, 1280 px (common device widths) |

## Rules

- (design_system!=none) Use `{{design_system}}` components and tokens; add a custom component only when none fits.
- Design and build every state: default, hover, focus, active and disabled for controls; loading, empty, error and success for data views.
- Empty states say what is missing and offer the next action. Error states say what happened and what to do, and keep the user's input.
- Every field has a visible label (a placeholder is not a label). Mark required or optional fields in text, the same way on every form.
- Validate a field on blur or submit, not on each keystroke; after an error shows, re-validate on input.
- On a failed submit, show an error summary that links to each field, move focus to it, and show each error next to its field.
- Set the right input `type`, `inputmode` and `autocomplete`; never block paste. Autofocus only on pages whose only task is the form.
- Show field and section results inline, short-lived success as a toast, system-wide status as a banner. Errors stay until dismissed or fixed (see `user-notifications`).
- Confirm every completed action with a message or a visible change.
- (destructive_pattern!=undo) Confirm irreversible actions in a dialog that names the object and the consequence, with a verb button ("Delete invoice"), and initial focus on Cancel.
- (destructive_pattern!=confirm) Offer Undo right after reversible deletes.
- Lay out for {{breakpoints}}; content reflows at 320 CSS px with no horizontal scrolling. Touch targets are at least 24×24 CSS px; nothing works on hover only.
- Show loading indicators only after {{spinner_delay_ms}} ms. Use skeletons for content and show progress for tasks over 10 s.
- Update optimistically only when the action is reversible; on failure roll back and say so.
- Reserve space for late content (image `width`/`height`, `aspect-ratio`); keep Cumulative Layout Shift at 0.1 or less.
- Take colors, spacing and type from design tokens; no raw color values in components.
- (theme_modes!=light) Follow `prefers-color-scheme`, let users override it, and persist the choice.
- (theme_modes=light-dark-high-contrast) Ship a high-contrast theme. In every mode keep borders and focus outlines under `forced-colors: active`.
- Put shareable view state (filters, tabs, page, selection) in the URL; Back restores it. Show breadcrumbs on pages more than two levels deep; mark the current page with `aria-current="page"`.
- Use logical CSS properties (`margin-inline-start`, `inset-inline-end`), allow labels to grow 200–300%, and put no text in images.
- (rtl_support=yes) Set `dir` from the locale, mirror directional icons, and test each screen in RTL.

## Spec inputs

- Per new screen: each UI state and the exact text of every label, message, empty state, error and confirmation.
- Stories: one acceptance criterion per UI state of each new screen.

## Review checklist

- [ ] Loading, empty, error and success states exist.
- [ ] Fields have visible labels, input types and `autocomplete`.
- [ ] Destructive actions are confirmed or undoable.
- [ ] No raw colors or physical `left`/`right` properties.
- [ ] Loading indicators respect the delay; no layout shift.
- [ ] View state survives reload and Back.

## Verification

- E2E tests per state and for Back navigation (see `playwright-ts` or `playwright-dotnet`).
- Screenshots at each breakpoint, in each theme and, if enabled, in RTL (optional).
