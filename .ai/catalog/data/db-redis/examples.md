# Redis – examples

**Do: one shared multiplexer that tolerates a slow start.**

```csharp
builder.Services.AddSingleton<IConnectionMultiplexer>(_ =>
{
    // For example "cache.internal:6380,ssl=true,user=sales-api,password=<from secret store>"
    var options = ConfigurationOptions.Parse(builder.Configuration.GetConnectionString("Redis")!);
    options.AbortOnConnectFail = false;
    return ConnectionMultiplexer.Connect(options);
});
```

**Do: versioned key with an expiry.**

```csharp
IDatabase db = multiplexer.GetDatabase();
var key = $"sales:customer:v2:{customerId}";
await db.StringSetAsync(key, JsonSerializer.Serialize(customer), TimeSpan.FromMinutes(10));
```

**Do: an atomic fixed-window rate limit with Lua.**

```csharp
const string Script = """
    local count = redis.call('INCR', KEYS[1])
    if count == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end
    return count
    """;
var count = (long)await db.ScriptEvaluateAsync(Script,
    new RedisKey[] { $"sales:ratelimit:v1:{clientId}" }, new RedisValue[] { 60 });
```

**Don't:** call `ConnectionMultiplexer.Connect(...)` in a request handler, delete keys with `server.Keys(pattern: "sales:*")`, or publish order events with `subscriber.PublishAsync(...)` when they must not be lost.
