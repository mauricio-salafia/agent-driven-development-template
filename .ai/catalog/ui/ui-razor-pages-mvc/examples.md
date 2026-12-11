# Razor Pages and MVC views – examples

**Do: a dedicated input model, server validation and Post/Redirect/Get** (`Edit.cshtml.cs`).

```csharp
public class EditModel(ICustomerService customers) : PageModel
{
    [BindProperty] public CustomerInput Input { get; set; } = new();
    [TempData] public string? StatusMessage { get; set; }

    public async Task<IActionResult> OnPostAsync(int id)
    {
        if (!ModelState.IsValid) return Page();
        var updated = await customers.UpdateAsync(id, Input, HttpContext.RequestAborted);
        if (!updated) return NotFound();
        StatusMessage = "Customer saved.";
        return RedirectToPage("Details", new { id });
    }

    public sealed class CustomerInput
    {
        [Required, StringLength(100)] public string Name { get; set; } = "";
        [EmailAddress] public string? Email { get; set; }
    }
}
```

**Do: tag helpers emit the token, names and validation messages** (`Edit.cshtml`).

```cshtml
<form method="post">
  <div asp-validation-summary="ModelOnly" role="alert"></div>
  <label asp-for="Input.Name"></label>
  <input asp-for="Input.Name" />
  <span asp-validation-for="Input.Name"></span>
  <button type="submit">Save</button>
</form>
@section Scripts { <partial name="_ValidationScriptsPartial" /> }
```

**Don't:** `[BindProperty] public Customer Customer { get; set; }` (an entity with `IsAdmin`), `return Page();` after a successful save, `@Html.Raw(Model.Bio)`, or `<script>var name = '@Model.Name';</script>`.
