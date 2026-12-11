# SQLite – examples

**Do: open a file database with WAL and enforced foreign keys.**

```csharp
var dbPath = Path.Combine(
    Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Sales", "sales.db");
Directory.CreateDirectory(Path.GetDirectoryName(dbPath)!);

await using var connection = new SqliteConnection($"Data Source={dbPath};Foreign Keys=True");
await connection.OpenAsync();
await using var pragma = connection.CreateCommand();
pragma.CommandText = "PRAGMA journal_mode = WAL;";
await pragma.ExecuteNonQueryAsync();
```

**Do: keep the in-memory connection open for the whole test** (EF Core).

```csharp
await using var connection = new SqliteConnection("Data Source=:memory:");
await connection.OpenAsync();
var options = new DbContextOptionsBuilder<SalesDbContext>().UseSqlite(connection).Options;

await using var context = new SalesDbContext(options);
await context.Database.EnsureCreatedAsync();
```

**Do: back up an open database with the online backup API.**

```csharp
await using var backup = new SqliteConnection($"Data Source={backupPath}");
connection.BackupDatabase(backup);
```

**Don't:** `File.Copy("sales.db", backupPath)` while the app runs, `Cache=Shared` together with WAL, one static `SqliteConnection` used from several threads, or `OrderBy(o => o.CreatedAt)` on a `DateTimeOffset` property.
