---
name: validation
title: Input validation
area: practices
version: 1.0.0
target: skill
description: "Validation of input at every trust boundary (HTTP, messages, configuration, files) with field-level 400 responses, normalisation, length limits and allow-lists. Use when adding or reviewing request models, message handlers, forms or file uploads."
requires: []
conflicts: []
stages: [tech-spec, implement, code-review, tests]
detect: ["FluentValidation", "System.ComponentModel.DataAnnotations", "Microsoft.Extensions.Validation", "AddValidation", "zod"]
---

# Input validation

How untrusted input is checked before it reaches application or domain code.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `server_library` | How is input validated in .NET? | fluentvalidation / dataannotations / minimal-api-builtin | dataannotations (built in; works with MVC, options and Blazor forms) |
| `typescript_library` | How is input validated in TypeScript? | none / zod | none (no TypeScript input handling) |

## Rules

- Validate at every trust boundary: HTTP route, query, header and body values, queue messages, configuration, uploaded files and third-party responses.
- Reject invalid input with 400 and a `ValidationProblemDetails` body whose `errors` map each field path to its messages. Return all field errors at once.
- Normalise before validating and store the normalised value: trim strings, apply Unicode NFC where values are compared, lower-case values that are compared case-insensitively, such as e-mail addresses.
- Give every string a maximum length, every collection a maximum count and every number a range.
- Reject unknown JSON members on write endpoints (`JsonSerializerOptions.UnmappedMemberHandling = JsonUnmappedMemberHandling.Disallow`).
- Prefer allow-lists over deny-lists: enums, anchored regular expressions, allowed file extensions plus a content-type check and a size limit.
- Treat client-side validation as user experience only; the server validates everything again.
- Validate shape and format here; keep business invariants in the domain model (see `ddd`).
- Write messages that name the field and the rule; never echo raw input in messages or logs.
- (server_library=fluentvalidation) Write one `AbstractValidator<T>` per input type, register them with `AddValidatorsFromAssemblyContaining<T>()` (package FluentValidation.DependencyInjectionExtensions), call `ValidateAsync` explicitly or in one endpoint filter, and return `TypedResults.ValidationProblem(result.ToDictionary())`. Do not use the FluentValidation.AspNetCore automatic validation.
- (server_library=dataannotations) Annotate input models (`[Required]`, `[StringLength]`, `[Range]`, `[RegularExpression]`); controllers use `[ApiController]` for the automatic 400; minimal APIs validate with `Validator.TryValidateObject(model, context, results, validateAllProperties: true)`.
- (server_library=minimal-api-builtin) On .NET 10+, call `builder.Services.AddValidation()` and annotate parameters and types with DataAnnotations; use `.DisableValidation()` only with a written reason. MVC controllers keep `[ApiController]`.
- (typescript_library=zod) Define one Zod schema per input, derive the type with `z.infer`, use `z.strictObject` and `.trim()` before length checks, call `safeParse` at the boundary and show `z.flattenError(error).fieldErrors` next to the fields.

## Spec inputs

- For each input field: type, required, length or range, format, allowed values and normalisation.

## Review checklist

- [ ] Every new input model is validated before use.
- [ ] Every new string has a maximum length; collections have a maximum count.
- [ ] Invalid input returns 400 with field errors, not 500 or a plain message.
- [ ] Values are normalised before validation and storage.
- [ ] No rule relies on client-side validation alone.

## Verification

- Unit tests per validator: one valid case, one case per rule and boundary values (max length, max length + 1).
- Integration test: an invalid request returns 400 with `application/problem+json` and the expected field keys.
- Fuzz the input with oversize strings, unknown members and wrong types (optional, for example Schemathesis).
