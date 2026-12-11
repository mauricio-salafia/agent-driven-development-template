---
name: clean-architecture
title: Clean Architecture
area: architecture
version: 1.0.0
target: skill
description: "Layering into Domain, Application, Infrastructure and Presentation, with dependencies pointing inward and ports and adapters at the boundaries. Use when adding projects, references, ports, adapters or features that cross layers."
requires: []
conflicts: [n-tier]
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["*.Domain.csproj", "*.Application.csproj", "*.Infrastructure.csproj", "Domain", "Application", "Infrastructure"]
---

# Clean Architecture

Which layer each type belongs to, and which way dependencies may point.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `application_ef` | May Application reference EF Core? | strict / pragmatic | strict (use cases test without a database, persistence stays replaceable) |
| `layout` | How are the layers separated? | projects / folders | projects (the compiler enforces references) |

## Rules

- Split code into Domain, Application, Infrastructure and Presentation (the host: API, UI or worker).
- Point dependencies inward only: Application depends on Domain; Infrastructure and Presentation depend on Application; Domain depends on no other layer. Only the host's composition root references Infrastructure.
- (layout=projects) Use one project per layer (`<Product>.Domain`, `<Product>.Application`, `<Product>.Infrastructure`, `<Product>.<Host>`), with project references that follow the dependency rule.
- (layout=folders) Use one project with top-level folders and namespaces `Domain`, `Application`, `Infrastructure` and `Presentation`; architecture tests are the only guard.
- Keep Domain free of framework types: no EF Core, ASP.NET Core, HTTP, serialisation or UI types, and no attributes such as `[Table]`, `[Key]` or `[JsonPropertyName]`.
- Declare ports (interfaces for persistence, messaging, e-mail, files, external APIs) in Application; implement them as adapters in Infrastructure.
- (application_ef=strict) Application does not reference `Microsoft.EntityFrameworkCore`; use cases depend on repository and unit-of-work ports.
- (application_ef=pragmatic) Application may reference `Microsoft.EntityFrameworkCore` only for an `IApplicationDbContext` port exposing `DbSet<T>` and `SaveChangesAsync`; no provider packages, raw SQL or `DbContext` subclass in Application.
- Keep HTTP and UI types (`HttpContext`, `IResult`, `IFormFile`, components, view models) out of Application and Domain.
- Configure persistence in Infrastructure with `IEntityTypeConfiguration<T>`.
- Keep Presentation thin: map input to a use case and its result to a response; no business rules, no `DbContext` or repository, never return Domain entities.
- Wire adapters to ports only in the host's composition root; each layer exposes one `Add<Layer>(this IServiceCollection ...)` method that the host calls.
- Get the current time from `TimeProvider` (.NET 8+), never `DateTime.Now` or `DateTime.UtcNow`, in Domain and Application.

## Spec inputs

- The layer of each new type, and each new port with its adapter.

## Review checklist

- [ ] Domain changes add no framework or persistence types or attributes.
- [ ] New project or namespace references point inward only.
- [ ] Application follows the configured EF Core rule.
- [ ] New ports are declared in Application, implemented in Infrastructure and registered in the host.
- [ ] Endpoints and UI contain no business rules and return no Domain entities.

## Verification

- Architecture tests (see `architecture-tests`): Domain does not depend on Application, Infrastructure, Presentation, `Microsoft.EntityFrameworkCore` or `Microsoft.AspNetCore`; Application does not depend on Infrastructure or Presentation; only the composition root depends on Infrastructure.
- (application_ef=strict) Architecture test: Application does not depend on `Microsoft.EntityFrameworkCore`.
- Domain and Application unit tests run without a database or web host.
- (layout=projects) (optional) Review references with `dotnet list <project> reference`.
