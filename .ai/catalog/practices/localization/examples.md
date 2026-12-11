# Localization – examples

**Do: localized text with placeholders, culture-aware display, invariant storage.**

```csharp
builder.Services.AddLocalization(o => o.ResourcesPath = "Resources");
app.UseRequestLocalization(new RequestLocalizationOptions()
    .SetDefaultCulture("en-US")
    .AddSupportedCultures("en-US", "de-DE", "fr-FR")
    .AddSupportedUICultures("en-US", "de-DE", "fr-FR"));

public sealed class OrderSummary(IStringLocalizer<OrderSummary> text)
{
    // Resource value: "{0} ordered on {1}"
    public string Describe(Order order, TimeZoneInfo userZone) =>
        text["Orders.Summary.Placed", order.Customer,
            TimeZoneInfo.ConvertTime(order.PlacedAtUtc, userZone).ToString("d", CultureInfo.CurrentCulture)];
}

var csvLine = string.Create(CultureInfo.InvariantCulture, $"{order.Id},{order.Total},{order.PlacedAtUtc:O}");
```

**Do: plurals and money in TypeScript.**

```ts
// en.json: { "cart.items_one": "{{count}} item", "cart.items_other": "{{count}} items" }
t("cart.items", { count });
new Intl.NumberFormat(locale, { style: "currency", currency: order.currency }).format(order.total);
```

**Don't**

```csharp
var message = "Order " + id + " has " + count + (count == 1 ? " item" : " items"); // concatenation, English plural
var price = decimal.Parse(input);                                                 // culture-dependent parsing of stored data
```
