# REST API design – examples

**Do: a validation error as Problem Details (RFC 9457).**

```http
POST /purchase-orders HTTP/1.1
Content-Type: application/json

{"supplierId": "", "lines": []}

HTTP/1.1 400 Bad Request
Content-Type: application/problem+json

{
  "type": "https://tools.ietf.org/html/rfc9110#section-15.5.1",
  "title": "One or more validation errors occurred.",
  "status": 400,
  "errors": {
    "supplierId": ["The supplierId field is required."],
    "lines": ["At least one line is required."]
  },
  "traceId": "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01"
}
```

**Do: page with a bounded limit and a stable sort.**

```http
GET /purchase-orders?status=open&sort=-createdAt&offset=40&limit=20 HTTP/1.1

HTTP/1.1 200 OK
Content-Type: application/json

{
  "items": [{ "id": "po-1042", "status": "open", "createdAt": "2026-03-01T14:30:00Z" }],
  "totalCount": 57
}
```

**Don't:** return `200` with `{"success": false}`, answer a creation with `200` and no `Location`, return an exception message or stack trace in the body, use `POST /getOrders` or `/PurchaseOrder`, or serve an unpaged `GET /purchase-orders`.
