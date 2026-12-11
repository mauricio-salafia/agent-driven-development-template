---
name: nunit
title: NUnit
area: testing
version: 1.0.0
target: instructions
applyTo: "tests/**/*.cs"
description: "NUnit conventions for .NET test projects (packages, test cases, constraint assertions, setup and teardown, fixture life cycle, parallelism and analyzers). Use when writing or reviewing .NET tests in a project that runs on NUnit."
requires: []
conflicts: [xunit, mstest]
stages: [plan, tests, code-review]
detect: ["NUnit", "NUnit3TestAdapter", "NUnit.Analyzers", "[TestFixture]", "[TestCase("]
---

# NUnit

How .NET tests are written with NUnit; the generic test rules are in `.ai/rules/testing-strategy.md`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `nunit_version` | Which NUnit major version? | 5 / 4 | 5 (current major) |
| `assertions` | Which assertion style? | constraint / shouldly / awesome-assertions / fluent-assertions | constraint (built in, best messages) |
| `mocking` | Which mocking library? | nsubstitute / moq / fakeiteasy / none | nsubstitute (short syntax, no setup ceremony) |
| `parallel_scope` | What runs in parallel? | fixtures / none | fixtures (classes in parallel, tests of one class in order) |

## Rules

- Reference `NUnit`, `NUnit3TestAdapter`, `NUnit.Analyzers` and `Microsoft.NET.Test.Sdk` (the `dotnet new nunit` template adds all four).
- Use `[Test]` for one case, `[TestCase(...)]` for constant cases (with `ExpectedResult =` when the method returns the value) and `[TestCaseSource(nameof(Cases))]` over a static member that yields `TestCaseData` for computed cases.
- (assertions=constraint) Assert with `Assert.That(actual, Is.EqualTo(expected))` and the `Is`, `Has`, `Does`, `Throws` constraints. Do not use `ClassicAssert` (moved to `NUnit.Framework.Legacy` in NUnit 4) in new tests.
- (assertions!=constraint) Assert only with {{assertions}} (`x.ShouldBe(y)` for Shouldly, `x.Should().Be(y)` for AwesomeAssertions or FluentAssertions); do not mix in `Assert.That`.
- (assertions=fluent-assertions) FluentAssertions 8+ needs a paid licence for commercial use; confirm the licence or stay on 7.x.
- Check several properties of one result inside `using (Assert.EnterMultipleScope())` (NUnit 4.2+) so every failure is reported.
- Assert exceptions with `Assert.That(() => Act(), Throws.TypeOf<T>())` or `await Assert.ThatAsync(() => ActAsync(), Throws.TypeOf<T>())`.
- (nunit_version=5) Always `await` `Assert.ThrowsAsync`, `Assert.CatchAsync` and `Assert.DoesNotThrowAsync`; in NUnit 5 they return a `Task` and check nothing when not awaited.
- Return `Task` from async tests and setup methods; never `async void`. Pass `TestContext.CurrentContext.CancellationToken` to async calls, and bound slow tests with `[CancelAfter(ms)]`.
- Reset per-test state in `[SetUp]` and release it in `[TearDown]`. By default one fixture instance serves all its tests, so a field changed in one test is seen by the next.
- Create expensive shared resources once in `[OneTimeSetUp]` and dispose them in `[OneTimeTearDown]`.
- (parallel_scope=fixtures) Declare `[assembly: Parallelizable(ParallelScope.Fixtures)]`. Mark fixtures that use a shared non-thread-safe resource `[NonParallelizable]`.
- (parallel_scope=fixtures) To run the tests of one fixture in parallel, add `[FixtureLifeCycle(LifeCycle.InstancePerTestCase)]` and `[Parallelizable(ParallelScope.All)]` to it; its `[OneTimeSetUp]`/`[OneTimeTearDown]` must then be static.
- (parallel_scope=none) Do not add `[Parallelizable]` anywhere; tests run one after another.
- (mocking!=none) Create test doubles with {{mocking}} (`Substitute.For<T>()`, `new Mock<T>()`, `A.Fake<T>()`) only for boundaries; never mock the class under test.

## Review checklist

- [ ] Data-driven cases use `[TestCase]` or `[TestCaseSource]`, not loops or copied tests.
- [ ] Assertions use the chosen style; no new `ClassicAssert` calls.
- [ ] Every async assertion is awaited.
- [ ] Fields shared by a fixture are reset in `[SetUp]`, or the fixture uses `InstancePerTestCase`.
- [ ] Parallel attributes match `{{parallel_scope}}`; fixtures touching a shared resource are `[NonParallelizable]`.

## Verification

- `dotnet test` passes with NUnit.Analyzers warnings treated as errors (`.editorconfig` severity or `TreatWarningsAsErrors`).
