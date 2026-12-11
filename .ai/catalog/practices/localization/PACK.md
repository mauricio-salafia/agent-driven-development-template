---
name: localization
title: Localization
area: practices
version: 1.0.0
target: skill
description: "Translated text with IStringLocalizer and resx or a front-end i18n library, plural rules, culture-aware formatting, invariant machine formats and UTC times. Use when adding user-visible text, formatting dates, numbers or money, or supporting another language."
requires: []
conflicts: []
stages: [story, tech-spec, implement, code-review, tests]
detect: ["IStringLocalizer", "AddLocalization", "UseRequestLocalization", "**/*.resx", "i18next", "react-intl", "@angular/localize", "vue-i18n"]
---

# Localization

How user-visible text, formats and times adapt to the user's language and region. Right-to-left layout rules live in `ux-design`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `front_end` | Which front-end i18n library? | none / i18next / react-intl / angular-i18n / vue-i18n | none (.NET only, Blazor included) |
| `key_style` | How are resource keys named? | semantic / source-text | semantic (stable when wording changes) |

## Rules

- Take every user-visible string (UI, e-mail, notifications, validation messages) from resources: `IStringLocalizer<T>` with `.resx` files under the `ResourcesPath` set in `AddLocalization`.
- Never build a sentence by concatenation; use one resource with placeholders (`"{0} ordered {1}"`) so translators can reorder words.
- Never choose plural forms with `count == 1`; select by CLDR plural category (`one`, `few`, `many`, `other`). In .NET use one key per category or an ICU MessageFormat library (package `MessageFormat`, optional).
- Format dates, numbers and money for display with the current culture (`ToString("d", CultureInfo.CurrentCulture)`; `Intl.DateTimeFormat`, `Intl.NumberFormat` in TypeScript). Store the ISO 4217 currency code with every amount; never derive the currency from the culture.
- Use `CultureInfo.InvariantCulture` and ISO 8601 (`"O"`) for machine formats: JSON, files, URLs, keys and parsing of stored values. Compare identifiers with `StringComparison.Ordinal` or `OrdinalIgnoreCase`.
- Store and exchange times in UTC (`DateTimeOffset` or ISO 8601 with offset); convert to the user's IANA time zone only for display.
- Resolve the culture as user setting, then `Accept-Language`, then the default, with `UseRequestLocalization` and explicit `SupportedCultures` (formats) and `SupportedUICultures` (text).
- Do not localize log messages, metric names, error codes or developer exception messages.
- Keep `InvariantGlobalization` off in localized apps; in Blazor WebAssembly set `BlazorWebAssemblyLoadAllGlobalizationData` when users can switch culture.
- (key_style=semantic) Name keys `<Feature>.<Element>.<Purpose>` (`Orders.CancelDialog.Title`).
- (key_style=source-text) Use the neutral-language text as the key; change the key when the source text changes.
- (front_end=i18next) Use `t("key", { count })` with `_one`/`_other` (and other CLDR) key suffixes.
- (front_end=react-intl) Use `FormattedMessage` or `intl.formatMessage` with an explicit `id` and ICU syntax (`{count, plural, one {# item} other {# items}}`).
- (front_end=angular-i18n) Mark text with `i18n="@@id"` and `$localize`, use ICU plurals, and extract with `ng extract-i18n`.
- (front_end=vue-i18n) Use `t("key")` in Composition API mode (`legacy: false`) and pipe-separated plural messages with `t("key", count)`.
- Use pseudo-localization to find hard-coded and truncated text (optional).

## Review checklist

- [ ] No hard-coded user-visible text and no concatenated sentences.
- [ ] Plurals use plural categories, not `count == 1`.
- [ ] Display formatting uses the user's culture; machine formats use the invariant culture.
- [ ] Times are stored in UTC.
- [ ] New keys exist in every supported culture.

## Verification

- Analyzers CA1304, CA1305, CA1310 and CA1311 as warnings.
- Unit test: every supported culture's resource file has the same keys as the neutral one.
- Run the test suite under a non-English culture (for example `de-DE`) to catch culture-dependent parsing.
