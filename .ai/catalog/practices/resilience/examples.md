# Resilience – examples

**Do: standard handler, tuned, no retries for unsafe methods.**

```csharp
builder.Services.AddHttpClient<PaymentsClient>(c => c.BaseAddress = new Uri("https://payments.example"))
    .AddStandardResilienceHandler(options =>
    {
        options.TotalRequestTimeout.Timeout = TimeSpan.FromSeconds(10);
        options.AttemptTimeout.Timeout = TimeSpan.FromSeconds(3);
        options.CircuitBreaker.SamplingDuration = TimeSpan.FromSeconds(30);
        options.Retry.MaxRetryAttempts = 3;
        options.Retry.DisableForUnsafeHttpMethods();
    });
```

**Do: a named pipeline for a non-HTTP dependency.**

```csharp
builder.Services.AddResiliencePipeline("blob-storage", pipeline => pipeline
    .AddTimeout(TimeSpan.FromSeconds(10))
    .AddRetry(new RetryStrategyOptions
    {
        ShouldHandle = new PredicateBuilder().Handle<TimeoutRejectedException>(),
        BackoffType = DelayBackoffType.Exponential,
        UseJitter = true,
        MaxRetryAttempts = 3,
    }));
```

**Don't**

```csharp
for (var i = 0; i < 5; i++) // hand-made loop around a client that already retries
{
    try { return await _payments.ChargeAsync(request, ct); } // POST retried: double charge
    catch (HttpRequestException) { await Task.Delay(1000, ct); }
}
```
