# React with TypeScript – examples

**Do: derive during render, clean up effects, key by ID.**

```tsx
type OrderListProps = { orders: Order[]; filter: string; onSelect: (id: string) => void };

export function OrderList({ orders, filter, onSelect }: OrderListProps) {
  const visible = orders.filter((o) => o.customer.includes(filter));
  return (
    <ul>
      {visible.map((o) => (
        <li key={o.id}><button type="button" onClick={() => onSelect(o.id)}>{o.customer}</button></li>
      ))}
    </ul>
  );
}

function useOrderEvents(orderId: string, onUpdate: (order: Order) => void) {
  const handleUpdate = useEffectEvent(onUpdate); // React 19.2+
  useEffect(() => {
    const source = new EventSource(`/api/orders/${orderId}/events`);
    source.onmessage = (e) => handleUpdate(JSON.parse(e.data));
    return () => source.close();
  }, [orderId]);
}
```

**Do: let the query library own server data** (TanStack Query).

```tsx
const { data, isPending, error } = useQuery({
  queryKey: ['orders', { status }],
  queryFn: ({ signal }) => fetchOrders(status, signal),
});
```

**Don't:**

```tsx
const [visible, setVisible] = useState<Order[]>([]);
useEffect(() => setVisible(orders.filter((o) => o.customer.includes(filter))), [orders]); // derived state, missing dep
{visible.map((o, i) => <li key={i}>{o.customer}</li>)}
<div dangerouslySetInnerHTML={{ __html: comment.body }} />
```
