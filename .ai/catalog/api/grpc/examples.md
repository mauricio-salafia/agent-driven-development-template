# gRPC services – examples

**Do: evolve a message safely.**

```protobuf
syntax = "proto3";
package acme.purchasing.v1;
option csharp_namespace = "Acme.Purchasing.Grpc.V1";

service PurchaseOrderService {
  rpc GetPurchaseOrder(GetPurchaseOrderRequest) returns (GetPurchaseOrderResponse);
}

message GetPurchaseOrderRequest { string id = 1; }

message GetPurchaseOrderResponse {
  reserved 3;                 // was: string legacy_code = 3;
  reserved "legacy_code";
  string id = 1;
  OrderStatus status = 2;
  string supplier_id = 4;     // added later with a new number
}

enum OrderStatus {
  ORDER_STATUS_UNSPECIFIED = 0;
  ORDER_STATUS_OPEN = 1;
  ORDER_STATUS_CLOSED = 2;
}
```

**Do: a deadline and cancellation on every call.**

```csharp
var response = await client.GetPurchaseOrderAsync(
    new GetPurchaseOrderRequest { Id = id },
    deadline: DateTime.UtcNow.AddSeconds(5),
    cancellationToken: ct);

// Server side: a precise status, no exception text.
throw new RpcException(new Status(StatusCode.NotFound, $"Purchase order {request.Id} was not found."));
```

**Don't:** reuse field number `3` for a new field, change `string id = 1` to `int64 id = 1`, call without a deadline, or `throw new RpcException(new Status(StatusCode.Internal, ex.ToString()))`.
