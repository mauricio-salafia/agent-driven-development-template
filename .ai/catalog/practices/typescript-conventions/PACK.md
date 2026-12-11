---
name: typescript-conventions
title: TypeScript conventions
area: practices
version: 1.0.0
target: instructions
applyTo: "**/*.ts,**/*.tsx"
description: "TypeScript compiler, lint, formatting and naming conventions (strict mode, typescript-eslint type-checked rules, Prettier). Use for every TypeScript file that is written or reviewed."
requires: []
conflicts: []
stages: [implement, code-review, tests, guardrails]
detect: ["tsconfig.json", "typescript-eslint", "@typescript-eslint/eslint-plugin", "**/*.ts", "**/*.tsx"]
---

# TypeScript conventions

Compiler settings, lint rules, formatting and naming for all TypeScript code, including tests.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `unchecked_index` | Enable `noUncheckedIndexedAccess`? | yes / no | yes (index reads must handle missing entries) |
| `type_style` | Object shapes as `interface` or `type`? | interface / type | interface (typescript-eslint default) |
| `enum_style` | How are enumerations written? | union / enum | union (literal unions and `as const` objects emit no enum code) |
| `export_style` | Which exports are allowed? | named / default-allowed | named (one name per symbol across the code base) |

## Rules

- Set `"strict": true` in `tsconfig.json` and never disable a strict sub-option.
- (unchecked_index=yes) Set `"noUncheckedIndexedAccess": true` and handle the `undefined` case of index reads.
- No `any`. Type untrusted data as `unknown` and narrow it with type guards or a schema (see `validation`). No `as` casts to silence errors; `as const` and `satisfies` are fine.
- Lint with typescript-eslint `recommended-type-checked` (flat config `tseslint.configs.recommendedTypeChecked`) and typed linting (`parserOptions.projectService: true`).
- Format with Prettier only, and add `eslint-config-prettier` so ESLint has no formatting rules.
- Name variables, functions, parameters and properties in camelCase; types, interfaces, classes, enums and components in PascalCase. No `I` prefix on interfaces.
- Import and export types with `import type` / `export type` (`@typescript-eslint/consistent-type-imports` or `"verbatimModuleSyntax": true`).
- End every `switch` over a union with a `default` branch that assigns the value to `never`, and enable `@typescript-eslint/switch-exhaustiveness-check`.
- Await, return or `.catch` every promise (`@typescript-eslint/no-floating-promises`). Mark an intentional fire-and-forget with `void` and a comment.
- No non-null assertion `!` unless the line disables `@typescript-eslint/no-non-null-assertion` with a reason; enable that rule (it is in `strict`, not `recommended`).
- No `@ts-ignore` or `@ts-nocheck`; `@ts-expect-error` only with a description (`@typescript-eslint/ban-ts-comment`).
- (type_style=interface) Use `interface` for object shapes and `type` for unions, intersections, mapped and function types (`@typescript-eslint/consistent-type-definitions`: `interface`).
- (type_style=type) Use `type` aliases for all shapes (`@typescript-eslint/consistent-type-definitions`: `type`).
- (enum_style=union) Do not use `enum`. Use string literal unions, or an `as const` object with a derived type.
- (enum_style=enum) Use string-valued `enum`s with explicit values; no numeric or `const enum`s.
- (export_style=named) Use named exports only; use a default export only where a framework requires one.
- (export_style=default-allowed) Allow one default export per component file, named like the file; export everything else by name.

## Review checklist

- [ ] No `any`, unchecked `as` casts, `@ts-ignore` or unexplained `!`.
- [ ] Untrusted values are `unknown` and narrowed before use.
- [ ] Every promise is awaited, returned or handled.
- [ ] Switches over unions are exhaustive with a `never` check.
- [ ] Names, type-only imports, enum and export style follow the rules.
- [ ] No lint rule is disabled without a reason.

## Verification

- CI runs `tsc --noEmit`, `eslint . --max-warnings 0` and `prettier --check .`.
- The ESLint config enables `recommendedTypeChecked`, `switch-exhaustiveness-check`, `no-non-null-assertion`, `consistent-type-definitions` and `consistent-type-imports` (unless `verbatimModuleSyntax` is on).
