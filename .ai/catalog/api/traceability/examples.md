# Request traceability – examples

**Do: one middleware owns the inbound correlation ID** (ASP.NET Core).

```csharp
public sealed class CorrelationIdMiddleware(RequestDelegate next, ILogger<CorrelationIdMiddleware> logger)
{
    private const string Header = "X-Correlation-ID";
    private static readonly SearchValues<char> Allowed =
        SearchValues.Create("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.:");

    public async Task InvokeAsync(HttpContext context)
    {
        string? inbound = context.Request.Headers[Header];
        var id = inbound is { Length: > 0 and <= 128 } && !inbound.AsSpan().ContainsAnyExcept(Allowed)
            ? inbound
            : Guid.NewGuid().ToString("N");

        context.Items[Header] = id;
        context.Response.OnStarting(() => { context.Response.Headers[Header] = id; return Task.CompletedTask; });
        Activity.Current?.SetTag("correlation.id", id);

        using (logger.BeginScope(new Dictionary<string, object> { ["CorrelationId"] = id }))
        {
            await next(context);
        }
    }
}
```

**Do: propagate on outgoing calls with one handler.**

```csharp
public sealed class CorrelationIdHandler(IHttpContextAccessor accessor) : DelegatingHandler
{
    protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken ct)
    {
        if (accessor.HttpContext?.Items["X-Correlation-ID"] is string id)
            request.Headers.TryAddWithoutValidation("X-Correlation-ID", id);
        return base.SendAsync(request, ct);
    }
}
// builder.Services.AddHttpClient<OrdersClient>().AddHttpMessageHandler<CorrelationIdHandler>();
```

**Don't:** log the ID by hand in every message (`logger.LogInformation("{Cid} order saved", cid)`), copy `traceparent` manually, or use the correlation ID as an idempotency key.
