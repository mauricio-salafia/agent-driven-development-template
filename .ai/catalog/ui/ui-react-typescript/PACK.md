---
name: ui-react-typescript
title: React with TypeScript
area: ui
version: 1.0.0
target: instructions
applyTo: "**/*.tsx"
description: "Component, hook, effect, state and security rules for React function components written in TypeScript. Use when writing or reviewing .tsx files."
requires: [typescript-conventions]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["**/*.tsx", "react", "react-dom", "@types/react", "eslint-plugin-react-hooks"]
---

# React with TypeScript

How React components, hooks and state are written. Generic TypeScript rules are in `typescript-conventions`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `app_framework` | Which app framework? | vite-spa / nextjs / other | vite-spa (client-rendered apps; pick nextjs for server rendering) |
| `server_state` | How is server data fetched and cached? | tanstack-query / rtk-query / none | tanstack-query (caching, deduplication, retries) |
| `client_state` | How is shared client state held? | usestate-context / zustand / redux-toolkit | usestate-context (no dependency until context re-renders hurt) |
| `styling` | How are components styled? | css-modules / tailwind / css-in-js / design-system | css-modules (scoped, no runtime cost) |

## Rules

- Write function components only; type props with a named `<Component>Props` type and `children` as `React.ReactNode`.
- Pass `ref` as a regular prop; do not add `forwardRef` in new code (React 19+).
- Call hooks only at the top level of components and `use<Name>` custom hooks: never in conditions, loops or after an early return.
- Never suppress `react-hooks/exhaustive-deps`; fix the dependency list or move the logic.
- Compute derived values during render and handle user actions in event handlers. Use effects only to sync with external systems.
- Effects that subscribe, start timers or fetch return a cleanup (unsubscribe, `clearTimeout`, `AbortController.abort()`).
- Never mutate state or props; set new objects and arrays. Do not store values that can be derived.
- Keys are stable IDs from the data; never the index for lists that reorder, insert or delete, never `Math.random()`.
- Inputs are controlled (`value` + `onChange`) unless a form library owns them; never switch from uncontrolled to controlled.
- Wrap each route and independent widget in an error boundary (a class component or `react-error-boundary`) with a retry fallback.
- Add `memo`, `useMemo` or `useCallback` only after the Profiler shows a gain.
- Never pass untrusted content to `dangerouslySetInnerHTML`; sanitize required HTML with DOMPurify. Allow only `http:`/`https:` URLs from user data in `href` and `src`.
- Use `<button>` for actions and `<a href>` for navigation; no click handlers on `div` or `span` (see `accessibility`).
- (server_state=tanstack-query) Read server data with `useQuery`/`useMutation`; query keys are arrays holding every input; invalidate affected keys after a mutation. Never copy query data into `useState`.
- (server_state=rtk-query) Define endpoints with `createApi`, use the generated hooks, invalidate with `providesTags`/`invalidatesTags`.
- (server_state=none) Fetch in an effect with an `AbortController` cleanup; render loading and error states.
- (client_state=usestate-context) Split contexts by update frequency and keep each provider `value` stable.
- (client_state=zustand) Select narrow slices (`useStore((s) => s.count)`); wrap multi-field selectors in `useShallow`.
- (client_state=redux-toolkit) Write reducers with `createSlice`; use typed hooks from `useSelector.withTypes<RootState>()` and `useDispatch.withTypes<AppDispatch>()`.
- (app_framework=nextjs) Keep Server Components by default; put `'use client'` on the smallest interactive leaf. Import `server-only` in modules that hold secrets. Validate input and check authorization inside every Server Action.
- (styling=tailwind) Write complete class names; never build them by concatenation (`bg-${color}-500`).

## Review checklist

- [ ] No conditional hooks; no suppressed `exhaustive-deps`.
- [ ] Every subscribing or fetching effect has a cleanup.
- [ ] No derived state in `useState` or effects.
- [ ] List keys are stable IDs.
- [ ] No untrusted `dangerouslySetInnerHTML`; user URLs are scheme-checked.
- [ ] New memoization is backed by a measurement.

## Verification

- ESLint with `eslint-plugin-react-hooks` recommended config; `tsc --noEmit` with `strict`.
- Component tests with Vitest and Testing Library (see `vitest-testing-library`); flows with Playwright (see `playwright-ts`).
- React DevTools Profiler for performance changes (optional).
