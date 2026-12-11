# ASP.NET Core minimal APIs – examples

**Do: one extension per feature, a group per resource, typed results and static handlers.**

```csharp
public static class PurchaseOrderEndpoints
{
    public static IEndpointRouteBuilder MapPurchaseOrderEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/purchase-orders")
            .WithTags("PurchaseOrders")
            .RequireAuthorization("orders.read");

        group.MapGet("/{id:guid}", GetById).WithName("GetPurchaseOrder").WithSummary("Gets a purchase order.");
        group.MapPost("/", Create).WithName("CreatePurchaseOrder").WithSummary("Creates a purchase order.")
            .RequireAuthorization("orders.write");
        return app;
    }

    private static async Task<Results<Ok<PurchaseOrderDto>, NotFound>> GetById(
        Guid id, IPurchaseOrderService orders, CancellationToken ct) =>
        await orders.FindAsync(id, ct) is { } order ? TypedResults.Ok(order) : TypedResults.NotFound();

    private static async Task<Created<PurchaseOrderDto>> Create(
        CreatePurchaseOrderRequest request, IPurchaseOrderService orders, CancellationToken ct)
    {
        var created = await orders.CreateAsync(request, ct);
        return TypedResults.Created($"/purchase-orders/{created.Id}", created);
    }
}

// Program.cs
builder.Services.AddProblemDetails();
builder.Services.AddValidation(); // .NET 10+
app.UseExceptionHandler();
app.UseStatusCodePages();
app.MapPurchaseOrderEndpoints();
```

**Don't:** put the work in a lambda in `Program.cs` (`app.MapPost("/orders", async (Order o, AppDbContext db) => { db.Add(o); await db.SaveChangesAsync(); return Results.Ok(o); });`): it binds an entity, has no name, tag, token or authorization, and hides its responses from OpenAPI.
