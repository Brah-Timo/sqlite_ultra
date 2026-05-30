# Query Builder

`QueryBuilder<T>` provides a fluent, type-safe API for constructing SQLite SELECT queries without writing raw SQL strings.

---

## Creating a Query Builder

Call `query()` on any `BaseTable` subclass:

```dart
final q = users.query();
```

This returns a `QueryBuilder<User>` pre-configured with the correct table name and mapper.

---

## WHERE Clauses

### Simple equality

```dart
users.query().where('email', 'alice@example.com').build()
// → WHERE email = 'alice@example.com'
```

### Comparison operators

```dart
users.query()
    .where('age', 18, op: WhereOperator.greaterOrEq)
    .build()
// → WHERE age >= 18
```

Available `WhereOperator` values:

| Operator | SQL |
|----------|-----|
| `equal` (default) | `=` |
| `notEqual` | `!=` |
| `lessThan` | `<` |
| `lessOrEq` | `<=` |
| `greaterThan` | `>` |
| `greaterOrEq` | `>=` |
| `like` | `LIKE` |
| `notLike` | `NOT LIKE` |

### LIKE pattern matching

```dart
users.query().where('name', 'Ali%', op: WhereOperator.like).build()
// → WHERE name LIKE 'Ali%'
```

### IN clause

```dart
users.query().whereIn('id', [1, 2, 3]).build()
// → WHERE id IN (1, 2, 3)
```

### IS NULL / IS NOT NULL

```dart
users.query().whereNull('bio').build()
// → WHERE bio IS NULL

users.query().whereNotNull('bio').build()
// → WHERE bio IS NOT NULL
```

### Multiple conditions (AND)

Chain multiple `where` calls to combine with AND:

```dart
users.query()
    .where('age', 18, op: WhereOperator.greaterOrEq)
    .whereNotNull('bio')
    .build()
// → WHERE age >= 18 AND bio IS NOT NULL
```

---

## ORDER BY

```dart
users.query().orderBy('name').build()
// → ORDER BY name ASC

users.query().orderBy('age', descending: true).build()
// → ORDER BY age DESC
```

Chain multiple `orderBy` calls for secondary sorts:

```dart
users.query()
    .orderBy('age', descending: true)
    .orderBy('name')
    .build()
// → ORDER BY age DESC, name ASC
```

---

## LIMIT and OFFSET

```dart
users.query().limit(10).offset(20).build()
// → LIMIT 10 OFFSET 20
```

---

## JOINs

### INNER JOIN

```dart
users.query()
    .join('posts', 'users.id = posts.user_id')
    .build()
// → INNER JOIN posts ON users.id = posts.user_id
```

### LEFT JOIN

```dart
users.query()
    .leftJoin('posts', 'users.id = posts.user_id')
    .build()
// → LEFT JOIN posts ON users.id = posts.user_id
```

---

## Executing Queries

### `executeQuery`

```dart
final adults = await users.executeQuery(
  users.query()
      .where('age', 18, op: WhereOperator.greaterOrEq)
      .orderBy('name')
      .limit(50)
      .build(),
);
```

### Reactive execution

Pass the built query to `watchQuery` for a live-updating stream:

```dart
final adultStream = users.watchQuery(
  users.query()
      .where('age', 18, op: WhereOperator.greaterOrEq)
      .build(),
);
```

---

## Full Example

```dart
// Find the 10 most recent active users over 18, sorted by name
final results = await users.executeQuery(
  users.query()
      .where('active',  1)
      .where('age',    18, op: WhereOperator.greaterOrEq)
      .orderBy('created_at', descending: true)
      .orderBy('name')
      .limit(10)
      .build(),
);
```

---

## Raw SQL (escape hatch)

For queries that cannot be expressed through the builder, use `BackgroundExecutor.execute` directly:

```dart
final rows = await db.executor.execute(
  'SELECT u.name, COUNT(p.id) AS post_count '
  'FROM users u LEFT JOIN posts p ON u.id = p.user_id '
  'GROUP BY u.id ORDER BY post_count DESC',
  [],
);
```

Map the raw rows to your model using the table's `fromMap`:

```dart
final users = rows.map((r) => usersTable.fromMap(r)).toList();
```
