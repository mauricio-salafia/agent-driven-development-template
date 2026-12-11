---
name: dependency-injection
title: Dependency injection
area: practices
version: 1.0.0
target: skill
description: "Service registration, lifetimes, options and HttpClient registration with Microsoft.Extensions.DependencyInjection. Use when adding services, constructors, configuration options or Program.cs and AddXxx registration code."
requires: []
conflicts: []
stages: [plan, implement, code-review, tests]
detect: ["Microsoft.Extensions.DependencyInjection", "IServiceCollection", "AddScoped", "AddSingleton", "Scrutor"]
---

# Dependency injection

How services are composed with the built-in .NET container.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `registration_style` | How are services registered? | explicit / scanning | explicit (visible, trimming-safe, no surprises) |
| `validation_scope` | Where are scopes and the service graph validated at startup? | development / all-environments | development (the host default; tests run it in CI) |

## Rules

- Inject dependencies through the constructor (primary constructors allowed). No property injection and no `[FromServices]` in business code.
- Never use a service locator in business code: no `IServiceProvider.GetService`, `GetRequiredService` or static access to the provider. Only composition code (Program.cs, factories, middleware `Invoke`, hosted services creating scopes) may resolve services.
- Never call `BuildServiceProvider()` while registering services; use the overloads that receive `IServiceProvider`.
- Choose lifetimes deliberately: transient for stateless services, scoped for per-request state (`DbContext`, unit of work), singleton only for thread-safe shared or expensive state.
- Never capture a shorter-lived service in a longer-lived one (scoped or transient in a singleton). A singleton that needs scoped work creates a scope with `IServiceScopeFactory.CreateAsyncScope()`.
- (validation_scope=development) Keep the host default (`ValidateScopes` and `ValidateOnBuild` on in Development) and run one test that builds the host in Development.
- (validation_scope=all-environments) Enable both in every environment with `builder.Host.UseDefaultServiceProvider(o => { o.ValidateScopes = true; o.ValidateOnBuild = true; })`.
- Give each module or layer one public `AddXxx(this IServiceCollection services, ...)` extension that registers everything it owns and returns `services`; Program.cs calls these only.
- (registration_style=explicit) Register each service explicitly in its module's `AddXxx` method.
- (registration_style=scanning) Scan only inside a module's `AddXxx` with Scrutor `Scan`, by an explicit marker (`AssignableTo<T>`) and an explicit lifetime; never scan all assemblies.
- Use `TryAdd*` in library `AddXxx` methods so that applications can override registrations.
- Bind configuration with the options pattern: `AddOptions<T>().BindConfiguration(section).ValidateDataAnnotations().ValidateOnStart()`. Inject `IOptions<T>` (or `IOptionsMonitor<T>` for reloadable values), never `IConfiguration`, into services.
- Create HTTP clients with `IHttpClientFactory` (`AddHttpClient<TClient>` typed clients or named clients); never `new HttpClient()` per call. Do not inject a typed client into a singleton.
- Use keyed services (`AddKeyedScoped`, `[FromKeyedServices]`, .NET 8+) only when one interface has several implementations selected by a key at the call site.
- Never dispose an injected service; the container owns it.

## Review checklist

- [ ] No `GetService`/`GetRequiredService` or `BuildServiceProvider` outside composition code.
- [ ] Lifetimes are correct; no scoped or transient service captured by a singleton.
- [ ] New services are registered in their module's `AddXxx` method.
- [ ] New options are validated at startup; no `IConfiguration` injected into services.
- [ ] Outbound HTTP uses `IHttpClientFactory`; no `new HttpClient()`.

## Verification

- Integration test: build the host (for example with `WebApplicationFactory<TProgram>`) with `ValidateOnBuild` and `ValidateScopes` on; it fails on missing registrations and captive dependencies.
- Test that invalid configuration makes startup fail with an `OptionsValidationException`.
- Architecture tests ban `IServiceProvider` in domain and application layers (see `architecture-tests`, optional).
