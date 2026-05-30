# sqlite_ultra — API Reference

Complete reference for all public classes, mixins, and functions exported by `package:sqlite_ultra/sqlite_ultra.dart`.

---

## Core

### `SqliteUltraDatabase`

The central entry point. A singleton that holds the database connection, cache, table watcher, background executor, and logger.

```dart
final db = SqliteUltraDatabase();

await db.initialize(
  config: SqliteUltraConfig(databaseName: 'app.db', version: 1),
  tables: [usersTableDefinition],
);
```

| Member | Type | Description |
|--------|------|-------------|
| `initialize(config, tables)` | `Future<void>` | Opens the database, runs migrations, initialises the cache and isolate pool. |
| `close()` | `Future<void>` | Closes the database and disposes all resources. |
| `rawDatabase` | `Database` | The underlying sqflite `Database` handle. |
| `cache` | `QueryCache` | The shared query-result cache. |
| `watcher` | `TableWatcher` | The reactive change-notification bus. |
| `executor` | `BackgroundExecutor` | Routes heavy queries to isolate workers. |
| `logger` | `SqliteUltraLogger` | Structured logger for debug output. |
| `diagnostics()` | `Map<String, dynamic>` | Returns cache statistics and configuration. |

---

### `SqliteUltraConfig`

Immutable configuration passed to `SqliteUltraDatabase.initialize`.

```dart
const config = SqliteUltraConfig(
  databaseName: 'app.db',
  version: 2,
  cachePolicy: CachePolicy.moderate,
  logLevel: LogLevel.debug,
  enableWalMode: true,
  foreignKeysEnabled: true,
);
```

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `databaseName` | `String` | — | SQLite file name (use `':memory:'` for in-memory). |
| `version` | `int` | — | Schema version; triggers migration when bumped. |
| `cachePolicy` | `CachePolicy` | `CachePolicy.moderate` | Cache aggressiveness. |
| `logLevel` | `LogLevel` | `LogLevel.info` | Logging verbosity. |
| `enableWalMode` | `bool` | `false` | Enables WAL journal mode for better concurrency. |
| `foreignKeysEnabled` | `bool` | `false` | Enables `PRAGMA foreign_keys = ON`. |

---

## Tables

### `BaseTable<T extends BaseModel>`

Abstract base class for all table classes. Provides full CRUD plus query building.

```dart
class UsersTable extends BaseTable<User> {
  @override String get tableName => 'users';
  @override TableDefinition get definition => usersDefinition;
  @override User fromMap(Map<String, dynamic> map) => ...;
  @override Map<String, dynamic> toMap(User model) => ...;
}
```

| Method | Returns | Description |
|--------|---------|-------------|
| `insert(model)` | `Future<int>` | Inserts a row; returns the new row ID. |
| `insertAll(models)` | `Future<List<int>>` | Bulk insert inside a transaction. |
| `findById(id)` | `Future<T?>` | Returns the row with the given PK, or `null`. |
| `findAll()` | `Future<List<T>>` | Returns all rows unordered. |
| `update(model)` | `Future<int>` | Updates by PK; returns rows affected. |
| `upsert(model)` | `Future<int>` | INSERT OR REPLACE; returns the row ID. |
| `deleteById(id)` | `Future<int>` | Deletes by PK; returns rows affected. |
| `count({query})` | `Future<int>` | Row count, optionally filtered by a query. |
| `executeQuery(query)` | `Future<List<T>>` | Executes a `TypedQuery`. |
| `query()` | `QueryBuilder<T>` | Returns a fresh `QueryBuilder` for this table. |
| `inject(...)` | `void` | Injects the database handle and services (called automatically in generated code). |

---

### `ReactiveTableMixin<T>`

Mixin for `BaseTable` that adds live-updating streams powered by RxDart `BehaviorSubject`.

```dart
class UsersTable extends BaseTable<User> with ReactiveTableMixin<User> { ... }
```

| Method | Returns | Description |
|--------|---------|-------------|
| `watchAll()` | `Stream<List<T>>` | Stream of all rows; emits on any table change. |
| `watchById(id)` | `Stream<T?>` | Stream for one row; emits `null` when deleted. |
| `watchCount({query})` | `Stream<int>` | Row count stream, optionally filtered. |
| `watchQuery(query)` | `Stream<List<T>>` | Stream driven by a `TypedQuery`. |
| `watchWhere(builder)` | `Stream<List<T>>` | Stream driven by a `QueryBuilder` factory. |
| `watchQueryAcross(query, tables)` | `Stream<List<T>>` | Multi-table reactive query. |

---

### `TableDefinition`

Describes a SQLite table's schema. Used by `MigrationManager` and code generation.

```dart
const usersTable = TableDefinition(
  name: 'users',
  columns: [...],
  foreignKeys: [...],
  indexes: [...],
  withoutRowId: false,
  strict: false,
);
```

| Member | Type | Description |
|--------|------|-------------|
| `name` | `String` | SQLite table name. |
| `columns` | `List<ColumnDefinition>` | Ordered column list. |
| `foreignKeys` | `List<ForeignKeyDefinition>` | FK constraints. |
| `indexes` | `List<IndexDefinition>` | Index definitions. |
| `primaryKeyColumns` | `List<ColumnDefinition>` | Columns with `isPrimaryKey: true`. |
| `hasAutoIncrementPk` | `bool` | `true` if single INTEGER AUTOINCREMENT PK. |
| `columnByName(name)` | `ColumnDefinition?` | Finds a column by name. |
| `copyWith(...)` | `TableDefinition` | Returns a modified copy. |

---

### `ColumnDefinition`

Describes one column in a `TableDefinition`.

```dart
const ColumnDefinition(
  name: 'email',
  sqliteType: 'TEXT',
  nullable: false,
  unique: true,
)
```

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `name` | `String` | — | Column name. |
| `sqliteType` | `String` | — | `'INTEGER'`, `'TEXT'`, `'REAL'`, `'BLOB'`. |
| `isPrimaryKey` | `bool` | `false` | |
| `autoIncrement` | `bool` | `false` | INTEGER PK AUTOINCREMENT. |
| `nullable` | `bool` | `true` | When `false`, adds `NOT NULL`. |
| `unique` | `bool` | `false` | Adds `UNIQUE` constraint. |
| `defaultValue` | `String?` | `null` | SQL DEFAULT expression. |
| `checkConstraint` | `String?` | `null` | SQL CHECK expression. |

---

## Queries

### `QueryBuilder<T>`

Fluent, type-safe SQL builder.

```dart
final adults = await users.executeQuery(
  users.query()
      .where('age', 18, op: WhereOperator.greaterOrEq)
      .orderBy('name')
      .limit(20)
      .build(),
);
```

| Method | Description |
|--------|-------------|
| `where(column, value, {op})` | Adds a WHERE clause. `op` defaults to `WhereOperator.equal`. |
| `whereIn(column, values)` | WHERE column IN (…). |
| `whereNull(column)` | WHERE column IS NULL. |
| `whereNotNull(column)` | WHERE column IS NOT NULL. |
| `orderBy(column, {descending})` | ORDER BY. |
| `limit(n)` | LIMIT n. |
| `offset(n)` | OFFSET n. |
| `join(table, on)` | INNER JOIN. |
| `leftJoin(table, on)` | LEFT JOIN. |
| `build()` | Returns a `TypedQuery<T>`. |

### `WhereOperator`

```dart
enum WhereOperator { equal, notEqual, lessThan, lessOrEq, greaterThan, greaterOrEq, like, notLike }
```

---

## Reactive

### `ReactiveQuery<T>`

Standalone reactive query, independent of a `BaseTable`.

```dart
final rq = ReactiveQuery<User>(
  db:            rawDb,
  watcher:       db.watcher,
  query:         usersQuery,
  watchedTables: ['users'],
  logger:        db.logger,
);

rq.stream.listen((users) { ... });
rq.dispose(); // when done
```

### `ChangeEvent`

Emitted by `TableWatcher` on every INSERT, UPDATE, or DELETE.

| Field | Type | Description |
|-------|------|-------------|
| `tableName` | `String` | Affected table name. |
| `type` | `ChangeType` | `insert`, `update`, `delete`, or `initial`. |

### `TableWatcher`

Internal bus; use `tableWatcher` from `BaseTable` or inject via `ReactiveQuery`.

| Method | Returns | Description |
|--------|---------|-------------|
| `watch(tableName)` | `Stream<ChangeEvent>` | Single-table stream. |
| `watchMultiple(tables)` | `Stream<ChangeEvent>` | Merged multi-table stream. |
| `notify(event)` | `void` | Emits an event (called by write operations). |

---

## Migrations

### `MigrationManager`

Computes the diff between the old schema (read from `sqlite_master`) and the new `TableDefinition` list, then generates `ALTER TABLE` / `CREATE TABLE` scripts.

Called automatically during `SqliteUltraDatabase.initialize` when the schema version is bumped.

### `DiffEngine`

Produces a `List<MigrationScript>` from two `TableDefinition` lists.

```dart
final scripts = DiffEngine().diff(oldSchema, newSchema);
```

---

## Cache

### `CachePolicy`

```dart
enum CachePolicy { none, conservative, moderate, aggressive }
```

| Value | TTL | Max entries |
|-------|-----|-------------|
| `none` | — | 0 |
| `conservative` | 30s | 50 |
| `moderate` | 5min | 200 |
| `aggressive` | 30min | 1000 |

### `QueryCache`

LRU + TTL cache keyed by SQL + args. Automatically invalidated when `TableWatcher` emits.

---

## Background Execution

### `BackgroundExecutor`

Routes heavy queries (JOINs, GROUP BY, sub-selects, or any query longer than 500 chars) to a pool of Dart Isolates.

Lightweight queries run on the main thread to avoid serialisation overhead.

```dart
// Force a query onto a background isolate:
await executor.execute(sql, args, forceBackground: true);
```

---

## Annotations (Code Generator)

| Annotation | Target | Description |
|------------|--------|-------------|
| `@SqliteTable(name)` | Class | Marks a model for code generation. |
| `@SqlitePrimaryKey({autoIncrement})` | Field | Marks the PK column. |
| `@SqliteColumn({nullable, unique, defaultValue})` | Field | Marks a regular column. |
| `@SqliteForeignKey(table, column)` | Field | Adds a FK constraint. |
| `@SqliteIndex({unique})` | Field | Creates an index on this column. |
