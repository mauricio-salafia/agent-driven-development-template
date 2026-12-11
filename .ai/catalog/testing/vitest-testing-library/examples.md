# Vitest and Testing Library – examples

**Do: setup file with matchers, cleanup and MSW** (Vitest, React Testing Library, MSW 3).

```ts
// vitest.setup.ts (listed in test.setupFiles)
import '@testing-library/jest-dom/vitest';
import { cleanup } from '@testing-library/react';
import { afterAll, afterEach, beforeAll } from 'vitest';
import { server } from './src/mocks/node'; // export const server = setupServer(...handlers)

beforeAll(() => server.listen({ onUnhandledFrame: 'error' }));
afterEach(() => { cleanup(); server.resetHandlers(); });
afterAll(() => server.close());
```

**Do: role queries, user-event and an awaited result.**

```tsx
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { http, HttpResponse } from 'msw/http';
import { expect, test } from 'vitest';
import { server } from '../mocks/node';
import { SaveForm } from './SaveForm';

test('S1-AC2 shows an error when saving fails', async () => {
  server.use(http.post('/api/drafts', () => HttpResponse.json({}, { status: 500 })));
  const user = userEvent.setup();
  render(<SaveForm />);

  await user.type(screen.getByLabelText('Title'), 'Draft');
  await user.click(screen.getByRole('button', { name: 'Save' }));

  expect(await screen.findByRole('alert')).toHaveTextContent('Could not save');
  expect(screen.getByRole('button', { name: 'Save' })).toBeEnabled();
});
```

**Don't:** `container.querySelector('.btn-primary')`, `fireEvent.click(button)` for a normal click, `await new Promise(r => setTimeout(r, 500))`, or `vi.mock('./api')` inside a test body.
