---
name: playwright-ts
title: Playwright Test for TypeScript
area: testing
version: 1.0.0
target: instructions
applyTo: "e2e/**/*.ts,tests/e2e/**/*.ts"
description: "End-to-end browser tests with Playwright Test in TypeScript (config, web server, locators, web-first assertions, fixtures, projects, authentication state, traces, accessibility scans). Use when writing or reviewing E2E tests that run with npx playwright test."
requires: []
conflicts: []
stages: [plan, e2e, code-review]
detect: ["@playwright/test", "playwright.config.ts", "playwright.config.js", "@axe-core/playwright"]
---

# Playwright Test for TypeScript

How end-to-end tests drive the running app with `@playwright/test`; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `browsers` | Which browser projects run in CI? | chromium / all | chromium (fast; use all when ACs require cross-browser support) |
| `auth` | Do the tested pages need a signed-in user? | none / storage-state | none (switch to storage-state when sign-in is required) |

## Rules

- Import `test` and `expect` from `@playwright/test` (or from the project's fixtures file); do not drive Playwright from another test runner.
- In `playwright.config.ts`, start the app with `webServer: { command, url, reuseExistingServer: !process.env.CI }`, set `use.baseURL`, and navigate with relative paths (`page.goto('/orders')`).
- Set `retries: 0`, `forbidOnly: !!process.env.CI`, and `use: { trace: 'retain-on-failure', screenshot: 'only-on-failure' }` (`'on-first-retry'` records nothing without retries).
- Locate by `page.getByRole('button', { name: 'Save' })`, then `getByLabel`, then `getByTestId` (`data-testid`), then `getByText`. Never use structural CSS or XPath.
- Assert with web-first assertions (`await expect(locator).toBeVisible()`, `toHaveText`, `toHaveURL`); never `expect(await locator.textContent())`.
- Never call `page.waitForTimeout` or wait for `'networkidle'`; wait through `expect`, a locator action, `page.waitForURL` or `page.waitForResponse`.
- Arrange through the URL and query state or the `request` fixture (API seeding), act once through the UI, then assert.
- Share setup through fixtures (`test.extend<...>()`), not module-level variables or `beforeAll` state. Add a page object fixture only when it removes real duplication.
- (browsers=chromium) Define one project: `{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }`.
- (browsers=all) Define projects `chromium`, `firefox` and `webkit` with `devices['Desktop Chrome']`, `devices['Desktop Firefox']` and `devices['Desktop Safari']`.
- (auth=storage-state) Sign in once in a `setup` project (`testMatch: /.*\.setup\.ts/`) that saves `page.context().storageState({ path: 'playwright/.auth/user.json' })`. Browser projects set `use.storageState` to that file and `dependencies: ['setup']`. Add `playwright/.auth` to `.gitignore`.
- Run headless (the default); never commit `headless: false`, `test.only` or `page.pause()`.
- When the `accessibility` pack is active, scan each tested page state with `new AxeBuilder({ page }).withTags([...]).analyze()` from `@axe-core/playwright` and expect `violations` to equal `[]`.

## Review checklist

- [ ] Locators use role, label, test id or text; no structural CSS or XPath.
- [ ] Every assertion is web-first and awaited; no `waitForTimeout` or `networkidle`.
- [ ] Each test arranges through URL or API, acts once and asserts.
- [ ] The config starts the app with `webServer`; `retries` is 0 and traces are kept on failure.
- [ ] Shared setup lives in fixtures; no `test.only`.
- [ ] Projects match `{{browsers}}`; auth state files are not committed.

## Verification

- CI: `npx playwright install --with-deps`, then `npx playwright test`.
- Failed runs: `npx playwright show-report` or `npx playwright show-trace <trace.zip>`.
- (optional) `eslint-plugin-playwright` flags missing `await`, `waitForTimeout` and focused tests.
