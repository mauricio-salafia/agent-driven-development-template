---
name: vitest-testing-library
title: Vitest and Testing Library
area: testing
version: 1.0.0
target: instructions
applyTo: "**/*.test.ts,**/*.test.tsx"
description: "Vitest with Testing Library for front-end unit and component tests (DOM environment, queries, user-event, async waits, jest-dom matchers, network and module mocks, fake timers). Use when writing or reviewing *.test.ts or *.test.tsx files."
requires: []
conflicts: []
stages: [plan, tests, code-review]
detect: ["vitest", "@testing-library/react", "@testing-library/vue", "@testing-library/user-event", "@testing-library/jest-dom", "vitest.config.ts"]
---

# Vitest and Testing Library

How front-end code is tested with Vitest and Testing Library; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `ui_framework` | Which Testing Library package renders components? | react / vue / svelte | react (most common with Vitest) |
| `dom_environment` | Which DOM implementation do component tests use? | jsdom / happy-dom | jsdom (most complete DOM emulation) |
| `network_mocking` | How are HTTP calls faked? | msw / none | msw (fakes the network, not the client code) |

## Rules

- Set `test.environment: '{{dom_environment}}'` in `vitest.config.ts` for component tests; keep pure logic tests in the default `node` environment (per file `// @vitest-environment node`, or a separate project).
- Import the matchers once in a file listed in `test.setupFiles`: `import '@testing-library/jest-dom/vitest'`.
- Make DOM cleanup run after each test: set `test.globals: true` or call `cleanup()` from `@testing-library/{{ui_framework}}` in `afterEach` in the setup file (automatic cleanup needs a global `afterEach`).
- Render with `@testing-library/{{ui_framework}}` and query through `screen`, in this order: `getByRole` (with `name`), `getByLabelText`, `getByPlaceholderText`, `getByText`, `getByDisplayValue`, `getByAltText`, `getByTitle`, and `getByTestId` last.
- Use `getBy*` for elements that must exist, `queryBy*` only to assert absence, and `await findBy*` for elements that appear later.
- Create the user with `const user = userEvent.setup()` at the start of the test and `await` every action (`user.click`, `user.type`, `user.keyboard`). Use `fireEvent` only for events user-event does not support.
- Wait with `await screen.findBy*(...)` or `await waitFor(() => expect(...))`. Put only assertions inside `waitFor`, never actions.
- Assert with jest-dom matchers (`toBeInTheDocument`, `toBeVisible`, `toBeDisabled`, `toHaveAccessibleName`, `toHaveValue`), not by reading DOM properties.
- Test behaviour, not implementation: no assertions on component state, hooks, CSS class names or internal props, and no `container.querySelector`.
- (network_mocking=msw) Fake HTTP with MSW 3: handlers use `http` and `HttpResponse` from `msw/http`, the server comes from `setupServer` in `msw/node`. Call `server.listen({ onUnhandledFrame: 'error' })` in `beforeAll`, `server.resetHandlers()` in `afterEach`, `server.close()` in `afterAll`, and override per test with `server.use(...)`.
- (network_mocking=none) Inject the API client and pass a fake; do not replace the global `fetch`.
- Use `vi.mock` only for boundary modules that cannot be injected, and only at module top level (it is hoisted). Prefer `vi.spyOn` on an injected dependency.
- Restore spies after each test: set `restoreMocks: true` in the config or call `vi.restoreAllMocks()` in `afterEach`.
- Turn on fake timers only in tests that need them (`vi.useFakeTimers()`), restore them with `vi.useRealTimers()` in `afterEach`, and create the user with `userEvent.setup({ advanceTimers: (ms) => vi.advanceTimersByTime(ms) })`.

## Review checklist

- [ ] Queries follow the priority; `getByTestId` appears only where no role, label or text fits.
- [ ] Interactions use `userEvent.setup()` and every action is awaited.
- [ ] Async UI is awaited with `findBy*` or `waitFor`; no fixed sleeps.
- [ ] No assertions on state, class names or internals.
- [ ] Network fakes follow `{{network_mocking}}`; unhandled requests fail the test.
- [ ] Mocks, spies and fake timers are restored after each test.

## Verification

- `npx vitest run` passes (no watch mode in CI).
- (optional) `eslint-plugin-testing-library` and `eslint-plugin-jest-dom` flag wrong queries, unawaited events and weak matchers.
