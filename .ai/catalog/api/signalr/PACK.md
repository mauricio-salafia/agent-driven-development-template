---
name: signalr
title: ASP.NET Core SignalR
area: api
version: 1.0.0
target: skill
description: "Real-time messaging with ASP.NET Core SignalR: typed hubs, authorization, user identity, groups, reconnection, message limits and scale-out. Use when adding or changing hubs, hub methods, server pushes or SignalR clients."
requires: []
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Microsoft.AspNetCore.SignalR", "@microsoft/signalr", "Microsoft.AspNetCore.SignalR.Client", "MapHub<", "IHubContext<"]
---

# ASP.NET Core SignalR

How hubs, server pushes and SignalR clients are built and secured.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `scale_out` | How do several server instances share connections? | none / redis / azure-signalr | none (single instance; decide before scaling out) |
| `max_message_kb` | Largest message a client may send, in KB | 32 / other | 32 (SignalR default) |

## Rules

- Use strongly typed hubs (`Hub<IOrderClient>`) with client methods declared in an interface; never call `SendAsync("methodName")` with string names.
- Push from outside hubs through `IHubContext<THub, TClient>`.
- Keep no state in hub fields: a hub instance lives for one invocation.
- Keep hub methods short: validate the arguments, delegate to an application service, return. Queue long work (see `background-workers`) and push the result later; a client's invocations run one at a time by default.
- Require authorization on every hub (`[Authorize]` on the class or `RequireAuthorization()` on `MapHub`) and add policies on sensitive methods.
- Take the caller's identity only from `Context.UserIdentifier` and `Context.User`; never trust a user ID, tenant or role passed as an argument. Customize the user ID with `IUserIdProvider`.
- Authorize before `Groups.AddToGroupAsync`. Groups are not a security boundary: remove connections when access is revoked.
- Re-join groups after a reconnect from server-side data; membership is not kept across connections.
- Send per-user messages with `Clients.User(userId)` rather than tracking connection IDs.
- Browsers send tokens for WebSockets and Server-Sent Events in the `access_token` query string. Read it only for hub paths (`JwtBearerEvents.OnMessageReceived`) and keep query strings of hub requests out of logs.
- Keep `MaximumReceiveMessageSize` at {{max_message_kb}} KB; send large data over HTTP and push only an ID.
- Keep `EnableDetailedErrors` off outside development; throw `HubException` for messages the client may see.
- Reconnect clients automatically (`withAutomaticReconnect()` / `WithAutomaticReconnect()`) and reload state over HTTP after a reconnect: messages sent while disconnected are lost. Stateful reconnect (`AllowStatefulReconnects`, .NET 8+) covers only brief drops.
- (scale_out=none) Run one server instance.
- (scale_out=redis) Use `Microsoft.AspNetCore.SignalR.StackExchangeRedis` (`AddStackExchangeRedis(…)` with a `ChannelPrefix` per app) and enable sticky sessions on the load balancer.
- (scale_out=azure-signalr) Use Azure SignalR Service (`Microsoft.Azure.SignalR`, `AddAzureSignalR()`).

## Review checklist

- [ ] Hubs are strongly typed and require authorization.
- [ ] No identity, tenant or role is read from method arguments.
- [ ] Hub methods return quickly; long work is queued.
- [ ] Group joins are authorized on the server and restored after reconnects.
- [ ] Message size and detailed-error settings match the rules.
- [ ] Clients reconnect and reload state.

## Verification

- Unit tests for hub methods with a mocked `IHubCallerClients<TClient>` and `HubCallerContext`.
- Integration tests connect a `HubConnection` to `WebApplicationFactory<TProgram>` (`HttpMessageHandlerFactory = _ => server.CreateHandler()`, long polling transport), including an unauthenticated connection that is rejected.
