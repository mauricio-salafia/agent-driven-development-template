# API versioning – examples

**Do: URL-segment versions, reported versions and a deprecation policy** (minimal APIs, Asp.Versioning 10+).

```csharp
builder.Services.AddApiVersioning(options =>
{
    options.ReportApiVersions = true;
    options.ApiVersionReader = new UrlSegmentApiVersionReader();
    options.Policies.Deprecate(1.0)
        .Effective(2026, 6, 1)
        .Link("https://docs.example.com/purchasing/migrate-to-v2")
            .Title("Migrating to v2")
            .Type("text/html");
    options.Policies.Sunset(1.0).Effective(2026, 12, 1);
})
.AddApiExplorer(options => options.GroupNameFormat = "'v'VVV");

var orders = app.NewVersionedApi("PurchaseOrders");
var v1 = orders.MapGroup("/v{version:apiVersion}/purchase-orders").HasApiVersion(1.0);
var v2 = orders.MapGroup("/v{version:apiVersion}/purchase-orders").HasApiVersion(2.0);

v1.MapGet("/{id:guid}", PurchaseOrderEndpointsV1.GetById);   // returns PurchaseOrderV1Dto
v2.MapGet("/{id:guid}", PurchaseOrderEndpointsV2.GetById);   // returns PurchaseOrderV2Dto
```

**Do: let a `v1` response tell clients what is coming.**

```http
HTTP/1.1 200 OK
api-supported-versions: 2.0
api-deprecated-versions: 1.0
deprecation: @1780272000
sunset: Tue, 01 Dec 2026 00:00:00 GMT
link: <https://docs.example.com/purchasing/migrate-to-v2>; rel="deprecation"; title="Migrating to v2"; type="text/html"
```

**Don't:** rename `customerName` to `buyerName` inside `v1`, change a field from string to number in place, or delete `v1` without a `Sunset` date that respects the notice period.
