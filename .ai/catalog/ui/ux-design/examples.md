# UX design rules – examples

**Do: name the object and the consequence in a destructive confirmation.**

| | Title | Body | Buttons |
|---|---|---|---|
| Do | Delete invoice INV-1042? | The invoice and its 3 payments are removed. This cannot be undone. | **Delete invoice** · Cancel (focused) |
| Don't | Are you sure? | | OK · Cancel |

**Do: an error summary that links to the fields, and logical properties.**

```html
<div class="error-summary" tabindex="-1" aria-labelledby="summary-title"> <!-- focused on submit -->
  <h2 id="summary-title">2 problems with your details</h2>
  <ul>
    <li><a href="#email">Enter an email address, like name@example.com</a></li>
    <li><a href="#postcode">Enter a postcode</a></li>
  </ul>
</div>
<label for="email">Email</label>
<input id="email" type="email" autocomplete="email" aria-invalid="true" aria-describedby="email-error" />
<p id="email-error">Enter an email address, like name@example.com</p>
```

```css
.error-summary { border-inline-start: 4px solid var(--color-danger); padding-inline: var(--space-3); }
/* box-shadow is removed in forced colors; the transparent outline then becomes visible */
button:focus-visible { box-shadow: 0 0 0 3px var(--color-focus); outline: 2px solid transparent; }
```

**Do: delay the spinner so fast responses never flash** (TypeScript).

```ts
async function withLoading<T>(work: Promise<T>, show: () => void, hide: () => void, delayMs = 300) {
  const timer = setTimeout(show, delayMs);
  try { return await work; } finally { clearTimeout(timer); hide(); }
}
```

**Don't:** placeholder-only labels, `margin-left` for indentation, an error toast that disappears after 3 seconds, or a spinner that replaces content already on screen.
