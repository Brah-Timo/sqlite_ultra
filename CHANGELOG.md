# Changelog

All notable changes to `sqlite_ultra` are documented here.
This project follows [Semantic Versioning](https://semver.org/).

---

## [1.0.0] — 2026-05-29

### Added
- **Core** — `SqliteUltraDatabase` singleton with thread-safe initialisation.
- **Auto Migrations** — `DiffEngine` + `SchemaInspector` + `MigrationManager`
  detect schema changes and apply them automatically on version bump.
- **Typed Queries** — Fluent `QueryBuilder` API with `where`, `and`, `or`,
  `whereLike`, `whereIn`, `whereBetween`, `whereNull`, `groupBy`, `having`,
  `innerJoin`, `leftJoin`, `limit`, `offset`, `paginate`, `distinct`.
- **Reactive Tables** — `ReactiveTableMixin` + `TableWatcher` (RxDart
  `BehaviorSubject`) emit fresh result lists on every write.
- **Query Cache** — LRU + TTL in-memory cache (`QueryCache`) with four
  built-in presets and per-table invalidation.
- **Background Execution** — `BackgroundExecutor` + `IsolateRunner` pool
  automatically routes heavy queries to background Dart Isolates.
- **Code Generator** — `sqlite_ultra_generator` (build_runner) produces typed
  table classes, `fromMap`/`toMap`, and per-column query helpers from
  `@SqliteTable` / `@SqliteColumn` / `@PrimaryKey` annotations.
- **Annotations** — `@SqliteTable`, `@SqliteColumn`, `@PrimaryKey`,
  `@ForeignKey`, `@SqliteIndex`.
- **Model layer** — `BaseModel`, `ModelMapper`, `ModelSerializer` (diff +
  merge helpers).
- **Example app** — Full Flutter demo with `User` + `Post` models, reactive
  list, search, filter, CRUD dialogs.
- **Tests** — Unit tests for `QueryBuilder`, `QueryCache`, `DiffEngine`,
  `ModelMapper`; integration tests for full CRUD and reactive streams.

---

## [Unreleased]

### Planned
- Composite primary key support in the generator.
- `@BeforeInsert` / `@BeforeUpdate` lifecycle hooks.
- Encrypted database support via `sqflite_sqlcipher`.
- Web support via `sqflite_common_ffi_web`.
- Full `source_gen` generator with proper `analyzer` integration.
- Pub.dev publication and CI/CD pipeline.
