---
name: n-tier
title: N-tier layered architecture
area: architecture
version: 1.0.0
target: skill
description: "Classic layering into Presentation, Business and Data Access, where each layer calls only the layer below and passes DTOs. Use when adding or changing code in any layer or the references between layers."
requires: []
conflicts: [clean-architecture]
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["*.BLL.csproj", "*.DAL.csproj", "*.Business.csproj", "*.DataAccess.csproj", "BusinessLogic", "DataAccess"]
---

# N-tier layered architecture

Which layer each type belongs to, and how layers call each other.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `layout` | How are the layers separated? | projects / folders | projects (the compiler enforces references) |
| `mapping` | How are DTOs mapped? | manual / mapperly / automapper | manual (explicit, no dependency) |

## Rules

- Split code into Presentation (UI or API), Business (services and rules) and Data Access (repositories and persistence).
- Each layer calls only the layer directly below: Presentation → Business → Data Access. Never call upward or skip a layer.
- (layout=projects) Use one project per layer with references only downward; the host may reference Data Access only to register its services.
- (layout=folders) Use one project with folders and namespaces `Presentation`, `Business` and `DataAccess`; architecture tests are the only guard.
- Call a lower layer only through the interfaces it exposes (`IOrderService`, `IOrderRepository`), registered in DI by the host.
- Pass DTOs across every boundary: Data Access returns materialised data objects, never `IQueryable<T>` or `DbContext`; Business returns DTOs to Presentation, never persistence entities.
- Keep UI and HTTP types (`HttpContext`, `IFormFile`, view models, components) out of Business and Data Access.
- Put every business rule and decision in Business; Presentation only checks input format, maps and renders; Data Access only reads and writes.
- Start and commit transactions in Business (see `transactions`).
- Translate persistence exceptions in Data Access into data-layer exceptions or results, so Business never catches provider types such as `DbUpdateException`.
- (mapping=manual) Map in the calling layer with explicit methods (`ToDto()`).
- (mapping=mapperly) Map in the calling layer with `Riok.Mapperly` `[Mapper]` partial classes; raise `RMG012` and `RMG020` to errors in `.editorconfig`.
- (mapping=automapper) Map in the calling layer with AutoMapper profiles. AutoMapper 15+ is dual-licensed (RPL-1.5 or commercial licence): record the licence decision and read the key from configuration.

## Spec inputs

- The layer of each new type, and the DTOs that cross each boundary.

## Review checklist

- [ ] Presentation does not use Data Access types, repositories or `DbContext`.
- [ ] Business and Data Access use no UI or HTTP types.
- [ ] Only DTOs cross layer boundaries; no `IQueryable<T>` or entity leaves its layer.
- [ ] Business rules live in Business, not in pages, controllers or repositories.
- [ ] New references point downward only.

## Verification

- Architecture tests (see `architecture-tests`): Presentation does not depend on Data Access (except the host's registration) or `Microsoft.EntityFrameworkCore`; Business does not depend on Presentation or `Microsoft.AspNetCore`; Data Access does not depend on Business or Presentation.
- Unit tests for Business services with fake repositories.
- (mapping=automapper) A test that calls `AssertConfigurationIsValid()` on the mapper configuration.
