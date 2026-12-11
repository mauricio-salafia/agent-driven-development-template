---
name: ui-razor-pages-mvc
title: Razor Pages and MVC views
area: ui
version: 1.0.0
target: instructions
applyTo: "**/*.cshtml,**/*.cshtml.cs"
description: "Handler, model binding, antiforgery, validation, encoding and view composition rules for server-rendered ASP.NET Core Razor Pages and MVC views. Use when writing or reviewing .cshtml files, page models or MVC controllers that return views."
requires: [csharp-conventions]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["**/*.cshtml", "AddRazorPages", "AddControllersWithViews", "MapRazorPages", "_ViewImports.cshtml"]
---

# Razor Pages and MVC views

How server-rendered pages, page models, controllers and views are written. Generic C# rules are in `csharp-conventions`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `ui_style` | Which programming model? | razor-pages / mvc / both | razor-pages (page-focused, antiforgery on by default) |
| `client_validation` | Client-side validation library? | jquery-unobtrusive / none | jquery-unobtrusive (ships with the templates, reads data annotations) |

## Rules

- Keep page handlers and actions thin: bind, validate, call a service, return a result. No data access in views.
- Handlers and actions are async (`OnPostAsync`, `Task<IActionResult>`) and pass `HttpContext.RequestAborted` to I/O.
- Bind form data to a dedicated input model holding only editable fields. Never bind entity types (over-posting).
- (ui_style!=mvc) Put `[BindProperty]` only on the input model; use `[BindProperty(SupportsGet = true)]` only for query values.
- Validate on the server on every POST: if `!ModelState.IsValid`, return `Page()` or `View(model)`; client validation is only a convenience (see `validation`).
- After a successful POST, redirect (`RedirectToPage`, `RedirectToAction`) and show the result through `TempData` (Post/Redirect/Get).
- Build every form with the form tag helper and `method="post"` so the antiforgery token is emitted. Never add `[IgnoreAntiforgeryToken]` or `asp-antiforgery="false"` to state-changing forms.
- (ui_style!=razor-pages) Register `AutoValidateAntiforgeryTokenAttribute` as a global MVC filter.
- Send the antiforgery token from scripts in the `RequestVerificationToken` header.
- Razor HTML-encodes `@` output. Use `Html.Raw` only for sanitized HTML, and pass data to scripts through `data-*` attributes, not inside `<script>`.
- Generate links and fields with tag helpers (`asp-page`, `asp-action`, `asp-route-*`, `asp-for`); never hard-code URLs or `name` attributes.
- Show errors with `asp-validation-for` per field and `asp-validation-summary="ModelOnly"` for form-level errors.
- Use strongly typed views (`@model`); no `ViewBag` or `ViewData` for page data.
- Use `<partial name="…" />` for shared markup (not `Html.Partial`, analyzer MVC1000) and view components for markup that loads its own data.
- Put page scripts in `@section Scripts`; never inline event handlers.
- (client_validation=jquery-unobtrusive) Include `<partial name="_ValidationScriptsPartial" />` on every form page.
- Protect pages with `[Authorize]` or authorization conventions, and check resource access in the handler. Hidden links are not security.
- Return `NotFound()` for missing resources and `Forbid()` for denied ones.

## Spec inputs

- Per page or action: route, input model fields with validation, success redirect and message, authorization policy.

## Review checklist

- [ ] Forms post through the form tag helper; antiforgery is not disabled.
- [ ] Only dedicated input models are bound.
- [ ] Every POST checks `ModelState.IsValid` and redirects on success.
- [ ] No `Html.Raw` on unsanitized data and no user data inside `<script>`.
- [ ] Views are strongly typed; no hard-coded URLs.
- [ ] Handlers and actions are async and authorized.

## Verification

- Integration tests with `WebApplicationFactory<Program>`: a POST without a token returns `400`, invalid input redisplays the form, extra fields are not bound.
- Playwright tests for the main form flows (see `playwright-dotnet`) (optional).
