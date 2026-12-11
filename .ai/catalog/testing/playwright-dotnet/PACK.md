---
name: playwright-dotnet
title: Playwright for .NET
area: testing
version: 1.0.0
target: instructions
applyTo: "tests/**/*E2E*/**/*.cs"
description: "End-to-end browser tests with Playwright for .NET (runner integration, locators, web-first assertions, app start and stop, traces, browsers, accessibility scans). Use when writing or reviewing E2E tests in a .NET test project."
requires: []
conflicts: []
stages: [plan, e2e, code-review]
detect: ["Microsoft.Playwright", "Microsoft.Playwright.NUnit", "Microsoft.Playwright.MSTest", "Microsoft.Playwright.Xunit.v3", "playwright.ps1", "PageTest"]
---

# Playwright for .NET

How end-to-end tests drive the running app with Playwright for .NET; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `test_runner` | Which test framework hosts the E2E tests? | nunit / mstest / xunit | nunit (Playwright's reference integration; use the repository's runner if it has one) |
| `browsers` | Which browsers run in CI? | chromium / all | chromium (fast; use all when ACs require cross-browser support) |
| `app_host` | How is the app started for the run? | process / factory | process (runs the app as it is deployed) |

## Rules

- (test_runner=nunit) Reference `Microsoft.Playwright.NUnit` and derive from `PageTest` (`ContextTest` or `BrowserTest` when a test needs several pages).
- (test_runner=mstest) Reference `Microsoft.Playwright.MSTest` and derive from `PageTest`.
- (test_runner=xunit) Reference `Microsoft.Playwright.Xunit.v3` (xUnit v3) or `Microsoft.Playwright.Xunit` (v2) and derive from `PageTest`.
- Override `ContextOptions()` to set `BaseURL`, and navigate with relative URLs.
- Locate by `GetByRole(AriaRole.X, new() { Name = "..." })`, then `GetByLabel`, then `GetByTestId` (`data-testid`), then `GetByText`. Never use structural CSS or XPath.
- Assert with web-first assertions (`await Expect(locator).ToBeVisibleAsync()`, `ToHaveTextAsync`, `ToHaveURLAsync`); never read a value (`TextContentAsync`, `IsVisibleAsync`) and assert on it at once.
- Never call `Page.WaitForTimeoutAsync` or `Task.Delay`; wait through `Expect`, a locator action, `WaitForURLAsync` or `WaitForResponseAsync`.
- Arrange through the URL and query state (`GotoAsync("/orders?status=open")`) or an API call, act once through the UI, then assert.
- (app_host=process) Start the built app once per run (one-time setup) on a fixed local port, wait until the base URL answers, and kill the process in the one-time teardown.
- (app_host=factory) Host the app with `WebApplicationFactory<Program>`, `UseKestrel()` and `StartServer()` (.NET 10+); use `ClientOptions.BaseAddress` as `BaseURL` and dispose the factory after the run.
- Run headless (the default); never commit `Headless = false`, `SlowMo` or `PWDEBUG`.
- Start tracing in setup (`Context.Tracing.StartAsync(new() { Screenshots = true, Snapshots = true, Sources = true })`) and save the file only when the test failed (`StopAsync(new() { Path = ... })`); publish it as a CI artifact.
- Do not retry tests. A flaky test is a bug in the wait or in the app.
- (browsers=all) Run the suite once per browser: `dotnet test -- Playwright.BrowserName=chromium`, then `firefox`, then `webkit`.
- Add a page object only when it removes real duplication across tests.
- When the `accessibility` pack is active, scan each tested page state with `Deque.AxeCore.Playwright` (`await Page.RunAxe()`) and assert that `Violations` is empty.

## Review checklist

- [ ] Locators use role, label, test id or text; no structural CSS or XPath.
- [ ] Assertions are web-first; no `WaitForTimeoutAsync`, `Task.Delay` or read-then-assert.
- [ ] Each test arranges through URL or API, acts once and asserts.
- [ ] The run starts and stops the app itself; tests run headless.
- [ ] No retries; traces are kept for failures.
- [ ] Page objects remove real duplication.

## Verification

- `dotnet build`, then `pwsh bin/Debug/<tfm>/playwright.ps1 install --with-deps` (CI), then `dotnet test` on the E2E project.
- Failed runs: open the trace with `pwsh bin/Debug/<tfm>/playwright.ps1 show-trace <file>.zip`.
