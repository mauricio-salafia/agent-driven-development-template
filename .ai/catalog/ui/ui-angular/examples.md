# Angular components – examples

**Do: signal inputs, derived state, built-in control flow** (v22+, OnPush by default).

```ts
@Component({
  selector: 'app-order-list',
  imports: [CurrencyPipe],
  template: `
    <ul>
      @for (order of visible(); track order.id) {
        <li [class.overdue]="order.overdue">
          <button type="button" (click)="selected.emit(order.id)">
            {{ order.customer }} {{ order.total | currency }}
          </button>
        </li>
      } @empty {
        <li>No orders match "{{ filter() }}".</li>
      }
    </ul>
  `,
})
export class OrderList {
  private readonly api = inject(OrderApi);
  readonly filter = input('');
  readonly selected = output<string>();
  protected readonly orders = toSignal(this.api.list(), { initialValue: [] as Order[] });
  protected readonly visible = computed(() =>
    this.orders().filter((o) => o.customer.includes(this.filter())));
}
```

**Don't:**

```ts
@Input() filter = '';                                   // decorator input
constructor(private api: OrderApi) {}                   // constructor injection
this.api.changes$.subscribe((o) => (this.orders = o));  // never unsubscribed
this.html = this.sanitizer.bypassSecurityTrustHtml(comment.body);
```

```html
<li *ngFor="let o of orders; let i = index" [ngClass]="{ overdue: o.overdue }">
```
