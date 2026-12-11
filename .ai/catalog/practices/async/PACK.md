---
name: async
title: Async programming in .NET
area: practices
version: 1.0.0
target: skill
description: "Task-based async code in .NET: no blocking, cancellation tokens, ConfigureAwait, ValueTask, concurrency and async streams. Use when writing or reviewing any async C# method, background worker or Blazor component code that awaits."
requires: []
conflicts: []
stages: [implement, code-review, tests]
detect: ["**/*.cs", "Microsoft.VisualStudio.Threading.Analyzers"]
---

# Async programming in .NET

How async C# code is written so that it neither blocks, leaks work nor hides exceptions.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `library_code` | Is this code a reusable library (NuGet package or shared assembly)? | yes / no | no (application code has no context to escape) |
| `threading_analyzers` | Add `Microsoft.VisualStudio.Threading.Analyzers`? | yes / no | yes (catches sync-over-async and unobserved tasks) |

## Rules

- Be async all the way: an async caller awaits; never block with `.Result`, `.Wait()` or `.GetAwaiter().GetResult()`.
- Accept a `CancellationToken` as the last parameter of every public async method that does I/O, and pass it to every call that accepts one. Use `default` only at real entry points with no token.
- Never use `async void` except for event handlers; wrap their body in `try`/`catch` and log.
- Await every task or hand it to an owner that observes it. Never fire and forget in request code; queue background work to a hosted service instead.
- Return `Task`/`Task<T>` by default. Use `ValueTask` only where measurements show a gain, and never await a `ValueTask` twice or store it.
- Run independent operations concurrently with `Task.WhenAll`; bound large fan-outs with `Parallel.ForEachAsync` and `MaxDegreeOfParallelism`. Do not run operations on one `DbContext` concurrently.
- Never use `Task.Run` in ASP.NET Core request code; use it only to move CPU-bound work off a UI thread.
- Stream large or unbounded results with `IAsyncEnumerable<T>`; mark the token parameter with `[EnumeratorCancellation]`.
- Dispose async resources with `await using`.
- Add timeouts with `CancellationTokenSource.CreateLinkedTokenSource(ct)` plus `CancelAfter`, or `Task.WaitAsync(timeout, ct)`; dispose the source.
- Never hold a `lock` across `await`; use `SemaphoreSlim.WaitAsync` with release in `finally`.
- (library_code=yes) Call `ConfigureAwait(false)` on every await, except in UI components (Blazor, WPF, WinForms), which must resume on their context. Enforce it with CA2007 (do not directly await a Task) as a warning.
- (library_code=no) Do not add `ConfigureAwait(false)` to application code.
- In Blazor components, update state from non-Blazor threads with `InvokeAsync(StateHasChanged)`.
- (threading_analyzers=yes) Reference `Microsoft.VisualStudio.Threading.Analyzers` and set VSTHRD002, VSTHRD100, VSTHRD103, VSTHRD110 and VSTHRD200 to warning.

## Review checklist

- [ ] No `.Result`, `.Wait()`, `GetAwaiter().GetResult()` or `async void` (except event handlers).
- [ ] New async methods take a `CancellationToken` last and pass it on.
- [ ] No unobserved tasks and no `Task.Run` in request paths.
- [ ] No `lock` around `await`; independent calls use `Task.WhenAll`.
- [ ] New `ValueTask` return types are justified by a measurement.

## Verification

- Analyzers as warnings: CA2016 (forward the CancellationToken), CA1068 (CancellationToken last), CA1849 (call async methods in async methods), CA2012 (use ValueTasks correctly).
- Tests cancel a token and assert that the operation stops with `OperationCanceledException`.
