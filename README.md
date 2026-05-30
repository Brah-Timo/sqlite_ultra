# 🗄️ sqlite_ultra

[![pub version](https://img.shields.io/pub/v/sqlite_ultra.svg)](https://pub.dev/packages/sqlite_ultra)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-≥3.10-blue)](https://flutter.dev)

> **The SQLite wrapper Flutter developers actually deserve.**

A professional, type-safe SQLite wrapper for Flutter featuring automatic
schema migrations, reactive streams, intelligent query caching, typed queries,
and transparent background execution via Dart Isolates — all with zero
boilerplate.

---

## ✨ Why sqlite_ultra?

| Feature | sqflite (raw) | floor | drift | **sqlite_ultra** |
|---|---|---|---|---|
| Type-safe queries | ❌ | ✅ | ✅ | ✅ |
| Auto migrations | ❌ | ❌ | ✅ | ✅ |
| Reactive streams | ❌ | ✅ | ✅ | ✅ |
| Query cache | ❌ | ❌ | ❌ | ✅ |
| Background isolate | Manual | ❌ | ❌ | ✅ Auto |
| Learning curve | Medium | High | High | **Low** |
| Boilerplate | High | Medium | High | **Zero** |

---


<img width="1376" height="768" alt="image" src="https://github.com/user-attachments/assets/d8397876-e897-4e1e-8628-30ac495701fb" />



## 🚀 Quick Start

### 1. Installation

```yaml
# pubspec.yaml
dependencies:
  sqlite_ultra: ^1.0.0

dev_dependencies:
  build_runner: ^2.4.9
  sqlite_ultra_generator: ^1.0.0
```

### 2. Define your model

```dart
import 'package:sqlite_ultra/sqlite_ultra.dart';
part 'user.sqlite_ultra.dart';   // generated file

@SqliteTable()
class User extends BaseModel {
  const User({
    this.id,
    required this.name,
    required this.email,
    required this.age,
    this.bio,
  });

  @PrimaryKey(autoIncrement: true)
  final int? id;

  @SqliteColumn(nullable: false)
  final String name;

  @SqliteColumn(nullable: false, unique: true)
  final String email;

  @SqliteColumn(nullable: false)
  final int age;

  @SqliteColumn()
  final String? bio;

  @override
  dynamic get primaryKeyValue => id;
}
```

### 3. Generate code

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 4. Initialise the database

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SqliteUltraDatabase().initialize(
    config: const SqliteUltraConfig(
      databaseName: 'app.db',
      version: 1,
      cachePolicy: CachePolicy.moderate,
      logLevel: LogLevel.info,
    ),
    tables: [UsersTable().definition],
  );

  runApp(const MyApp());
}
```

### 5. Use it!

```dart
final db     = SqliteUltraDatabase();
final users  = UsersTable()..inject(/* ... */);

// ── Typed queries ──────────────────────────────────────────────────────────
final adults = await users.executeQuery(
  users.query()
    .where('age', 18, op: WhereOperator.greaterOrEq)
    .orderBy('name')
    .limit(20)
    .build(),
);

// ── Reactive stream — UI rebuilds automatically ───────────────────────────
StreamBuilder<List<User>>(
  stream: users.watchAll(),
  builder: (ctx, snap) => ListView(
    children: snap.data?.map((u) => Text(u.name)).toList() ?? [],
  ),
);

// ── CRUD ──────────────────────────────────────────────────────────────────
await users.insert(User(name: 'Ahmed', email: 'ahmed@test.com', age: 25));
await users.update(user.copyWith(age: 26));
await users.deleteById(user.id!);
await users.insertAll([...]);          // batch insert
await users.upsert(user);              // insert or replace
```

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────┐
│              USER API LAYER                         │
│   users.whereAge(18) | users.watchAll()             │
├─────────────────────────────────────────────────────┤
│             QUERY BUILDER LAYER                     │
│   QueryBuilder → TypedQuery → SQL String            │
├─────────────────────────────────────────────────────┤
│         CACHE + REACTIVE LAYER                      │
│   QueryCache (LRU+TTL) → TableWatcher → Stream<T>   │
├─────────────────────────────────────────────────────┤
│          EXECUTION LAYER                            │
│   BackgroundExecutor → IsolateRunner → sqflite      │
├─────────────────────────────────────────────────────┤
│          MIGRATION LAYER                            │
│   DiffEngine → MigrationRunner → SchemaInspector    │
└─────────────────────────────────────────────────────┘
```

---

## 📦 Package Structure

```
sqlite_ultra/
├── lib/
│   ├── sqlite_ultra.dart          ← barrel export
│   └── src/
│       ├── core/                  ← SqliteUltraDatabase, Config, Logger, Exceptions
│       ├── migration/             ← DiffEngine, MigrationManager, SchemaInspector
│       ├── query/                 ← QueryBuilder, TypedQuery, WhereClause, JoinBuilder
│       ├── reactive/              ← TableWatcher, ReactiveTableMixin, ChangeEvent
│       ├── cache/                 ← QueryCache (LRU+TTL), CachePolicy, CacheInvalidator
│       ├── background/            ← BackgroundExecutor, IsolateRunner, IsolateMessage
│       ├── table/                 ← BaseTable, TableDefinition, ColumnDefinition
│       └── model/                 ← BaseModel, ModelMapper, ModelSerializer
├── lib/annotations/               ← @SqliteTable, @SqliteColumn, @PrimaryKey, etc.
├── lib_generator/                 ← build_runner code generator
├── test/
│   ├── unit/                      ← QueryBuilder, Cache, Migration, ModelMapper tests
│   └── integration/               ← CRUD + reactive integration tests
└── example/                       ← Full Flutter demo app
```

---

## 🔧 Features In Depth

### Auto Migrations

sqlite_ultra's `DiffEngine` reads the live database schema with `PRAGMA table_info`, compares it to your model definitions, and generates `ALTER TABLE … ADD COLUMN`, `CREATE TABLE`, and the 4-step SQLite column-drop strategy automatically.  You never write a migration script.

```dart
// Bump version — migrations run automatically on next app start.
const config = SqliteUltraConfig(
  databaseName: 'app.db',
  version: 2,   // was 1
);
```

### Typed Queries

Every query is pure Dart — no SQL strings in application code.

```dart
final results = await users.executeQuery(
  users.query()
    .where('age', 18, op: WhereOperator.greaterOrEq)
    .and('is_active', 1)
    .whereLike('name', 'ali')
    .whereIn('role', ['admin', 'editor'])
    .whereBetween('score', 100, 500)
    .orderByDesc('score')
    .paginate(page: 0, pageSize: 20)
    .build(),
);
```

### Reactive Tables

Every `Stream` automatically re-emits when its underlying table changes.

```dart
// This StreamBuilder rebuilds the widget tree whenever any user is
// inserted, updated, or deleted — no manual setState needed.
StreamBuilder<List<User>>(
  stream: users.watchWhere(
    (t) => t.query()
        .where('age', 18, op: WhereOperator.greaterOrEq)
        .orderBy('name'),
  ),
  builder: (ctx, snap) { ... },
);
```

### Query Cache

```dart
const config = SqliteUltraConfig(
  cachePolicy: CachePolicy.aggressive,  // 1h TTL, 500 entries
  // or: CachePolicy.none / .light / .moderate / .aggressive
  // or: CachePolicy(ttl: Duration(minutes: 10), maxSize: 300)
);

// Check cache health:
print(db.diagnostics());
// {cacheHits: 142, cacheMisses: 8, cacheHitRate: '94.7%', ...}
```

### Background Execution

Queries with JOINs, GROUP BYs, or long SQL are automatically routed to a
background Dart Isolate.  The main thread — and therefore your UI — is never
blocked.

```dart
// Force a specific query onto the background isolate:
await executor.execute(sql, args, forceBackground: true);
```

---

## 🧪 Running Tests

```bash
# Unit tests (no device needed):
flutter test test/unit/

# Integration tests (requires sqflite_ffi or a connected device):
flutter test test/integration/
```

---

## 📄 License

MIT © 2026 sqlite_ultra contributors.  See [LICENSE](LICENSE).
