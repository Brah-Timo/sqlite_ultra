import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite_ultra/sqlite_ultra.dart';

void main() {
  late QueryCache cache;
  late SqliteUltraLogger logger;

  setUp(() {
    logger = SqliteUltraLogger(LogLevel.nothing);
    cache = QueryCache(
      policy: CachePolicy(
        ttl: const Duration(seconds: 60),
        maxSize: 5,
      ),
      logger: logger,
    );
  });

  group('QueryCache — basic operations', () {
    test('stores and retrieves a value', () {
      cache.set<String>('k1', 'hello', tableName: 'users');
      expect(cache.get<String>('k1'), equals('hello'));
    });

    test('returns null for a missing key', () {
      expect(cache.get<String>('missing'), isNull);
    });

    test('returns null after clear()', () {
      cache.set<String>('k1', 'hello');
      cache.clear();
      expect(cache.get<String>('k1'), isNull);
    });

    test('invalidateTable removes all entries for that table', () {
      cache.set<String>('k1', 'hello', tableName: 'users');
      cache.set<String>('k2', 'world', tableName: 'users');
      cache.set<String>('k3', 'other', tableName: 'posts');

      cache.invalidateTable('users');

      expect(cache.get<String>('k1'), isNull);
      expect(cache.get<String>('k2'), isNull);
      expect(cache.get<String>('k3'), equals('other'));
    });

    test('invalidateTable does nothing when policy.autoInvalidateOnWrite is false', () {
      final noAutoCache = QueryCache(
        policy: const CachePolicy(autoInvalidateOnWrite: false),
        logger: logger,
      );
      noAutoCache.set<String>('k1', 'hello', tableName: 'users');
      noAutoCache.invalidateTable('users');
      expect(noAutoCache.get<String>('k1'), equals('hello'));
    });
  });

  group('QueryCache — LRU eviction', () {
    test('evicts the oldest entry when at capacity', () {
      for (var i = 0; i < 5; i++) {
        cache.set<String>('k$i', 'value$i');
      }
      expect(cache.stats.size, equals(5));

      // Adding a 6th entry should evict the oldest
      cache.set<String>('k5', 'value5');
      expect(cache.stats.size, equals(5));
      // k0 should have been evicted
      expect(cache.get<String>('k0'), isNull);
      // k5 (newest) should be present
      expect(cache.get<String>('k5'), equals('value5'));
    });
  });

  group('QueryCache — TTL expiry', () {
    test('expired entries are treated as misses', () async {
      final shortCache = QueryCache(
        policy: const CachePolicy(
          ttl: Duration(milliseconds: 50),
          maxSize: 10,
        ),
        logger: logger,
      );
      shortCache.set<String>('k', 'v');
      expect(shortCache.get<String>('k'), equals('v'));

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(shortCache.get<String>('k'), isNull);
    });
  });

  group('QueryCache — statistics', () {
    test('hit rate is 0 with no accesses', () {
      expect(cache.stats.hitRate, equals(0.0));
    });

    test('tracks hits and misses correctly', () {
      cache.set<String>('k', 'v');
      cache.get<String>('k'); // hit
      cache.get<String>('k'); // hit
      cache.get<String>('missing'); // miss
      final stats = cache.stats;
      expect(stats.hits, equals(2));
      expect(stats.misses, equals(1));
      expect(stats.hitRate, closeTo(2 / 3, 0.001));
    });
  });

  group('QueryCache — disabled policy', () {
    test('never stores values when maxSize is 0', () {
      final noCache = QueryCache(
        policy: CachePolicy.none,
        logger: logger,
      );
      noCache.set<String>('k', 'v');
      expect(noCache.get<String>('k'), isNull);
    });
  });

  group('QueryCache — key generation', () {
    test('same SQL + args produce the same key', () {
      final k1 = cache.generateKey('SELECT * FROM users WHERE age > ?', [18]);
      final k2 = cache.generateKey('SELECT * FROM users WHERE age > ?', [18]);
      expect(k1, equals(k2));
    });

    test('different SQL produces different keys', () {
      final k1 = cache.generateKey('SELECT * FROM users', []);
      final k2 = cache.generateKey('SELECT * FROM posts', []);
      expect(k1, isNot(equals(k2)));
    });

    test('different args produce different keys', () {
      final k1 = cache.generateKey('SELECT * FROM users WHERE id = ?', [1]);
      final k2 = cache.generateKey('SELECT * FROM users WHERE id = ?', [2]);
      expect(k1, isNot(equals(k2)));
    });
  });
}
