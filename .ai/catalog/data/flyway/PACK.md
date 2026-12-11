---
name: flyway
title: Flyway migrations
area: data
version: 1.0.0
target: skill
description: "Core rules for versioning and deploying database schema changes with Flyway (naming, configuration, validation, pipeline). Use when adding a Flyway migration, changing Flyway configuration, or changing how migrations are deployed."
requires: []
conflicts: [ef-core-migrations]
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["flyway.toml", "flyway.conf", "**/db/migration/**/V*__*", "redgate/flyway", "flyway_schema_history"]
---

# Flyway migrations

How schema changes are named, configured, validated and deployed with Flyway. Script rules are in `flyway-sql` and `flyway-mongodb`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `version_scheme` | How are migration versions numbered? | sequential / timestamp | timestamp (parallel branches do not pick the same number) |
| `locations` | Folder that holds the migrations | db/migration / other | db/migration (common convention) |
| `existing_database` | Does Flyway take over databases that already have a schema? | no / yes | no |
| `undo` | Do you write undo migrations? | no / yes | no (roll forward; undo needs a paid edition) |

## Rules

- Keep shared settings in `flyway.toml` in source control and local settings in `flyway.user.toml`, excluded from source control. Do not use legacy `flyway.conf` files; the two formats cannot be mixed.
- Never put credentials in `flyway.toml`; read them from environment variables (`password = "${env.DB_PASSWORD}"`, or `FLYWAY_USER` / `FLYWAY_PASSWORD`).
- Keep migrations in `{{locations}}` and set `locations = ["filesystem:{{locations}}"]` explicitly; the default differs between the CLI and the API.
- Set `validateMigrationNaming = true`, so misnamed files fail the run instead of being ignored.
- Name versioned migrations `V<version>__<description>` (two underscores, lower-case words joined by `_`).
- (version_scheme=sequential) Use the next integer after the highest version on the main branch (`V42__add_orders_shipped_at.sql`).
- (version_scheme=timestamp) Use the UTC creation time as `yyyyMMddHHmm` (`V202506011230__add_orders_shipped_at.sql`).
- Before merging, make sure your new migration has a higher version than every migration on the main branch; renumber it while it is still unshared.
- Use repeatable migrations (`R__<description>`) only for objects that are recreated in full (views, functions, procedures). They run after all versioned migrations whenever their checksum changes.
- Never change, rename or delete a versioned migration once it ran on a shared database: its checksum is stored and `validate` fails. Fix forward with a new migration.
- Keep the defaults `validateOnMigrate = true`, `outOfOrder = false`, `baselineOnMigrate = false` and `cleanDisabled = true` in every shared environment.
- Run `flyway repair` only after a failed migration on a database without transactional DDL, once the partial changes have been cleaned up by hand.
- (existing_database=yes) Script the existing schema as the first versioned migration for new environments, and mark existing databases once with `flyway baseline -baselineVersion=<that version>`.
- (undo=no) Do not add `U` migrations; correct mistakes with a new versioned migration.
- (undo=yes) Add `U<version>__<description>` only for changes that can be reversed without data loss, and test it. `flyway undo` needs the Teams or Enterprise edition.
- Make breaking changes with expand and contract: add, deploy code that uses both, backfill, switch, and drop the old object in a later release.
- Run `flyway migrate` as a pipeline step before the new application version starts, with a deployment identity that owns the schema.

## Spec inputs

- New migrations, and for breaking changes the expand-and-contract steps per release.

## Review checklist

- [ ] New file names match the naming rules and the configured version scheme.
- [ ] No applied versioned migration is modified, renamed or deleted.
- [ ] No credentials in `flyway.toml` or scripts.
- [ ] Safety settings keep their defaults.
- [ ] Destructive changes belong to a planned contract step.

## Verification

- CI: `flyway info` and `flyway validate -ignoreMigrationPatterns="*:pending"` against each target before `migrate`; a changed checksum, a missing applied migration or a bad name fails the build.
- (optional) CI: `flyway migrate` and `flyway validate` on a disposable database of the same engine and version (see `testcontainers`).
