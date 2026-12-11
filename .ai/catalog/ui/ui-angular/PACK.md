---
name: ui-angular
title: Angular components
area: ui
version: 1.0.0
target: instructions
applyTo: "**/*.component.ts,**/*.component.html,**/*.component.scss,**/*.component.css"
description: "Component, signal, change detection, template, forms and security rules for Angular standalone components. Use when writing or reviewing Angular component classes, templates or styles."
requires: [typescript-conventions]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["angular.json", "@angular/core", "@angular/cli", "**/*.component.ts"]
---

# Angular components

How Angular components, templates and component state are written. Generic TypeScript rules are in `typescript-conventions`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `change_detection` | How does change detection run? | zoneless / zone-js | zoneless (default for new apps since v21; less work per event) |
| `state` | Where does shared state live? | signal-services / ngrx-signals / ngrx-store | signal-services (no extra library for most apps) |
| `forms` | Which forms API do new forms use? | signal-forms / reactive | signal-forms (stable and recommended for new forms in v22+) |

## Rules

- Write standalone components; do not set `standalone: true` (it is the default) and do not add NgModules.
- Use OnPush: it is the default in v22+, so omit `changeDetection`; on older versions set `ChangeDetectionStrategy.OnPush`. Never use `Eager` (formerly `Default`).
- Inject with `inject()`, not constructor parameters.
- Declare inputs, outputs and two-way values with `input()`/`input.required()`, `output()` and `model()`, marked `readonly`. Mark template-only members `protected`.
- Hold component state in `signal()`; derive with `computed()` or `linkedSignal()`; change with `set`/`update`. Use `effect()` only for side effects outside Angular, never to copy state.
- Use built-in control flow (`@if`, `@for`, `@switch`); every `@for` has `track` on a stable ID, not `$index` for lists that change. Use `@defer` for heavy content below the fold.
- Bind `[class.x]` and `[style.x]` instead of `ngClass`/`ngStyle`; put host bindings in the `host` object, not `@HostBinding`/`@HostListener`. Import only the directives and pipes used, never `CommonModule`.
- Read observables with `toSignal()` or the `async` pipe; end manual subscriptions with `takeUntilDestroyed()`.
- Touch the DOM only through `viewChild()` refs inside `afterNextRender`/`afterEveryRender`.
- Use `NgOptimizedImage` (`ngSrc`) for static images.
- Never pass untrusted content to `DomSanitizer.bypassSecurityTrust*`, and never write `nativeElement.innerHTML`. Angular sanitizes `[innerHTML]` bindings; keep it that way.
- Lazy-load feature routes with `loadComponent`/`loadChildren`. Route guards are UX only; the server enforces authorization.
- (change_detection=zoneless) Register `provideZonelessChangeDetection()` on v20 (default from v21), remove `zone.js` from polyfills, and never rely on `NgZone.onStable` or `onMicrotaskEmpty`.
- (change_detection=zone-js) After non-signal async updates call `ChangeDetectorRef.markForCheck()`; replace inputs immutably.
- (state=signal-services) Shared state lives in root services that expose `asReadonly()` signals and change them only through methods.
- (state=ngrx-signals) Build stores with `signalStore`, `withState`, `withComputed` and `withMethods`; update with `patchState`.
- (state=ngrx-store) Use `createActionGroup`, `createFeature` and `createEffect`; read with `store.selectSignal`.
- (forms=signal-forms) Build forms with `form()` and validators (`required`, `email`) from `@angular/forms/signals`; bind with `FormField`.
- (forms=reactive) Use typed reactive forms (`NonNullableFormBuilder`); no template-driven forms.

## Review checklist

- [ ] No NgModules, `standalone: true`, `CommonModule` or constructor injection in new code.
- [ ] Inputs and outputs use `input()`, `output()` or `model()`.
- [ ] Every `@for` tracks a stable ID.
- [ ] No unmanaged subscriptions.
- [ ] No `bypassSecurityTrust*` on untrusted data.
- [ ] Feature routes are lazy-loaded.

## Verification

- `ng build` with `strictTemplates` on; `ng lint` with angular-eslint (optional).
- Component tests with `ng test` (Vitest by default for new projects) and TestBed.
- Flows with Playwright (see `playwright-ts`).
