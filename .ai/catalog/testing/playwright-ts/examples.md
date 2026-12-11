# Playwright Test for TypeScript – examples

**Do: the app starts with the run, no retries, traces kept on failure.**

```ts
// playwright.config.ts
import { defineConfig, devices } from '@playwright/test';

export default defineConfig({
  testDir: './e2e',
  forbidOnly: !!process.env.CI,
  retries: 0,
  use: { baseURL: 'http://localhost:5173', trace: 'retain-on-failure', screenshot: 'only-on-failure' },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }],
  webServer: { command: 'npm run preview -- --port 5173', url: 'http://localhost:5173', reuseExistingServer: !process.env.CI },
});
```

**Do: role locators, web-first assertions and an accessibility scan.**

```ts
import AxeBuilder from '@axe-core/playwright';
import { expect, test } from '@playwright/test';

test('S1-AC2 saving a draft shows a confirmation', async ({ page }) => {
  await page.goto('/drafts/new?template=blank');

  await page.getByLabel('Title').fill('Quarterly report');
  await page.getByRole('button', { name: 'Save' }).click();

  await expect(page.getByRole('status')).toHaveText('Saved');
  await expect(page).toHaveURL(/\/drafts\/\d+$/);
  const scan = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa']).analyze();
  expect(scan.violations).toEqual([]);
});
```

**Don't:**

```ts
await page.locator('div.main > form > button:nth-child(3)').click();
await page.waitForTimeout(2000);
expect(await page.locator('#status').textContent()).toBe('Saved');
```
