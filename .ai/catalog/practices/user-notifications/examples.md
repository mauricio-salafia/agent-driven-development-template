# User notifications – examples

**Do: decide at send time, deduplicate, and send through a queue-fed worker.**

```csharp
public async Task HandleAsync(NotificationRequested request, CancellationToken ct)
{
    var prefs = await preferences.GetAsync(request.UserId, ct);
    if (!prefs.Allows(request.Type, Channel.Email)) return;            // opted out
    if (!request.IsCritical && quietHours.IsActive(prefs.TimeZone, time.GetUtcNow()))
    {
        await scheduler.DeferAsync(request, quietHours.EndsAt(prefs.TimeZone), ct);
        return;
    }

    var id = NotificationId.From(request.EventId, request.Type, request.UserId, Channel.Email);
    if (!await log.TryClaimAsync(id, ct)) return;                      // unique key: already sent

    var message = await templates.RenderAsync(request.Type, prefs.Culture, request.Model, ct);
    await email.SendAsync(message with { IdempotencyKey = id.ToString() }, ct);
}
```

**Do: one-click unsubscribe headers on marketing e-mail** (RFC 8058, both headers covered by DKIM).

```text
List-Unsubscribe: <https://example.com/unsubscribe/opaque-signed-token>
List-Unsubscribe-Post: List-Unsubscribe=One-Click
```

**Don't:** send from the request handler (`await smtp.SendAsync(...)` before `SaveChangesAsync`), put "Your new password is …" or a full IBAN in an SMS, or send the same "order shipped" e-mail again when the event is redelivered.
