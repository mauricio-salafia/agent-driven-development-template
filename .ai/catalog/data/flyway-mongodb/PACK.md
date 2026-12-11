---
name: flyway-mongodb
title: Flyway MongoDB migrations
area: data
version: 1.0.0
target: instructions
applyTo: "**/db/migration/**/*.js,**/db/migration/**/*.json"
description: "Rules for MongoDB migrations run by Flyway's native MongoDB connector (JSON or JavaScript scripts). Use when adding or reviewing a MongoDB migration script or the Flyway setup that runs it."
requires: [flyway, db-mongodb]
conflicts: []
stages: [implement, code-review]
detect: ["**/db/migration/**/V*__*.js", "**/db/migration/**/V*__*.json", "sqlMigrationSuffixes"]
---

# Flyway MongoDB migrations

How to write MongoDB migration scripts that Flyway applies, and what the MongoDB connector does not do for you.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `migration_format` | Which migration format does the project use? | json / javascript | json (can run in a transaction; no `mongosh` needed) |
| `batch_size` | Documents changed per batch in large data changes | 1000 / 5000 | 1000 (short operations, little replication lag) |

## Rules

- Use one format per project; Flyway cannot mix `.js` and `.json` migrations.
- (migration_format=json) Set `sqlMigrationSuffixes = [".json"]` in `flyway.toml`. Write each migration as a MongoDB database command document, for example `{"insert": "orders", "documents": [...]}`.
- (migration_format=javascript) Set `sqlMigrationSuffixes = [".js"]` in `flyway.toml`, and install `mongosh` wherever Flyway runs (or use a `redgate/flyway:<version>-mongo` image).
- (migration_format=javascript) Expect no transaction: a failed script leaves its earlier changes applied, so every script must be safe to run again.
- Make every script idempotent: check `db.getCollectionNames()` before `createCollection`, and filter updates on the old shape (`{ status: { $exists: false } }`).
- Create indexes with an explicit `name` and the same keys and options every time; creating an identical index again is a no-op, a different one with the same name fails.
- Change more than {{batch_size}} documents in batches of {{batch_size}}, each re-runnable, or move the change to a separate backfill job.
- Change `$jsonSchema` validators only through a new versioned migration (`collMod` with `validator`, `validationLevel`, `validationAction`), never by hand.
- Relax a validator before the release that writes the new shape; tighten it only after the backfill (expand and contract, see `flyway`).
- Never drop a collection or remove a field in the release that stops using it; do it in a later contract migration.
- Put non-credential options (`authSource`, `tls`, `replicaSet`) and the database name in the connection string URL; without a database name Flyway uses `test`. Read `user` and `password` from environment variables.
- Run one Flyway process per database at a time: the MongoDB connector does not lock the schema history.
- Do not plan on dry runs; the MongoDB connector does not support them.

## Review checklist

- [ ] The script uses the project's single format and makes one change.
- [ ] The script can run twice without errors or duplicate data.
- [ ] Indexes have explicit names; data changes are filtered and batched.
- [ ] Validator changes are versioned and follow expand and contract.
- [ ] No collection drop or field removal outside a planned contract step.

## Verification

- CI: `flyway migrate` and `flyway validate` against a disposable MongoDB replica set of the production version (see `testcontainers`).
- JavaScript format: run each new script twice with `mongosh "<url>" --file <script>` on that database to prove it is idempotent.
- `flyway info` before every deployment; confirm that only one pipeline job runs `migrate` per database.
