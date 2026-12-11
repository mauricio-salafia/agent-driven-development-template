# Error handling – examples

**Do: one global handler.**

```csharp
internal sealed class GlobalExceptionHandler(
    IProblemDetailsService problemDetails, ILogger<GlobalExceptionHandler> logger) : IExceptionHandler
{
    public async ValueTask<bool> TryHandleAsync(
        HttpContext context, Exception exception, CancellationToken ct)
    {
        // .NET 10+: the middleware does not log exceptions handled here.
        logger.LogError(exception, "Unhandled exception for {Method} {Path}",
            context.Request.Method, context.Request.Path);

        context.Response.StatusCode = StatusCodes.Status500InternalServerError;
        return await problemDetails.TryWriteAsync(new()
        {
            HttpContext = context,
            Exception = exception,
            ProblemDetails = { Title = "An unexpected error occurred." },
        });
    }
}

// Program.cs
builder.Services.AddProblemDetails();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();
app.UseExceptionHandler();
```

**Do: a narrow catch with a filter.**

```csharp
try { return await _client.GetFromJsonAsync<Rate>(uri, ct); }
catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.NotFound) { return null; }
```

**Don't**

```csharp
catch (Exception ex) { _logger.LogError(ex, "Failed"); throw ex; } // logs twice, loses stack
catch { } // swallows
```
