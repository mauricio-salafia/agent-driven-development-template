---
name: xunit
title: xUnit.net
area: testing
version: 1.0.0
target: instructions
applyTo: "tests/**/*.cs"
description: "xUnit.net conventions for .NET test projects (packages, data-driven tests, fixtures, parallelism, assertions, mocks and naming). Use when writing or reviewing .NET tests in a project that runs on xUnit.net."
requires: []
conflicts: [nunit, mstest]
stages: [plan, tests, code-review]
detect: ["xunit.v3", "xunit", "xunit.runner.visualstudio", "[Fact]", "[Theory]"]
---

# xUnit.net

How .NET tests are written with xUnit.net; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `xunit_version` | Which xUnit.net major version? | v3 / v2 | v3 (current major, required for new features) |
| `assertions` | Which assertion library? | built-in / shouldly / awesome-assertions / fluent-assertions | built-in (no extra dependency) |
| `mocking` | Which mocking library? | nsubstitute / moq / fakeiteasy / none | nsubstitute (short syntax, no setup ceremony) |
| `naming` | How are tests named? | method-scenario-expected / sentence-with-ac | method-scenario-expected (groups tests by member) |

## Rules

- (xunit_version=v3) Reference `xunit.v3` and `xunit.runner.visualstudio`, not `xunit`; set `<OutputType>Exe</OutputType>` (v3 test projects are executables, .NET 8+ or .NET Framework 4.7.2+).
- (xunit_version=v3) Pass `TestContext.Current.CancellationToken` to every async call that accepts a token (analyzer xUnit1051).
- Return `Task` (or `ValueTask` in v3) from async tests; never `async void`.
- Use `[Fact]` for one case and `[Theory]` for several. Use `[InlineData]` for constants and `[MemberData(nameof(X))]` pointing to a static `TheoryData<...>` member for anything else; never loop over cases inside one test.
- Put per-test setup in the constructor and cleanup in `Dispose`/`DisposeAsync`; xUnit creates a new class instance for every test.
- Share expensive setup through `IClassFixture<T>` (one class) or `ICollectionFixture<T>` with `[CollectionDefinition("name")]` and `[Collection("name")]` (several classes). Never share state through static mutable fields.
- Do async setup and cleanup in `IAsyncLifetime` (v3: `ValueTask InitializeAsync()` plus `IAsyncDisposable.DisposeAsync`).
- Each class is its own collection; collections run in parallel and tests in one collection run one after another. Put classes that use the same non-thread-safe resource (database, file, environment variable) in one collection, or mark it `[CollectionDefinition("name", DisableParallelization = true)]`.
- Write diagnostics to an injected `ITestOutputHelper`, not `Console`.
- (assertions=built-in) Use `Assert.Equal(expected, actual)` in that order, `Assert.Throws<T>` / `await Assert.ThrowsAsync<T>` for exceptions and `Assert.Collection` / `Assert.All` for sequences.
- (assertions!=built-in) Assert only with {{assertions}} (`x.ShouldBe(y)` for Shouldly, `x.Should().Be(y)` for AwesomeAssertions or FluentAssertions); do not mix in `Assert.Equal`.
- (assertions=fluent-assertions) FluentAssertions 8+ needs a paid licence for commercial use; confirm the licence or stay on 7.x.
- (mocking!=none) Create test doubles with {{mocking}} (`Substitute.For<T>()`, `new Mock<T>()`, `A.Fake<T>()`) only for boundaries such as repositories, HTTP clients and `TimeProvider`; never mock the class under test.
- (mocking=none) Use small hand-written fakes for boundaries.
- (naming=method-scenario-expected) Name tests `Method_Scenario_Expected` (`Submit_WhenLoading_IgnoresClick`) in a class `<ClassUnderTest>Tests`.
- (naming=sentence-with-ac) Start the name with the acceptance criterion ID: `[Fact(DisplayName = "S1-AC2 loading button ignores click")]`.

## Review checklist

- [ ] Packages match `{{xunit_version}}` and no v2 and v3 packages are mixed.
- [ ] Data-driven cases use `[Theory]` with `InlineData` or `MemberData`, not loops or copied facts.
- [ ] Async tests return `Task`/`ValueTask` and pass the test cancellation token (v3).
- [ ] Expensive shared state lives in a class or collection fixture, not in static fields.
- [ ] Classes that share a resource are in one collection or that collection is not parallel.
- [ ] Assertions, doubles and names follow the chosen options.

## Verification

- `dotnet test` passes. The xUnit analyzers (shipped with `xunit.v3` and `xunit`) run in the build; set their warnings to errors in `.editorconfig` or with `TreatWarningsAsErrors`.
