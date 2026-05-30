# Getting Started with sqlite_ultra

sqlite_ultra is a professional, type-safe SQLite wrapper for Flutter featuring automatic migrations, reactive tables, an intelligent query cache, typed queries, and background execution via Dart Isolates.

---

## Installation

Add `sqlite_ultra` to your `pubspec.yaml`:

```yaml
dependencies:
  sqlite_ultra: ^1.0.0
```

Then run:

```bash
flutter pub get
```

---

## Quick Start

### 1. Define a Model

```dart
import 'package:sqlite_ultra/sqlite_ultra.dart';

class User extends BaseModel {
  const User({this.id, required this.name, required this.email, required this.age});

  final int? id;
  final String name;
  final String email;
  final int age;

  @override
  dynamic get primaryKeyValue => id;
}
```

### 2. Define a Table

```dart
const usersTable = TableDefinition(
  name: 'users',
  columns: [
    ColumnDefinition(name: 'id',    sqliteType: 'INTEGER', isPrimaryKey: true, autoIncrement: true),
    ColumnDefinition(name: 'name',  sqliteType: 'TEXT',    nullable: false),
    ColumnDefinition(name: 'email', sqliteType: 'TEXT',    nullable: false, unique: true),
    ColumnDefinition(name: 'age',   sqliteType: 'INTEGER', nullable: false),
  ],
);
```

### 3. Create a Table Class

```dart
class UsersTable extends BaseTable<User> with ReactiveTableMixin<User> {
  @override
  String get tableName => 'users';

  @override
  TableDefinition get definition => usersTable;

  @override
  User fromMap(Map<String, dynamic> map) => User(
    id:    map['id']    as int?,
    name:  map['name']  as String,
    email: map['email'] as String,
    age:   map['age']   as int,
  );

  @override
  Map<String, dynamic> toMap(User model) => {
    if (model.id != null) 'id': model.id,
    'name':  model.name,
    'email': model.email,
    'age':   model.age,
  };
}
```

### 4. Initialize the Database

```dart
void main() async {
  final db = SqliteUltraDatabase();

  await db.initialize(
    config: SqliteUltraConfig(
      databaseName: 'myapp.db',
      version: 1,
    ),
    tables: [usersTable],
  );

  // Inject db handle into the table
  final users = UsersTable()
    ..inject(
      db:       db.rawDatabase,
      cache:    db.cache,
      watcher:  db.watcher,
      executor: db.executor,
      logger:   db.logger,
    );

  // CRUD
  final id = await users.insert(const User(name: 'Alice', email: 'a@b.com', age: 30));
  final user = await users.findById(id);
  print(user?.name); // Alice

  await db.close();
}
```

---

## Using the Code Generator (Optional)

sqlite_ultra ships with a `build_runner`-based code generator that produces the boilerplate `BaseTable` + mapper from annotated Dart classes.

1. Add annotations and `build_runner` to `pubspec.yaml`:

```yaml
dependencies:
  sqlite_ultra: ^1.0.0

dev_dependencies:
  build_runner: ^2.4.9
  sqlite_ultra:   # re-use the package itself as the builder source
    path: ../
```

2. Annotate your model:

```dart
import 'package:sqlite_ultra/sqlite_ultra.dart';

@SqliteTable(name: 'users')
class User extends BaseModel {
  @SqlitePrimaryKey(autoIncrement: true)
  final int? id;

  @SqliteColumn(nullable: false)
  final String name;

  @SqliteColumn(nullable: false, unique: true)
  final String email;

  const User({this.id, required this.name, required this.email});

  @override
  dynamic get primaryKeyValue => id;
}
```

3. Run the generator:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

This creates `user.sqlite_ultra.dart` with the `UsersTable` class and mapper.

---

## Next Steps

- [API Reference](api_reference.md) — complete class and method documentation
- [Reactive Streams](reactive_streams.md) — live-updating tables with StreamBuilder
- [Migrations Guide](migrations.md) — schema versioning and automatic diffs
- [Query Builder](query_builder.md) — type-safe WHERE, ORDER BY, JOIN, and more
- [Caching](caching.md) — intelligent LRU / TTL query cache
