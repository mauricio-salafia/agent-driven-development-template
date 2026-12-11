# Architecture tests – examples

**Do: one ArchUnitNET test per clean-architecture rule (xUnit v3).**

```csharp
using ArchUnitNET.Domain;
using ArchUnitNET.Loader;
using ArchUnitNET.xUnitV3;
using static ArchUnitNET.Fluent.ArchRuleDefinition;

public sealed class CleanArchitectureRules
{
    private static readonly Architecture Architecture = new ArchLoader()
        .LoadAssemblies(typeof(Order).Assembly, typeof(PlaceOrderHandler).Assembly, typeof(ShopDbContext).Assembly)
        .Build();

    private static readonly IObjectProvider<IType> Domain = Types().That().ResideInNamespaceOrBelow("Shop.Domain").As("Domain");
    private static readonly IObjectProvider<IType> Application = Types().That().ResideInNamespaceOrBelow("Shop.Application").As("Application");
    private static readonly IObjectProvider<IType> Infrastructure = Types().That().ResideInNamespaceOrBelow("Shop.Infrastructure").As("Infrastructure");

    [Fact]
    public void Domain_does_not_depend_on_other_layers() =>
        Types().That().Are(Domain).Should().NotDependOnAny(Application).AndShould().NotDependOnAny(Infrastructure)
            .Because("Domain depends on no other layer").Check(Architecture);

    [Fact]
    public void Application_does_not_depend_on_Infrastructure() =>
        Types().That().Are(Application).Should().NotDependOnAny(Infrastructure)
            .Because("dependencies point inward").Check(Architecture);
}
```

**Do: the same rule for TypeScript in `.dependency-cruiser.js`.**

```js
module.exports = {
  forbidden: [
    {
      name: 'domain-does-not-depend-on-other-layers',
      severity: 'error',
      from: { path: '^src/domain' },
      to: { path: '^src/(application|infrastructure|ui)' },
    },
  ],
};
```

**Don't:** `[Fact(Skip = "fix later")]` on a failing rule, or `ResideInNamespace("Shop.Domain")`, which ignores `Shop.Domain.Orders`.
