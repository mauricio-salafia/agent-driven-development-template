# TypeScript conventions – examples

**Do: `as const` object, exhaustive switch, narrowing `unknown`.**

```ts
import type { Order } from './order';

export const OrderStatus = { Draft: 'draft', Paid: 'paid', Shipped: 'shipped' } as const;
export type OrderStatus = (typeof OrderStatus)[keyof typeof OrderStatus];

export function statusLabel(status: OrderStatus): string {
  switch (status) {
    case OrderStatus.Draft: return 'Draft';
    case OrderStatus.Paid: return 'Paid';
    case OrderStatus.Shipped: return 'Shipped';
    default: {
      const unreachable: never = status;
      throw new Error(`Unknown status: ${String(unreachable)}`);
    }
  }
}

export function isOrder(value: unknown): value is Order {
  return typeof value === 'object' && value !== null && 'id' in value;
}
```

**Do: typed flat config** (`eslint.config.mjs`).

```js
import { defineConfig } from 'eslint/config';
import tseslint from 'typescript-eslint';
import prettier from 'eslint-config-prettier';

export default defineConfig({
  files: ['**/*.{ts,tsx}'],
  extends: [tseslint.configs.recommendedTypeChecked, prettier],
  languageOptions: { parserOptions: { projectService: true } },
  rules: {
    '@typescript-eslint/switch-exhaustiveness-check': 'error',
    '@typescript-eslint/no-non-null-assertion': 'error',
  },
});
```

**Don't**

```ts
export default async function load(id: any) {  // default export, any
  fetch('/api/audit', { method: 'POST' });       // floating promise
  const res = await fetch(`/api/orders/${id}`);
  return (await res.json()) as Order;            // cast instead of narrowing
}
```
