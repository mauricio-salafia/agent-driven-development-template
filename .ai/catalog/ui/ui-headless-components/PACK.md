---
name: ui-headless-components
title: Headless components
area: ui
version: 1.0.0
target: skill
description: "Framework-agnostic rules for behaviour-only (unstyled) components that implement WAI-ARIA patterns, keyboard support and focus management. Use when designing, building or reviewing a headless component library or a new interactive widget without built-in styles."
requires: [accessibility]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["react-aria", "@radix-ui/", "@headlessui/", "reka-ui", "@base-ui/react", "@angular/aria"]
---

# Headless components

How unstyled, behaviour-only components expose state, ARIA, keyboard and focus behaviour. General accessibility rules are in `accessibility`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `api_style` | How do consumers compose a component? | compound / hooks / render-props / slots | compound (one part per element, markup stays composable) |
| `base_library` | Which headless library do components build on? | none / a library name (for example React Aria, Radix UI, Reka UI, Angular Aria) | a maintained library for your framework (keyboard and ARIA already tested) |

## Rules

- Use a native element (`button`, `a`, `input`, `select`, `dialog`, `details`) when it meets the need; build a headless widget only when it does not.
- Implement one WAI-ARIA Authoring Practices (APG) pattern per widget: all its roles, states, properties and keyboard interactions. Name the pattern in the component docs.
- Document a keyboard contract table (key, action) for every widget and keep it equal to the APG pattern.
- (base_library!=none) Build on `{{base_library}}` primitives; do not re-implement keyboard, focus or ARIA logic the library already provides.
- Ship no styles or class names. Expose state for styling as `data-*` attributes (`data-state="open"`, `data-disabled`, `data-highlighted`).
- Expose every state (open, selected, highlighted, disabled) and every ARIA attribute through the component API, so consumers never compute ARIA themselves.
- Support controlled and uncontrolled use with paired props (`value`/`defaultValue` + `onValueChange`, `open`/`defaultOpen` + `onOpenChange`). Never switch mode after mount.
- Split each widget into parts that render one element each (Root, Trigger, Content, Item). Let consumers replace the element while keeping ARIA, refs and handlers by merging them.
- (api_style=compound) Share state through framework context; a part used outside its Root throws an error that names the Root.
- (api_style=hooks) Return prop getters (`getTriggerProps(userProps)`) that merge user props and chain user handlers before internal ones.
- (api_style=render-props) Pass state and prop objects to the render function; the consumer spreads the props onto its element.
- (api_style=slots) Expose state and attributes as scoped slot props that the consumer binds to its element.
- Give composite widgets one tab stop: use roving `tabindex` or `aria-activedescendant`.
- Move focus into modal content on open, trap it while open, and return it to the trigger on close. `Escape` closes overlays. Never move focus on hover.
- Generate IDs with the framework's SSR-safe ID API (`useId` in React and Vue); never `Math.random()` or module counters. Accept consumer-supplied IDs.
- Link parts with `aria-controls`, `aria-labelledby`, `aria-describedby` and `aria-expanded`.
- Flip horizontal arrow-key direction when `dir="rtl"`.
- Handle pointer events, not only mouse events; no behaviour available on hover only.
- Remove document-level listeners and observers when the component unmounts.

## Spec inputs

- Per widget: the APG pattern, parts, keyboard contract, controlled props and events, exposed `data-*` attributes.

## Review checklist

- [ ] The widget follows a named APG pattern and its keyboard contract is documented.
- [ ] No styles or class names ship with the component.
- [ ] Controlled and uncontrolled modes both work.
- [ ] Consumer props, refs and handlers are merged, not overwritten.
- [ ] IDs are SSR-safe and overridable.
- [ ] Focus returns to the trigger when an overlay closes.

## Verification

- One test per keyboard contract row, plus tests for controlled and uncontrolled modes.
- An axe-core scan of each rendered example (see `accessibility`).
- A server-render plus hydration test with no ID mismatch.
