# Input validation – examples

**Do: FluentValidation with explicit validation and a field-level 400.**

```csharp
public sealed class CreateCustomerValidator : AbstractValidator<CreateCustomer>
{
    public CreateCustomerValidator()
    {
        RuleFor(x => x.Name).NotEmpty().MaximumLength(100);
        RuleFor(x => x.Email).NotEmpty().EmailAddress().MaximumLength(254);
        RuleFor(x => x.Country).Must(c => Countries.Allowed.Contains(c)).WithMessage("Country is not supported.");
    }
}

app.MapPost("/customers", async (CreateCustomer input, IValidator<CreateCustomer> validator,
    CustomerService service, CancellationToken ct) =>
{
    input = input.Normalise(); // record method: Name?.Trim() ?? "", Email?.Trim().ToLowerInvariant() ?? ""
    var result = await validator.ValidateAsync(input, ct);
    if (!result.IsValid)
        return Results.ValidationProblem(result.ToDictionary());
    return Results.Ok(await service.CreateAsync(input, ct));
});
```

**Do: a Zod schema at a TypeScript boundary.**

```ts
const CreateCustomer = z.strictObject({
  name: z.string().trim().min(1).max(100),
  country: z.enum(["DE", "FR", "NL"]),
});
type CreateCustomer = z.infer<typeof CreateCustomer>;

const parsed = CreateCustomer.safeParse(body);
if (!parsed.success) return showErrors(z.flattenError(parsed.error).fieldErrors);
```

**Don't:** accept `string` fields without a maximum length, trust a `disabled` form field, or return `500` because a required value was missing.
