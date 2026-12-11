# OpenAPI documents – examples

**Do: built-in generator, UI only in development, metadata on every operation** (.NET 9+).

```csharp
builder.Services.AddOpenApi("v1", options => options.AddDocumentTransformer((document, _, _) =>
{
    document.Info.Title = "Purchasing API";
    return Task.CompletedTask;
}));

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();               // /openapi/v1.json
    app.MapScalarApiReference();    // Scalar.AspNetCore
}

group.MapPost("/", Create)
    .WithName("CreatePurchaseOrder")
    .WithSummary("Creates a purchase order.")
    .ProducesValidationProblem()
    .ProducesProblem(StatusCodes.Status409Conflict);
```

**Do: generate the document at build time and commit it.**

```xml
<!-- dotnet add package Microsoft.Extensions.ApiDescription.Server -->
<PropertyGroup>
  <OpenApiDocumentsDirectory>openapi</OpenApiDocumentsDirectory>
</PropertyGroup>
```

```bash
oasdiff breaking main/openapi/Purchasing.Api.json openapi/Purchasing.Api.json --fail-on ERR
```

**Don't:** rely on generated operation names (renaming a method then breaks clients), leave `409` and validation errors undocumented, or serve the UI unauthenticated in production by accident.
