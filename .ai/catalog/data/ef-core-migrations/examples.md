# EF Core migrations – examples

**Do: turn a scaffolded drop and add into a rename.**

```csharp
public partial class RenameCustomerName : Migration
{
    // Scaffolded as DropColumn + AddColumn, which loses the data.
    protected override void Up(MigrationBuilder migrationBuilder) =>
        migrationBuilder.RenameColumn(name: "Name", table: "Customers", newName: "FullName");

    protected override void Down(MigrationBuilder migrationBuilder) =>
        migrationBuilder.RenameColumn(name: "FullName", table: "Customers", newName: "Name");
}
```

**Do: expand step with a nullable column and a backfill; no entity types.**

```csharp
public partial class AddOrderShippedAt : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.AddColumn<DateTimeOffset>(name: "ShippedAt", table: "Orders", nullable: true);
        migrationBuilder.Sql("UPDATE Orders SET ShippedAt = UpdatedAt WHERE Status = 'Shipped';");
    }

    protected override void Down(MigrationBuilder migrationBuilder) =>
        migrationBuilder.DropColumn(name: "ShippedAt", table: "Orders");
}
```

**Do: check and package in CI, apply as a deployment step.**

```bash
dotnet ef migrations has-pending-model-changes      # fails when a migration is missing (EF Core 8+)
dotnet ef migrations bundle --self-contained --target-runtime linux-x64 --output artifacts/efbundle
./artifacts/efbundle --connection "$MIGRATIONS_CONNECTION_STRING"
```

**Don't:** call `db.Database.Migrate()` in `Program.cs` of every replica, edit a migration that already ran in a shared environment, or create `new AppDbContext()` inside a migration.
