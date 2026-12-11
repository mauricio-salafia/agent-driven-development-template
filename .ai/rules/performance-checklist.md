# Performance checklist (planner, implementer, code-reviewer)

Report evidence-based problems or well-known anti-patterns. Measure before optimising; do not speculate. The packs tagged in the plan add the stack-specific items (for example render loops and `Virtualize` in `ui-blazor`, memoisation in `ui-react-typescript`, N+1 queries and tracking in `ef-core`).

## Rendering and UI

- [ ] UI updates only when state changed; no re-render loops or expensive work on every render.
- [ ] Lists have stable keys; large lists are virtualised or paged.
- [ ] Inputs that trigger work (search, resize, scroll) are debounced or throttled.
- [ ] Calls across a boundary (JS interop, IPC, network) are batched, not made per item or per render.

## Data access and I/O

- [ ] No N+1 queries or calls in loops; queries select only needed columns and rows, and are paged.
- [ ] Queries are backed by indexes for their filters and sort order (the migration adds them).
- [ ] Payloads are bounded; large results stream or page.

## Async, resources and memory

- [ ] No blocking on async work (`.Result`, `.Wait()`, sync-over-async, busy waits); cancellation flows to I/O and is honoured.
- [ ] Subscriptions, listeners, timers, connections and disposable objects are released when their owner ends.
- [ ] HTTP clients and connections are pooled through the platform's factory, not created per call.
- [ ] Caches have size limits and expiry.

## Payload and startup

- [ ] New dependencies are justified by size and startup cost; bundle or trimming impact is considered.
- [ ] Static assets are cache-friendly, compressed and not duplicated.
