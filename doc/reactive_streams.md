# Reactive Streams

sqlite_ultra's `ReactiveTableMixin` turns any `BaseTable` into a live-updating data source. Streams are powered by RxDart `BehaviorSubject` and re-execute the underlying query each time the table changes.

---

## How It Works

1. `TableWatcher` maintains a broadcast `StreamController` per table.
2. Every write operation (`insert`, `update`, `delete`, `upsert`) calls `watcher.notify(ChangeEvent(...))` after the SQL executes.
3. Reactive streams merge the watcher stream with a synthetic `ChangeType.initial` event so the first emission happens immediately on subscription.
4. Consecutive identical results are suppressed by ID-equality to prevent spurious widget rebuilds.

---

## Enabling Reactive Queries

Mix `ReactiveTableMixin` into your table class:

```dart
class UsersTable extends BaseTable<User> with ReactiveTableMixin<User> {
  @override String get tableName => 'users';
  @override TableDefinition get definition => usersTableDefinition;
  @override User fromMap(Map<String, dynamic> map) => ...;
  @override Map<String, dynamic> toMap(User model) => ...;
}
```

---

## `watchAll()`

Returns a `Stream<List<T>>` that emits the full table contents on subscription and after every change.

```dart
StreamBuilder<List<User>>(
  stream: db.users.watchAll(),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return const CircularProgressIndicator();
    final users = snapshot.data!;
    return ListView(
      children: users.map((u) => Text(u.name)).toList(),
    );
  },
);
```

---

## `watchById(id)`

Emits the row with the given PK after every relevant change. Emits `null` if the row is deleted.

```dart
StreamBuilder<User?>(
  stream: db.users.watchById(userId),
  builder: (context, snapshot) {
    final user = snapshot.data;
    if (user == null) return const Text('Deleted');
    return Text(user.name);
  },
);
```

---

## `watchCount({query})`

```dart
StreamBuilder<int>(
  stream: db.users.watchCount(),
  builder: (context, snap) => Text('${snap.data ?? 0} users'),
);
```

Pass an optional `TypedQuery` to count only matching rows:

```dart
final adultQuery = db.users.query()
    .where('age', 18, op: WhereOperator.greaterOrEq)
    .build();

db.users.watchCount(query: adultQuery)
```

---

## `watchQuery(TypedQuery)`

Drive a stream from any `TypedQuery`:

```dart
final q = users.query()
    .where('age', 18, op: WhereOperator.greaterOrEq)
    .orderBy('name')
    .build();

users.watchQuery(q).listen((adults) => print(adults.length));
```

---

## `watchWhere(builder)`

Syntactic sugar — pass a builder lambda rather than a pre-built query:

```dart
users.watchWhere(
  (t) => t.query().where('active', 1),
).listen(...);
```

---

## `watchQueryAcross(query, additionalTables)`

For queries that JOIN multiple tables, pass all table names so the stream re-fires when any of them change:

```dart
users.watchQueryAcross(
  joinedQuery,
  ['posts', 'comments'],
).listen((results) { ... });
```

---

## `ReactiveQuery<T>` (Standalone)

Use `ReactiveQuery` when you need reactive behaviour without a `BaseTable` — for instance, for cross-table aggregations:

```dart
final rq = ReactiveQuery<UserCount>(
  db:            db.rawDatabase,
  watcher:       db.watcher,
  query:         countQuery,
  watchedTables: ['users', 'posts'],
  logger:        db.logger,
);

rq.stream.listen((results) { ... });

// When no longer needed:
rq.dispose();
```

---

## Tips

- Streams start emitting immediately on subscription — no need to call a `refresh()` method.
- Use `StreamBuilder` in Flutter widgets for automatic UI updates.
- `watchAll()` uses ID-equality for distinctness. For custom equality override `BaseModel.primaryKeyValue`.
- Always call `dispose()` on `ReactiveQuery` instances when they're no longer needed to avoid memory leaks.
- For testing reactive behaviour without a real device, configure `sqflite_common_ffi`:

```dart
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

setUpAll(() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
});
```
