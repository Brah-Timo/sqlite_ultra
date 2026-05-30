# Migrations Guide

sqlite_ultra handles schema evolution automatically. Bump `SqliteUltraConfig.version`, update your `TableDefinition` list, and the `MigrationManager` will diff the old schema against the new one, generating the necessary `ALTER TABLE` / `CREATE INDEX` / `DROP COLUMN` statements.

---

## How Automatic Migrations Work

1. On `SqliteUltraDatabase.initialize`, the library reads `sqlite_master` to determine the current schema.
2. It compares the live schema to the `TableDefinition` list you provide.
3. `DiffEngine` produces an ordered list of `MigrationScript` objects.
4. `MigrationRunner` executes all scripts inside a **single transaction** — if any script fails the entire migration rolls back and a `MigrationException` is thrown.

---

## Bumping the Schema Version

```dart
await db.initialize(
  config: SqliteUltraConfig(
    databaseName: 'app.db',
    version: 2,          // was 1
  ),
  tables: [
    updatedUsersTable,   // now has an extra 'bio' column
    newPostsTable,       // brand-new table
  ],
);
```

No manual `onCreate` / `onUpgrade` callbacks needed.

---

## Supported Migration Operations

| Operation | Automatic | Notes |
|-----------|-----------|-------|
| Add column | ✅ | `ALTER TABLE … ADD COLUMN` |
| Create new table | ✅ | `CREATE TABLE IF NOT EXISTS …` |
| Create index | ✅ | `CREATE [UNIQUE] INDEX IF NOT EXISTS …` |
| Drop index | ✅ | `DROP INDEX IF EXISTS …` |
| Change column type | ⚠️ | Requires table rebuild (data preserved) |
| Rename column | ⚠️ | Requires table rebuild |
| Drop column | ⚠️ | Requires table rebuild |
| Rename table | ❌ | Not yet supported; add + copy manually |

> **⚠️ Table rebuild:** sqlite_ultra creates a new table, copies data, drops the old table, and renames the new one — all inside the transaction.

---

## Manual Migration Scripts

For complex changes (data transforms, seeding defaults), you can supply hand-written `MigrationScript` objects:

```dart
await db.initialize(
  config: SqliteUltraConfig(databaseName: 'app.db', version: 3),
  tables: [usersTable],
  additionalMigrations: [
    MigrationScript(
      version: 3,
      description: 'Backfill default avatar_url',
      sql: "UPDATE users SET avatar_url = 'https://example.com/default.png' WHERE avatar_url IS NULL",
    ),
  ],
);
```

Manual scripts run **after** the automatic diff scripts.

---

## Schema Inspector

`SchemaInspector` can read the live `sqlite_master` at any time:

```dart
final inspector = SchemaInspector();
final tables = await inspector.getTables(db.rawDatabase);
final columns = await inspector.getColumns(db.rawDatabase, 'users');
```

Useful for debugging or writing conditional migration logic.

---

## Downgrade Protection

sqlite_ultra throws `MigrationException` if the on-disk version is **higher** than the configured version. You should never ship a version with a lower `version` number than what is already in the field.

---

## Testing Migrations

Use an in-memory database with `sqflite_common_ffi` to test migration logic:

```dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('adds bio column in v2', () async {
    // Open at v1 first
    final db = SqliteUltraDatabase();
    await db.initialize(
      config: const SqliteUltraConfig(databaseName: ':memory:', version: 1),
      tables: [usersTableV1],
    );

    // Re-open at v2 — migration should add the bio column
    await db.close();
    final db2 = SqliteUltraDatabase();
    await db2.initialize(
      config: const SqliteUltraConfig(databaseName: ':memory:', version: 2),
      tables: [usersTableV2],
    );

    final columns = await SchemaInspector().getColumns(db2.rawDatabase, 'users');
    expect(columns.any((c) => c.name == 'bio'), isTrue);
    await db2.close();
  });
}
```
