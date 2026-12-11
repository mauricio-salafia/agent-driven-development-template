---
name: ui-blazor
title: Blazor components
area: ui
version: 1.0.0
target: instructions
applyTo: "**/*.razor,**/*.razor.cs,**/*.razor.css,**/*.razor.js"
description: "Structure, parameters, lifecycle, rendering, JS interop, security and performance rules for Razor components in Blazor apps and Razor class libraries (.NET 8+). Use when writing or reviewing .razor, .razor.cs, .razor.css or .razor.js files."
requires: [csharp-conventions]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["**/*.razor", "_Imports.razor", "Microsoft.AspNetCore.Components.Web", "Microsoft.NET.Sdk.Razor", "AddInteractiveServerComponents", "AddInteractiveWebAssemblyComponents"]
---

# Blazor components

How Razor components are built, rendered, secured and kept fast. bUnit tests are in `bunit`; generic accessibility rules are in `accessibility`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `render_modes` | Which render modes must components support? | static-ssr / interactive-server / interactive-webassembly / interactive-auto / mixed | mixed (reusable components cannot know the host's mode) |
| `project_kind` | What does the project build? | razor-class-library / app | app (the common case; libraries add stricter rules) |
| `component_prefix` | Prefix for public component names | none / a short PascalCase prefix | none for apps; a prefix for libraries (avoids name clashes) |
| `css_isolation` | Use CSS isolation (`.razor.css`)? | yes / no | yes (scoped styles, no global leaks) |

## Rules

- One PascalCase component per file; non-trivial logic goes in a `.razor.cs` partial class.
- (component_prefix!=none) Prefix every public component with `{{component_prefix}}`.
- Parameters are public auto-properties with `[Parameter]`: no accessor logic, no `required` or `init`; mark required ones `[EditorRequired]`. Never assign them after the first render; copy to fields.
- Two-way binding uses `Value`, `ValueChanged` (`EventCallback<T>`) and `ValueExpression`.
- Callbacks are `EventCallback`/`EventCallback<T>` named `On<Event>`, awaited with `InvokeAsync`. Handlers return `Task`, never `async void`.
- Capture unmatched attributes with `[Parameter(CaptureUnmatchedValues = true)] IReadOnlyDictionary<string, object>? AdditionalAttributes`, splat on the root element, merge `class`/`style`.
- Child content is `RenderFragment? ChildContent`; templates `RenderFragment<T>`.
- Initialise in `OnInitialized{Async}`; in `OnParametersSet{Async}` work only when a value changed.
- Call JS only from `OnAfterRenderAsync`: import the `.razor.js` module once on `firstRender`, cache the `IJSObjectReference`, batch calls. Move focus with `ElementReference.FocusAsync()`.
- Implement `IAsyncDisposable` for `IJSObjectReference`, `DotNetObjectReference`, JS listeners, timers and subscriptions; catch `JSDisconnectedException`.
- `@key` on repeated elements; `<Virtualize>` or paging for unbounded lists; no expensive work in markup.
- Call `StateHasChanged` only after a change, never unconditionally in `OnAfterRender{Async}`. Override `ShouldRender` when output rarely changes. Do not rebuild parameter objects each render.
- Never render user-influenced content with `MarkupString`.
- Check URLs against a scheme allow-list before `href`, `src` or `NavigationManager.NavigateTo`.
- Build `@attributes` from trusted keys; drop `on*` keys from user data.
- `AuthorizeView` and hidden UI are not security controls; authorize on the server.
- (render_modes!=interactive-webassembly) In server circuits bound per-user state, set `maxAllowedSize` on `OpenReadStream` (default 500 KB), keep `MaximumReceiveMessageSize` near 32 KB.
- (render_modes!=interactive-server) WebAssembly code is public: no secrets. Justify new packages by size and trimming.
- Under static SSR `@onclick` does not run: post forms with `FormName` and `[SupplyParameterFromForm]`.
- (render_modes!=static-ssr) Persist prerendered data with `[PersistentState]` (.NET 10+) or `PersistentComponentState`; disable controls until `RendererInfo.IsInteractive` (.NET 9+).
- (project_kind=razor-class-library) Never set `@rendermode` in library components.
- (css_isolation=yes) Style in `<Component>.razor.css`; reach children only via `::deep`; theme with CSS variables.

## Spec inputs

- Per component: parameters (type, default, required, two-way), `EventCallback`s (payload, when raised), CSS custom properties and parts, JS functions, services (lifetime).

## Review checklist

- [ ] Parameters are plain, `[EditorRequired]` where needed, never self-assigned.
- [ ] Callbacks are `EventCallback`s; no `async void`.
- [ ] Interop runs after render; modules are cached and disposed.
- [ ] No `MarkupString` with user content; URLs and `@attributes` are safe.
- [ ] Lists use `@key`; no unguarded `StateHasChanged` in `OnAfterRender`.
- [ ] The component matches its tech-spec contract.

## Verification

- bUnit tests for parameters, callbacks and render states (see `bunit`).
- `<WarningsAsErrors>RZ2012</WarningsAsErrors>`: a missing `[EditorRequired]` parameter fails the build.
- Playwright tests per supported render mode (see `playwright-dotnet`) (optional).
