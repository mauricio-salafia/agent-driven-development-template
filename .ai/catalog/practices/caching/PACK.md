---
name: caching
title: Caching
area: practices
version: 1.0.0
target: skill
description: "Data caching (IMemoryCache, IDistributedCache, HybridCache) and HTTP response caching (output caching, Cache-Control, ETag) with safe keys, expiration and invalidation. Use when adding a cache, changing cached data or tuning slow reads."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["IMemoryCache", "IDistributedCache", "HybridCache", "Microsoft.Extensions.Caching.Hybrid", "AddOutputCache", "ResponseCache"]
---

# Caching

How data and responses are cached without serving stale, leaked or unbounded data.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `data_cache` | Which data cache? | hybrid / memory / distributed / none | hybrid (two levels, stampede protection, tags) |
| `response_cache` | How are HTTP responses cached? | none / output / http-headers | http-headers (clients and proxies cache, no server state) |

## Rules

- Cache only after measuring a slow or expensive read, and record the expected hit rate and acceptable staleness in the spec.
- Use cache-aside: read from the cache, on a miss load from the source and store. The source of truth stays the database or service.
- Give every entry an explicit expiration; never cache without one.
- Build keys from a versioned prefix and typed parts (`orders:v2:{tenantId}:{orderId}`). Bump the version when the cached shape changes.
- Include the tenant and, for per-user data, the user in the key. Never build keys from raw, unbounded user input.
- Never put secrets, tokens or unencrypted personal data in a shared or distributed cache.
- Invalidate or update the entry in the same code path that writes the source, after the write succeeds.
- Protect against stampedes: one caller loads a missing key while the others wait.
- Treat a cache failure as a miss: log it and read from the source; never fail the request.
- (data_cache=hybrid) Use `HybridCache.GetOrCreateAsync` (package `Microsoft.Extensions.Caching.Hybrid`) with `HybridCacheEntryOptions.Expiration` and `LocalCacheExpiration`; invalidate with `RemoveAsync` or tags and `RemoveByTagAsync`. Keep values below `MaximumPayloadBytes` (1 MB by default).
- (data_cache=memory) Use a dedicated `MemoryCache` with `SizeLimit`; set `Size` and an expiration on every entry; guard loads with a per-key `SemaphoreSlim`.
- (data_cache=distributed) Use `IDistributedCache` with `DistributedCacheEntryOptions` expiration, a serializer with explicit contracts and a distributed lock or short-lived "loading" marker against stampedes.
- (response_cache=output) Use `AddOutputCache`/`UseOutputCache` and `.CacheOutput(policy)` with explicit `Expire`, `SetVaryByQuery`/`SetVaryByHeader` and tags evicted with `IOutputCacheStore.EvictByTagAsync` on writes. Authenticated responses are not cached by default; keep it that way unless the key varies by user.
- (response_cache=http-headers) Set `Cache-Control` on every GET response (`no-store` for personal data, `private` or `public` with `max-age` otherwise) and an `ETag`; answer a matching `If-None-Match` with 304 (RFC 9110, RFC 9111).
- Expose hit and miss counts as metrics (see `observability`).

## Spec inputs

- Per cached item: key format, expiration, maximum size, invalidation trigger and acceptable staleness.

## Review checklist

- [ ] Every new entry has an expiration and a versioned key.
- [ ] Tenant or user is in the key for scoped data.
- [ ] No secrets or unencrypted personal data in shared caches.
- [ ] Every write path that changes cached data invalidates it.
- [ ] Personal responses send `Cache-Control: no-store` or `private`.

## Verification

- Tests: a second read is served from the cache; a write invalidates it; two users or tenants never see each other's entry.
- Load test (optional) shows the hit rate and no stampede on expiry.
- Review the hit-rate metric after release and remove caches with a low hit rate.
