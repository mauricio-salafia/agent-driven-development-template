# Headless components – examples

**Do: document the keyboard contract** (APG Tabs pattern, automatic activation).

| Key | Action |
|-----|--------|
| `Tab` | Moves focus into the tab list to the selected tab, then to the tab panel |
| `ArrowRight` / `ArrowLeft` | Selects the next / previous tab, wrapping (reversed when `dir="rtl"`) |
| `Home` / `End` | Selects the first / last tab |

**Do: a controlled-or-uncontrolled hook with prop getters and SSR-safe IDs** (React).

```tsx
type DisclosureOptions = { open?: boolean; defaultOpen?: boolean; onOpenChange?: (open: boolean) => void };

export function useDisclosure({ open, defaultOpen = false, onOpenChange }: DisclosureOptions) {
  const [internal, setInternal] = useState(defaultOpen);
  const isOpen = open ?? internal;
  const panelId = useId();
  const setOpen = (next: boolean) => {
    if (open === undefined) setInternal(next);
    onOpenChange?.(next);
  };
  return {
    isOpen,
    getTriggerProps: (props: ComponentPropsWithoutRef<'button'> = {}) => ({
      ...props,
      type: 'button' as const,
      'aria-expanded': isOpen,
      'aria-controls': panelId,
      'data-state': isOpen ? 'open' : 'closed',
      onClick: (e: MouseEvent<HTMLButtonElement>) => {
        props.onClick?.(e);
        if (!e.defaultPrevented) setOpen(!isOpen);
      },
    }),
    getPanelProps: () => ({ id: panelId, hidden: !isOpen, 'data-state': isOpen ? 'open' : 'closed' }),
  };
}
```

**Don't:** ship `className="btn btn-primary"`, overwrite the consumer's `onClick`, generate IDs with `Math.random()`, or make every option in a listbox a separate tab stop.
