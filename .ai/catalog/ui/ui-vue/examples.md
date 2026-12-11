# Vue single-file components – examples

**Do: typed props, emits, `v-model` and computed filtering** (Vue 3.5+).

```vue
<script setup lang="ts">
import { computed, useId } from 'vue';

const { orders, pageSize = 20 } = defineProps<{ orders: Order[]; pageSize?: number }>();
const emit = defineEmits<{ select: [id: string] }>();
const query = defineModel<string>('query', { default: '' });
const inputId = useId();

const visible = computed(() =>
  orders.filter((o) => o.customer.includes(query.value)).slice(0, pageSize));
</script>

<template>
  <label :for="inputId">Search</label>
  <input :id="inputId" v-model="query" type="search" />
  <ul>
    <li v-for="order in visible" :key="order.id">
      <button type="button" @click="emit('select', order.id)">{{ order.customer }}</button>
    </li>
  </ul>
</template>
```

**Do: a setup store read with `storeToRefs`** (Pinia).

```ts
export const useCartStore = defineStore('cart', () => {
  const items = ref<CartItem[]>([]);
  const total = computed(() => items.value.reduce((sum, i) => sum + i.price, 0));
  function add(item: CartItem) { items.value.push(item); }
  return { items, total, add };
});
// const cart = useCartStore(); const { items, total } = storeToRefs(cart); cart.add(item);
```

**Don't:**

```vue
<li v-for="(o, i) in orders" v-if="o.active" :key="i" v-html="o.note"></li>
<!-- watch(() => props.orders, (v) => (local.value = v)) copies state; props.orders.push(x) mutates a prop -->
```
