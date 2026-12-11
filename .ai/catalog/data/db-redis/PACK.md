---
name: db-redis
title: Redis
area: data
version: 1.0.0
target: skill
description: "Connection, key design, expiry, atomicity and safety rules for Redis with StackExchange.Redis. Use when adding Redis keys, caches, locks, rate limits, streams or Pub/Sub, or configuring the Redis connection."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review]
detect: ["StackExchange.Redis", "IConnectionMultiplexer", "Microsoft.Extensions.Caching.StackExchangeRedis", "redis:"]
---

# Redis

Rules for using Redis through StackExchange.Redis: connection, keys, expiry, atomic changes and messaging limits. Cache strategy is in `caching`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `role` | What is Redis used for? | cache-only / cache-and-coordination / system-of-record | cache-only (all data can be rebuilt from the source) |
| `key_prefix` | Prefix for every key of this application | short application name / other | short application name (keeps shared instances apart) |

## Rules

- Register one `IConnectionMultiplexer` as a singleton, created once at startup; never connect per request or per operation. Call `GetDatabase()` where needed; it is cheap.
- Set `abortConnect=false` (`AbortOnConnectFail = false`) so the application starts while Redis is unreachable and reconnects in the background.
- Connect with TLS (`ssl=true`) and authenticate with an ACL user and password (`user=`, `password=`) from the secret store.
- Name keys `{{key_prefix}}:<entity>:v<n>:<id>` (for example `{{key_prefix}}:customer:v2:42`); increase `v<n>` when the stored shape changes.
- Separate applications by key prefix, not by database number; Redis Cluster supports only database 0.
- (role!=system-of-record) Set an expiry on every key when you write it (`StringSetAsync(key, value, expiry)`); never write a key without one.
- (role=cache-only) Configure `maxmemory` with an evicting policy such as `allkeys-lru`, and treat every read as a possible miss (see `caching`).
- (role=system-of-record) Enable AOF persistence and replicas, set `maxmemory-policy noeviction`, and back up the data; give keys an expiry only when the data really expires.
- Never use `KEYS` or `IServer.Keys()` in application code. Track keys you need to find in a set, or scan with `SCAN` only in maintenance tools, preferably on a replica.
- Keep values small (kilobytes, not megabytes) and split large hashes, lists, sets and sorted sets. Do not read big collections whole (`HGETALL`, `SMEMBERS`, `LRANGE 0 -1`); use `HSCAN` / `SSCAN` or bounded ranges.
- Spread load on hot keys, for example with a short local cache in front of them (see `caching`).
- Make multi-step changes atomic with a Lua script (`ScriptEvaluateAsync`) or a transaction with conditions (`CreateTransaction` and `AddCondition`); never read, modify and write back with separate calls.
- (role=cache-and-coordination) Take locks with `LockTakeAsync(key, token, expiry)` using a unique token and an expiry, and release them with `LockReleaseAsync(key, token)`. Use them to avoid duplicate work, not as the only guard of correctness; keep a database constraint or concurrency token as well.
- (role=cache-and-coordination) Implement rate limits as counters with `INCR` and `EXPIRE` in one Lua script.
- Do not use Pub/Sub for messages that must not be lost; it delivers at most once to connected subscribers. Use Redis Streams with consumer groups or a message broker (see `messaging`).

## Review checklist

- [ ] One shared multiplexer; no new connections per operation.
- [ ] New keys follow the naming pattern and have an expiry where the role requires it.
- [ ] No `KEYS`, `IServer.Keys()` or whole reads of big collections in request paths.
- [ ] Multi-step changes are atomic (Lua script or conditional transaction).
- [ ] No Pub/Sub for messages that must not be lost.

## Verification

- Integration tests against a real Redis (see `testcontainers`) that assert values and expiry (`KeyTimeToLiveAsync`).
- `INFO keyspace` on a test instance: in cache roles, `expires` equals `keys`.
- (optional) `redis-cli --bigkeys`, `redis-cli --hotkeys` (needs an LFU `maxmemory-policy`) and `SLOWLOG GET` on a production-like instance.
