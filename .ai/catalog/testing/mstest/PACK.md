---
name: mstest
title: MSTest
area: testing
version: 1.0.0
target: instructions
applyTo: "tests/**/*.cs"
description: "MSTest conventions for .NET test projects (MSTest.Sdk, data rows, dynamic data, assertions, test life cycle, parallelism and analyzers). Use when writing or reviewing .NET tests in a project that runs on MSTest."
requires: []
conflicts: [xunit, nunit]
stages: [plan, tests, code-review]
detect: ["MSTest.Sdk", "MSTest", "MSTest.TestFramework", "[TestClass]", "[TestMethod]"]
---

# MSTest

How .NET tests are written with MSTest 3.8+ and 4; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `project_style` | How is a test project defined? | mstest-sdk / mstest-package | mstest-sdk (one SDK line, no package list) |
| `assertions` | Which assertion library? | built-in / shouldly / awesome-assertions / fluent-assertions | built-in (no extra dependency) |
| `mocking` | Which mocking library? | nsubstitute / moq / fakeiteasy / none | nsubstitute (short syntax, no setup ceremony) |
| `parallel_scope` | What runs in parallel? | method / class / none | method (recommended by analyzer MSTEST0001) |

## Rules

- (project_style=mstest-sdk) Start test projects with `<Project Sdk="MSTest.Sdk/x.y.z">` (or pin the version in `global.json` under `msbuild-sdks`) and add no `MSTest*` or `Microsoft.NET.Test.Sdk` references. It runs on Microsoft.Testing.Platform; set `<UseVSTest>true</UseVSTest>` only when a tool needs VSTest.
- (project_style=mstest-package) Reference the `MSTest` package; it brings the adapter, the framework, `MSTest.Analyzers` and `Microsoft.NET.Test.Sdk`.
- Mark classes `[TestClass]` and tests `[TestMethod]`. Use `[DataRow(...)]` for constant cases and `[DynamicData(nameof(Cases))]` over a static member for computed ones; do not pass `DynamicDataSourceType` (detected since 3.8, MSTEST0052).
- (assertions=built-in) Use `Assert.AreEqual(expected, actual)` in that order. Assert exceptions with `Assert.ThrowsExactly<T>` (exact type) or `Assert.Throws<T>` (derived types too) and their `Async` forms (3.8+). Never use `[ExpectedException]` or `Assert.ThrowsException`; MSTest 4 removed them.
- (assertions!=built-in) Assert only with {{assertions}} (`x.ShouldBe(y)` for Shouldly, `x.Should().Be(y)` for AwesomeAssertions or FluentAssertions); do not mix in `Assert.AreEqual`.
- (assertions=fluent-assertions) FluentAssertions 8+ needs a paid licence for commercial use; confirm the licence or stay on 7.x.
- MSTest creates a new class instance for every test. Put per-test setup in the constructor or `[TestInitialize]` and cleanup in `Dispose`/`DisposeAsync` or `[TestCleanup]`.
- Put expensive shared setup in a static `[ClassInitialize]` method that takes a `TestContext`, and release it in a static `[ClassCleanup]`.
- Inject `TestContext` through the constructor (3.6+) and pass `TestContext.CancellationToken` (3.11+) to async calls.
- Return `Task` from async tests; never `async void`.
- (parallel_scope=method) Declare `[assembly: Parallelize(Scope = ExecutionScope.MethodLevel)]`; mark classes or tests that use a shared non-thread-safe resource `[DoNotParallelize]`.
- (parallel_scope=class) Declare `[assembly: Parallelize(Scope = ExecutionScope.ClassLevel)]`; mark classes that share a resource `[DoNotParallelize]`.
- (parallel_scope=none) Declare `[assembly: DoNotParallelize]` explicitly (MSTEST0001 warns when neither attribute is present).
- (mocking!=none) Create test doubles with {{mocking}} (`Substitute.For<T>()`, `new Mock<T>()`, `A.Fake<T>()`) only for boundaries; never mock the class under test.

## Review checklist

- [ ] The project setup matches `{{project_style}}`; no duplicate MSTest package references.
- [ ] Data-driven cases use `[DataRow]` or `[DynamicData]`, not loops or copied tests.
- [ ] No `[ExpectedException]`, `Assert.ThrowsException` or `async void`.
- [ ] Shared setup is static in `[ClassInitialize]`; per-test state lives in instance members.
- [ ] The assembly declares its parallelization; shared-resource tests are `[DoNotParallelize]`.

## Verification

- `dotnet test` passes with MSTest.Analyzers warnings treated as errors (`.editorconfig` severity or `TreatWarningsAsErrors`).
