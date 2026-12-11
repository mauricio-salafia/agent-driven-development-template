---
name: csharp-conventions
title: C# conventions
area: practices
version: 1.0.0
target: instructions
applyTo: "**/*.cs"
description: "C# coding and naming conventions based on the Microsoft C# coding conventions and .NET naming guidelines, enforced by .editorconfig and analyzers. Use for every C# file that is written or reviewed."
requires: []
conflicts: []
stages: [implement, code-review, tests, guardrails]
detect: ["**/*.cs", "**/*.csproj", ".editorconfig", "Directory.Build.props"]
---

# C# conventions

Language, naming and style rules for all C# code, including tests.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `private_field_style` | How are private and internal fields named? | underscore (`_camelCase`) / plain (`camelCase`) / runtime (`_camelCase`, `s_` static, `t_` thread-static) | underscore (most common in .NET code) |
| `var_usage` | When is `var` used? | apparent / always / never | apparent (Microsoft C# coding conventions) |
| `xml_docs` | Which members need XML doc comments? | all-public / library-public / none | all-public (`internal` by default keeps it small) |
| `primary_constructors` | Primary constructors (C# 12)? | allowed / not-with-logic | allowed (less boilerplate for injected dependencies) |

## Rules

- Enable nullable reference types. Every null-forgiving `!` has a comment that says why it is safe.
- Use file-scoped namespaces. One top-level type per file; the file name equals the type name.
- PascalCase for types, namespaces, methods, properties, events and constants (private and local too); camelCase for parameters and locals. Prefix interfaces with `I`; suffix awaitable-returning methods with `Async` and attributes with `Attribute`. No abbreviations except well-known ones (`Id`, `Http`).
- (private_field_style=underscore) Name private and internal fields `_camelCase`, static fields too.
- (private_field_style=plain) Name private and internal fields `camelCase`, without a prefix.
- (private_field_style=runtime) Name private and internal instance fields `_camelCase`, static fields `s_camelCase` and `[ThreadStatic]` fields `t_camelCase`.
- (var_usage=apparent) Use `var` only when the type is obvious from the right side (`new`, a cast, a literal); otherwise write the type.
- (var_usage=always) Use `var` for every local variable where the compiler allows it.
- (var_usage=never) Write explicit types; use `var` only for anonymous types.
- (xml_docs=all-public) Give every public type and member a `///` `<summary>`; add `<param>`, `<returns>`, `<exception>` when they add information.
- (xml_docs=library-public) Document public members of reusable libraries with `///`; application projects need none.
- (xml_docs=none) Do not add XML doc comments; comment only code that needs clarification.
- (primary_constructors=allowed) Never assign to a primary constructor parameter; copy it to a `readonly` field when it must not change.
- (primary_constructors=not-with-logic) Use primary constructors only for records and for classes that just store injected dependencies.
- Make types `internal` by default and `sealed` unless designed for inheritance. Keep the public surface minimal.
- Return `Task` or `ValueTask` from async methods; no `async void` except event handlers, no `.Result` or `.Wait()`. Accept and pass a `CancellationToken` for I/O (see `async`).
- Dispose what you own (`using`, `await using`) and unsubscribe from events you subscribed to.
- Log with `ILogger<T>`, never `Console.WriteLine`; never log secrets or personal data (see `observability`).
- Use constants, enums or options for repeated values; no magic strings or numbers.
- Prefer immutable data (`record`, `init`, `readonly`). Use expression-bodied members only when short and clear; no clever one-liners.
- Throw specific exceptions with actionable messages. Validate arguments of public members with guard helpers (`ArgumentNullException.ThrowIfNull`, `ArgumentException.ThrowIfNullOrEmpty`).

## Review checklist

- [ ] Nullable is enabled and every `!` has a justifying comment.
- [ ] File-scoped namespace; one top-level type per file, named like the file.
- [ ] Casing, prefixes, suffixes and private field names follow the rules.
- [ ] New types are `internal` and `sealed` unless the design needs otherwise; XML docs as configured.
- [ ] No `async void`, `.Result`, `.Wait()` or `Console.WriteLine`; owned disposables are disposed.

## Verification

- `.editorconfig`: naming rules (IDE1006), `csharp_style_namespace_declarations = file_scoped` (IDE0161) and the `var` preferences (IDE0007, IDE0008) at `warning`.
- `Directory.Build.props`: `Nullable` `enable`, `EnforceCodeStyleInBuild` `true`, `AnalysisLevel` `latest-recommended`, `TreatWarningsAsErrors` `true` in CI; `GenerateDocumentationFile` `true` where XML docs are required (CS1591 flags gaps).
- CI runs `dotnet format --verify-no-changes`.
