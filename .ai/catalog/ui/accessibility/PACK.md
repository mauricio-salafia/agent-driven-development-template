---
name: accessibility
title: Accessibility
area: ui
version: 1.0.0
target: skill
description: "WCAG-based rules for accessible names, keyboard and focus, contrast, reflow, forms, status messages and motion, with axe-core and manual verification. Use when writing stories, specs, code or tests for any user interface, and when reviewing them."
requires: []
conflicts: []
stages: [story, tech-spec, plan, implement, code-review, tests, e2e]
detect: ["@axe-core/playwright", "Deque.AxeCore.Playwright", "axe-core", "eslint-plugin-jsx-a11y"]
---

# Accessibility

What every user interface must meet, with success criteria (SC) from WCAG 2.2. Widget patterns are in `ui-headless-components`; interaction design is in `ux-design`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `wcag_level` | Which conformance target? | 2.2-aa / 2.1-aa / 2.2-aaa | 2.2-aa (current W3C Recommendation, includes 2.1 AA) |
| `axe_fail_on` | Which axe results fail a test? | any / serious-critical | any (no known violation ships) |
| `platform` | Which UI platform? | web / wpf / winui / maui | web (most common; enables axe checks) |

## Rules

- Use native semantic elements first; add ARIA only as an APG pattern prescribes.
- Give every control, image and region an accessible name (1.1.1, 4.1.2); the name contains the visible label (2.5.3). Decorative images get `alt=""`.
- Make everything keyboard operable (2.1.1) with no trap (2.1.2); focus order follows reading order (2.4.3); add a skip link (2.4.1).
- Keep focus visible (2.4.7) and never fully hidden by sticky headers, footers or banners (2.4.11).
- Make targets at least 24×24 CSS px or spaced apart (2.5.8); give every drag a single-pointer alternative (2.5.7).
- Contrast: text 4.5:1, large text 3:1 (1.4.3); control boundaries, focus indicators and meaningful graphics 3:1 (1.4.11). Never use color alone (1.4.1).
- Reflow at 320 CSS px without two-way scrolling (1.4.10); allow text spacing of line 1.5, paragraph 2, letter 0.12, word 0.16 × font size (1.4.12).
- Content shown on hover or focus is dismissible with `Escape`, hoverable and persistent (1.4.13).
- Announce status messages without moving focus (4.1.3): `role="status"` for results, `role="alert"` for errors; the live region exists before its text changes.
- Label every field and give instructions (3.3.2); name errors in text (3.3.1) with a fix (3.3.3); set `autocomplete` on personal-data fields (1.3.5).
- (wcag_level!=2.1-aa) Do not ask again for data given earlier in the same process (3.3.7). Allow paste and password managers; no cognitive test without an alternative (3.3.8).
- Honour `prefers-reduced-motion`; nothing flashes more than 3 times a second (2.3.1); moving content over 5 s can be paused (2.2.2).
- Give each page a `title` (2.4.2), `lang` (3.1.1), landmarks and ordered headings.
- Modal dialogs move focus inside, keep it there, close on `Escape` and return focus to the trigger.
- (wcag_level=2.2-aaa) Meet the AAA extras: contrast 7:1 (1.4.6), targets 44×44 CSS px (2.5.5), focus fully visible (2.4.12), focus appearance (2.4.13), no object or personal-content recognition in login (3.3.9).
- (platform=wpf) Set `AutomationProperties.Name`, `LabeledBy` and `HelpText`; respect `SystemParameters.HighContrast`.
- (platform=winui) Set `AutomationProperties.Name` and `HeadingLevel`; use theme resources.
- (platform=maui) Set `SemanticProperties.Description`, `Hint` and `HeadingLevel`; announce with `SemanticScreenReader.Announce`.

## Spec inputs

- Per new widget or screen: keyboard contract, focus order, names of icon-only controls, announcement text.

## Review checklist

- [ ] Interactive elements are native or follow an APG pattern.
- [ ] Every control and image has an accessible name.
- [ ] No positive `tabindex`; focus styles are not removed.
- [ ] Color is not the only signal; contrast ratios are met.
- [ ] Status and error messages use a live region.
- [ ] Fields have labels and `autocomplete`.

## Verification

- (platform=web) Scan each page state with axe in Playwright: `new AxeBuilder({ page }).withTags(tags).analyze()` (`@axe-core/playwright`) or `page.RunAxe(options)` (`Deque.AxeCore.Playwright`).
- (wcag_level=2.1-aa) Tags: `wcag2a`, `wcag2aa`, `wcag21a`, `wcag21aa`.
- (wcag_level!=2.1-aa) Tags: `wcag2a`, `wcag2aa`, `wcag21a`, `wcag21aa`, `wcag22aa`.
- (wcag_level=2.2-aaa) Also add `wcag2aaa`.
- (axe_fail_on=any) Fail on any violation.
- (axe_fail_on=serious-critical) Fail on `serious` or `critical` impact; report the rest.
- (platform!=web) Check changed views with Accessibility Insights for Windows (WPF, WinUI) or TalkBack and VoiceOver (MAUI).
- Automated tools find only part of the issues: test new screens by keyboard only, with a screen reader, at 400% zoom and in high contrast.
