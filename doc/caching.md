# Caching

sqlite_ultra includes an intelligent LRU + TTL query cache that reduces database round-trips for frequently read, rarely changing data.

---

## Cache Policies

Configure the cache aggressiveness via `SqliteUltraConfig.cachePolicy`:

```dart
SqliteUltraConfig(
  databaseName: 'app.db',
  version: 1,
  cachePolicy: CachePolicy.moderate, // default
)
```

| Policy | TTL | Max Entries | Use Case |
|--------|-----|-------------|----------|
| `CachePolicy.none` | — | 0 | Testing, write-heavy workloads |
| `CachePolicy.conservative` | 30 s | 50 | Frequently mutated data |
| `CachePolicy.moderate` | 5 min | 200 | Typical app — balanced |
| `CachePolicy.aggressive` | 30 min | 1 000 | Read-heavy, rarely changing data |

---

## How It Works

1. Before executing a SELECT query, `BaseTable` checks the `QueryCache` using a key derived from the SQL statement and bound arguments.
2. If a valid (non-expired) entry exists, the cached result is returned immediately — **no database I/O**.
3. After any write operation (`insert`, `update`, `delete`, `upsert`) on a table, all cache entries for that table are **invalidated**.
4. Entries are also evicted when they exceed their TTL or when the LRU limit is reached.

---

## Automatic Invalidation

Cache invalidation is handled automatically — you never need to call `invalidate()` manually in normal usage.

```dart
// This result is cached
final users = await table.findAll();

// This invalidates the 'users' cache entries automatically
await table.insert(User(name: 'Bob', email: 'b@b.com', age: 25));

// This re-executes the query (cache was invalidated)
final users2 = await table.findAll();
```

---

## Manual Invalidation

If you execute raw SQL writes outside of `BaseTable`, invalidate the cache manually:

```dart
await db.rawDatabase.execute("DELETE FROM users WHERE age < 18");
db.cache.invalidate('users'); // pass the table name
```

---

## Disabling the Cache per Query

Pass `useCache: false` to `executeQuery` to always hit the database:

```dart
final freshData = await users.executeQuery(
  users.query().build(),
  useCache: false,
);
```

---

## Diagnostics

Print cache statistics to understand hit rates:

```dart
final diag = db.diagnostics();
print(diag['cache']); // { hits: 142, misses: 38, entries: 47, hitRate: '78.9%' }
```

---

## Reactive Streams and the Cache

Reactive streams (`watchAll`, `watchById`, etc.) **bypass** the cache intentionally — they always re-execute the query so that the stream accurately reflects the latest database state.
