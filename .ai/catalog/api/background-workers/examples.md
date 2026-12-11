# Background workers – examples

**Do: a periodic worker with a scope per run and per-run error handling.**

```csharp
public sealed class InvoiceReminderWorker(
    IServiceScopeFactory scopes, TimeProvider time, ILogger<InvoiceReminderWorker> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromMinutes(5), time);
        while (await timer.WaitForNextTickAsync(stoppingToken))
        {
            try
            {
                await using var scope = scopes.CreateAsyncScope();
                var reminders = scope.ServiceProvider.GetRequiredService<IInvoiceReminderService>();
                await reminders.SendDueRemindersAsync(stoppingToken);   // idempotent
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "Invoice reminder run failed");
            }
        }
    }
}
```

**Don't: a captured scoped service, no token and a swallowed host failure.**

```csharp
public sealed class Worker(AppDbContext db) : BackgroundService       // scoped service in a singleton
{
    protected override async Task ExecuteAsync(CancellationToken _)
    {
        while (true)
        {
            foreach (var invoice in db.Invoices.ToList()) Send(invoice);   // no token, no idempotency
            await Task.Delay(300_000);
        }
    }
}
// builder.Services.Configure<HostOptions>(o =>
//     o.BackgroundServiceExceptionBehavior = BackgroundServiceExceptionBehavior.Ignore);
```
