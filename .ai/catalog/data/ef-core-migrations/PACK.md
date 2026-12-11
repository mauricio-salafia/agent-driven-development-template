---
name: ef-core-migrations
title: EF Core migrations
area: data
version: 1.0.0
target: instructions
applyTo: "**/Migrations/**/*.cs"
description: "Rules for creating, reviewing and deploying Entity Framework Core migrations. Use when a change adds or edits a migration, changes the EF Core model, or changes how migrations are applied."
requires: [ef-core]
conflicts: [flyway]
stages: [plan, implement, code-review, tests]
detect: ["**/Migrations/*ModelSnapshot.cs", "Microsoft.EntityFrameworkCore.Design", "dotnet-ef", "MigrationBuilder"]
---

# EF Core migrations

How model changes become EF Core migrations, and how those are reviewed and applied to shared databases.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `deploy_artifact` | What does the pipeline apply to shared databases? | bundle / idempotent-script | bundle (Microsoft's recommendation for automated deployment) |
| `startup_migrate` | May the application apply migrations at startup? | never-in-production / allowed | never-in-production (least privilege, controlled rollout) |

## Rules

- Add one migration per logical model change, named in PascalCase after the change (`AddOrderShippedAt`, not `Update3`). Commit it with its `.Designer.cs` and the model snapshot.
- Read the generated `Up` and `Down` before committing; treat every "may result in the loss of data" warning as a review item.
- Replace a scaffolded drop and add of a renamed column or table with `RenameColumn` / `RenameTable`.
- Never edit, delete or reorder a migration applied to any shared database; add a corrective migration. Use `dotnet ef migrations remove` only for migrations nobody else has.
- When branches create diverging migrations, remove your unshared migration (keep the model changes), merge, and add it again. Never rename migration files.
- Do not use the `DbContext` or entity classes in a migration; change data with `InsertData`, `UpdateData`, `DeleteData` or `migrationBuilder.Sql(...)`.
- Guard provider-specific SQL with `migrationBuilder.ActiveProvider`, or use one migrations assembly per provider.
- Make breaking changes with expand and contract: add the new column, deploy code that writes both, backfill, switch reads, drop the old column in a later release.
- Add columns to populated tables as nullable or with a default; make them required in a later migration.
- Use `suppressTransaction: true` only for statements that cannot run in a transaction, alone in their own migration.
- Implement `Down` only when it is safe; otherwise throw `NotSupportedException`.
- (deploy_artifact=bundle) Build the bundle in CI (`dotnet ef migrations bundle --self-contained --target-runtime <rid>`) and run it as a deployment step with `--connection` from the secret store.
- (deploy_artifact=idempotent-script) Generate `dotnet ef migrations script --idempotent --output migrations.sql` in CI, review it and apply that file (not supported on SQLite).
- Apply migrations with a deployment identity that has schema permissions; the application identity gets data permissions only.
- (startup_migrate=never-in-production) Never call `Database.Migrate()` / `MigrateAsync()` at startup in production; only in local development and tests.
- (startup_migrate=allowed) Call `MigrateAsync()` from one init step, not from every replica (EF Core 9+ takes a migration lock; earlier versions do not).
- Never call `EnsureCreated()` on a database that migrations manage.

## Spec inputs

- Schema changes, which of them are breaking, and the expand-and-contract steps per release.
- Data backfills: row counts, and whether they run in the migration or as a separate job.

## Review checklist

- [ ] Every model change has a migration, and the snapshot changes in the same diff.
- [ ] No migration that was already shared is edited or deleted.
- [ ] Renames use `RenameColumn` / `RenameTable`, not drop and add.
- [ ] `DropColumn`, `DropTable` and type narrowing belong to a planned contract step.
- [ ] Migrations reference no `DbContext` or entity types.
- [ ] `Down` is correct or throws explicitly.

## Verification

- CI: `dotnet ef migrations has-pending-model-changes` fails when the model changed without a migration (EF Core 8+). Alternative: a test that asserts `context.Database.HasPendingModelChanges()` is false.
- CI: apply all migrations to an empty database of the production engine (see `testcontainers`).
