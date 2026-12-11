# Flyway migrations – examples

**Do: shared settings in `flyway.toml`, credentials from the environment.**

```toml
[flyway]
locations = ["filesystem:db/migration"]
validateMigrationNaming = true

[environments.production]
url = "jdbc:postgresql://db.internal:5432/sales"
user = "${env.FLYWAY_DEPLOY_USER}"
password = "${env.FLYWAY_DEPLOY_PASSWORD}"
```

**Do: one change per versioned file; repeatable files for recreatable objects.**

```text
db/migration/
  V202506011230__create_orders.sql
  V202506031015__add_orders_shipped_at.sql
  R__orders_summary_view.sql
```

**Do: check before you migrate.**

```bash
flyway -environment=production info
flyway -environment=production validate -ignoreMigrationPatterns="*:pending"
flyway -environment=production migrate
```

**Don't:** edit `V202506011230__create_orders.sql` after it ran in test, set `outOfOrder = true` or `cleanDisabled = false` to get past an error, or write `password = "..."` in `flyway.toml`.
