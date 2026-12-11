---
name: ui-vue
title: Vue single-file components
area: ui
version: 1.0.0
target: instructions
applyTo: "**/*.vue"
description: "Composition API, typing, reactivity, rendering and security rules for Vue 3 single-file components in TypeScript. Use when writing or reviewing .vue files."
requires: [typescript-conventions]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["**/*.vue", "vue", "vue-router", "pinia", "nuxt"]
---

# Vue single-file components

How Vue 3 components, composables and shared state are written. Generic TypeScript rules are in `typescript-conventions`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `state` | How is shared state held? | pinia / composables | pinia (devtools, SSR-safe stores, clear ownership) |
| `framework` | What hosts the app? | vite-spa / nuxt | vite-spa (client-rendered apps; pick nuxt for server rendering) |

## Rules

- Write every component as `<script setup lang="ts">` with the Composition API; no Options API in new code.
- Name components in multi-word PascalCase (`OrderList.vue`).
- Declare props with type-based `defineProps<{ … }>()` and set defaults with props destructure (3.5+) or `withDefaults`. Never mutate props.
- Declare events with typed `defineEmits<{ select: [id: string] }>()`; use `defineModel<T>()` for `v-model` (3.4+).
- Every `v-for` has a `:key` bound to a stable ID. Never put `v-if` on the same element as `v-for`; filter in a `computed`.
- Use `computed` for derived values, without side effects. Use `watch` or `watchEffect` only for side effects, never to copy one ref into another.
- Hold state in `ref`; use `reactive` only for objects that are never reassigned, and never destructure it without `toRefs`. Use `shallowRef` for large data replaced as a whole.
- Remove listeners, timers and subscriptions in `onUnmounted`; clean up watchers with `onWatcherCleanup` (3.5+).
- Get template refs with `useTemplateRef()` and label/ARIA IDs with `useId()` (3.5+).
- Never bind untrusted content with `v-html`; sanitize required HTML with DOMPurify. Allow only `http:`/`https:` URLs from user data in `:href` and `:src`.
- Put reusable stateful logic in `use<Name>` composables that return refs; call them synchronously in `setup`.
- Style with `<style scoped>` or CSS modules; no global selectors in components.
- (state=pinia) Write setup stores with `defineStore('<id>', () => { … })`, one per domain; destructure state and getters with `storeToRefs`.
- (state=composables) Share state through composables with a single owner; expose `readonly()` state and change it only through functions.
- (framework=vite-spa) Lazy-load route components with `component: () => import('./views/<Name>.vue')`.
- (framework=nuxt) Fetch in components with `useFetch` or `useAsyncData`, not bare `$fetch` (it runs twice). Share state with `useState`; never declare `ref()` at module level (it leaks across requests). Keep secrets in non-public `runtimeConfig`.

## Review checklist

- [ ] Components use `<script setup lang="ts">` with typed props and emits.
- [ ] Props are never mutated.
- [ ] Every `v-for` has a stable `:key` and no `v-if` on the same element.
- [ ] No watcher that only copies state.
- [ ] No `v-html` with untrusted content.
- [ ] Listeners and timers are removed on unmount.

## Verification

- `vue-tsc --noEmit` passes.
- ESLint with `eslint-plugin-vue` `flat/recommended`.
- Component tests with Vitest and Vue Test Utils or Testing Library (see `vitest-testing-library`); flows with Playwright (see `playwright-ts`).
