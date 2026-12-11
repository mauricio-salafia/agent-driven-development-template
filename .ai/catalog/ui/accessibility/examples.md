# Accessibility – examples

**Do: scan each page state with axe in Playwright** (TypeScript, `@axe-core/playwright`).

```ts
import { test, expect } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

const tags = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'];

test('checkout form with errors has no axe violations', async ({ page }) => {
  await page.goto('/checkout');
  await page.getByRole('button', { name: 'Place order' }).click();
  const results = await new AxeBuilder({ page }).withTags(tags).analyze();
  expect(results.violations).toEqual([]);
  // serious-critical: results.violations.filter((v) => v.impact === 'serious' || v.impact === 'critical')
});
```

**Do: the same in .NET** (`Deque.AxeCore.Playwright`, NUnit `PageTest`).

```csharp
await Page.GotoAsync("/checkout");
AxeResult result = await Page.RunAxe(new AxeRunOptions
{
    RunOnly = new RunOnlyOptions { Type = "tag", Values = ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa"] },
});
Assert.That(result.Violations, Is.Empty);
```

**Do: a live region that exists before its text changes.**

```html
<p role="status" id="cart-status"></p>
<!-- later, from script: cartStatus.textContent = '3 items in your cart'; -->
<button type="button" aria-label="Remove Blue mug from cart"><svg aria-hidden="true">…</svg></button>
```

**Don't:** `<div onclick="save()">Save</div>`, `outline: none` without a replacement focus style, a live region inserted together with its message, or `tabindex="3"`.
