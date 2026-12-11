---
name: bunit
title: bUnit component tests
area: testing
version: 1.0.0
target: instructions
applyTo: "tests/**/*.cs,tests/**/*.razor"
description: "bUnit 2 component tests for Blazor (context per test, parameters, services, JSInterop, selectors, events, async rendering and disposal). Use when writing or reviewing tests for Blazor components."
requires: [ui-blazor]
conflicts: []
stages: [plan, tests, code-review]
detect: ["bunit", "BunitContext", "Bunit.TestContext", "RenderComponent<", "JSInterop.Setup"]
---

# bUnit component tests

How Blazor components are tested with bUnit 2; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `test_style` | Where are component tests written? | cs / razor | cs (full C# editor support) |
| `js_interop_default` | Default bUnit JSInterop mode | strict / loose | strict (unplanned JS calls fail the test) |

## Rules

- Use bUnit 2 (`bunit` package). Its names replace v1's: `BunitContext` (was `TestContext`), `Render<T>` (was `RenderComponent<T>` and `SetParametersAndRender`), `BunitNavigationManager` and `BunitJSRuntime` (were `Fake*`), `DisposeComponentsAsync` (was `DisposeComponents`).
- Use one `BunitContext` per test: inherit it in xUnit and MSTest classes; in NUnit also mark the class `[FixtureLifeCycle(LifeCycle.InstancePerTestCase)]`.
- (test_style=cs) Write tests in `.cs` files and pass inputs with `Render<T>(p => p.Add(c => c.Param, value))`, `AddChildContent`, `AddCascadingValue` and `Add(c => c.OnSave, handler)` for callbacks.
- (test_style=razor) Write tests in `.razor` files with `@inherits BunitContext` and `Render(@<Comp Param="value" />)`; the test project uses `Microsoft.NET.Sdk.Razor` and an `_Imports.razor` with `@using Bunit`.
- Drive the component only through its public surface: parameters, cascading values, services, rendered markup and callbacks. Do not call methods or read state on `cut.Instance`.
- Register every injected service in `Services` before the first `Render`, using fakes for boundaries. Do not add a fallback service provider.
- (js_interop_default=strict) Keep `JSInterop.Mode` strict and set up every call: `JSInterop.Setup<T>("id", args).SetResult(value)`, `JSInterop.SetupVoid("id")`, `JSInterop.SetupModule("./file.js")`.
- (js_interop_default=loose) Set `JSInterop.Mode = JSRuntimeMode.Loose` once in the shared base class; set up only the calls whose result matters.
- Verify the JS calls the behaviour depends on with `JSInterop.VerifyInvoke("id")` or `VerifyNotInvoke("id")`.
- Find elements with `cut.Find` / `cut.FindAll` and stable selectors: `[data-testid=...]`, `role`, `aria-label`, `name` or `type`. Never use structural paths such as `div > div:nth-child(2)`. Call `FindAll` again after a re-render.
- Trigger events with bUnit's helpers on the element (`Click()`, `Change(value)`, `Input(value)`, `KeyDown(...)`, `Submit()`). For async handlers await the `Async` form (`ClickAsync()`); it awaits the handler, not the next render.
- Wait for asynchronous rendering with `cut.WaitForAssertion(...)` or `cut.WaitForState(...)` (default timeout 1 s); never `Task.Delay` or `Thread.Sleep`.
- Compare markup with `MarkupMatches(...)` (semantic comparison), not string equality.
- Assert navigation with `Services.GetRequiredService<BunitNavigationManager>().Uri` and authorization with the context returned by `AddAuthorization()` (`SetAuthorized("name")`).
- For components that implement `IDisposable` or `IAsyncDisposable`, `await DisposeComponentsAsync()` and assert the cleanup (handlers detached, JS objects released).

## Review checklist

- [ ] Each test has its own context; every injected service is registered explicitly.
- [ ] The JSInterop mode is deliberate and the JS calls under test are verified.
- [ ] Selectors use `data-testid` or semantic attributes, not structure.
- [ ] Events go through bUnit helpers; nothing is called on `cut.Instance`.
- [ ] Async rendering uses `WaitForAssertion`/`WaitForState`; no delays.
- [ ] Disposable components have a disposal test.

## Verification

- `dotnet test` on the component test project passes; no v1 type names (`TestContext`, `RenderComponent`) remain.
