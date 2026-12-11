---
name: grpc
title: gRPC services
area: api
version: 1.0.0
target: skill
description: "gRPC services and clients on ASP.NET Core with Grpc.AspNetCore: proto-first contracts, field evolution, deadlines, status codes, interceptors, health checks and streaming. Use when adding or changing .proto files, gRPC services or gRPC clients."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Grpc.AspNetCore", "Grpc.Net.Client", "Grpc.Net.ClientFactory", "Grpc.Tools", "*.proto", "buf.yaml"]
---

# gRPC services

How `.proto` contracts evolve and how gRPC services and clients behave.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `browser_access` | Must browsers or HTTP/JSON clients call the services? | none / grpc-web / json-transcoding | none (native gRPC clients only) |
| `default_deadline` | Deadline for calls whose spec gives none | 5s / 30s / other | 5s (fail fast; raise per method when needed) |
| `max_message_mb` | Largest message a service accepts, in MB | 4 / other | 4 (gRPC default; stream larger data) |

## Rules

- Write the `.proto` first; it is the contract. Generate code with `Grpc.Tools` and never edit generated files.
- Use versioned package names (`company.product.v1`) and set `option csharp_namespace`.
- Never reuse, renumber or retype a field. Put the numbers and names of removed fields in `reserved`. The first enum value is `<ENUM>_UNSPECIFIED = 0`.
- Ship breaking changes (removed RPCs, changed types or meaning, renamed fields used in JSON) in a new package version served side by side.
- Give every RPC its own `XxxRequest` and `XxxResponse` messages, never `google.protobuf.Empty` or a shared message, so fields can be added later.
- Set a deadline on every client call (default {{default_deadline}}). Services pass `context.CancellationToken` to every async call; propagate it downstream with `EnableCallContextPropagation()` on clients created by `AddGrpcClient<T>()`.
- Create clients with `Grpc.Net.ClientFactory`; never create a `GrpcChannel` per call.
- Fail with `RpcException` and the precise status: `InvalidArgument`, `NotFound`, `AlreadyExists`, `FailedPrecondition`, `Unauthenticated` versus `PermissionDenied`, `ResourceExhausted` for throttling, `Unavailable` for transient faults. `Internal` and `Unknown` mean bugs.
- Return field-level validation errors as a rich status (`Grpc.StatusProto`, `Google.Rpc.BadRequest`). Keep `EnableDetailedErrors` off outside development and never put exception text in status messages.
- Put logging, metrics, exception mapping and auth context in interceptors (`AddGrpc(o => o.Interceptors.Add<T>())`), not in service methods.
- Require authorization on every service (`[Authorize]` or `MapGrpcService<T>().RequireAuthorization()`).
- Expose the standard health service with `Grpc.AspNetCore.HealthChecks` (`AddGrpcHealthChecks()`, `MapGrpcHealthChecksService()`).
- Set `MaxReceiveMessageSize` to {{max_message_mb}} MB; send larger or unbounded data as a stream.
- In streams, await every `WriteAsync`, write from one task at a time (fan in through a `Channel<T>`) and stop when the token is cancelled.
- Retry only idempotent methods, and only on `Unavailable` (service config `RetryPolicy`; see `resilience`).
- (browser_access=grpc-web) Add `Grpc.AspNetCore.Web` (`UseGrpcWeb()`, `EnableGrpcWeb()`) and expose `Grpc-Status`, `Grpc-Message` and `Grpc-Status-Details-Bin` through CORS.
- (browser_access=json-transcoding) Add `Microsoft.AspNetCore.Grpc.JsonTranscoding` (`AddJsonTranscoding()`) with `google.api.http` annotations; the HTTP mapping follows `rest-api`.

## Review checklist

- [ ] No field number is reused or changed; removed fields are `reserved`; breaking changes use a new package version.
- [ ] Every client call has a deadline; services pass `context.CancellationToken`.
- [ ] Failures use precise status codes without exception text.
- [ ] Cross-cutting concerns are interceptors; services require authorization.
- [ ] Streams await writes and stop on cancellation.

## Verification

- Integration tests call services through `WebApplicationFactory<TProgram>` (`GrpcChannel.ForAddress` with `HttpHandler = factory.Server.CreateHandler()`), including status codes and an exceeded deadline.
- `buf lint` and `buf breaking --against '.git#branch=main'` in CI (optional).
