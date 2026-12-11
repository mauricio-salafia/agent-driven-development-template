# ASP.NET Core API controllers – examples

**Do: a thin controller with declared responses and a cancellation token.**

```csharp
[ApiController]
[Route("purchase-orders")]
[Authorize(Policy = "orders.read")]
public sealed class PurchaseOrdersController(IPurchaseOrderService orders) : ControllerBase
{
    [HttpGet("{id:guid}")]
    [ProducesResponseType<PurchaseOrderDto>(StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status404NotFound)]
    public async Task<ActionResult<PurchaseOrderDto>> GetById(Guid id, CancellationToken ct)
    {
        var order = await orders.FindAsync(id, ct);
        if (order is null) return NotFound();
        return order;
    }

    [HttpPost]
    [Authorize(Policy = "orders.write")]
    [ProducesResponseType<PurchaseOrderDto>(StatusCodes.Status201Created)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    public async Task<ActionResult<PurchaseOrderDto>> Create(CreatePurchaseOrderRequest request, CancellationToken ct)
    {
        var created = await orders.CreateAsync(request, ct);
        return CreatedAtAction(nameof(GetById), new { id = created.Id }, created);
    }
}
```

**Don't: business logic, manual validation and swallowed errors in the action.**

```csharp
[HttpPost]
public IActionResult Create([FromBody] PurchaseOrder entity)      // entity binding, no token
{
    if (!ModelState.IsValid) return BadRequest(ModelState);         // [ApiController] already does this
    try { _db.Orders.Add(entity); _db.SaveChanges(); return Ok(entity); }
    catch (Exception ex) { return StatusCode(500, ex.Message); }    // leaks internals
}
```
