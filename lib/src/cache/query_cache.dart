import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../core/sqlite_ultra_logger.dart';
import 'cache_entry.dart';
import 'cache_policy.dart';

/// An in-memory LRU + TTL cache for SQLite query results.
///
/// [QueryCache] sits between [BaseTable] and the raw sqflite database.
/// When a SELECT query is executed, the result is stored under an MD5
/// key derived from the SQL string and binding arguments.  Subsequent
/// identical queries are served from memory without touching the file system.
///
/// **Cache invalidation** happens automatically whenever a write operation
/// ([insert], [update], [delete], [upsert], batch variants) is performed on
/// a tracked table — the whole table's cached entries are cleared atomically.
///
/// Cache behaviour is controlled by [CachePolicy] (TTL, max size, excluded
/// tables, stale-while-revalidate).
class QueryCache {
  /// Creates a [QueryCache] with the given [policy].
  QueryCache({
    required CachePolicy policy,
    required SqliteUltraLogger logger,
  })  : _policy = policy,
        _logger = logger;

  final CachePolicy _policy;
  final SqliteUltraLogger _logger;

  // LinkedHashMap preserves insertion order — oldest key is first (LRU).
  final _entries = <String, CacheEntry>{};

  // Per-table key tracking for targeted invalidation.
  final _tableKeys = <String, Set<String>>{};

  int _hits = 0;
  int _misses = 0;

  // ─── Key generation ────────────────────────────────────────────────────────

  /// Generates a stable, fixed-length key from a SQL string and its binding
  /// arguments.
  ///
  /// The key is the MD5 hex digest of `"$sql:${jsonEncode(args)}"`.
  String generateKey(String sql, List<dynamic> args) {
    final content = '$sql:${jsonEncode(args)}';
    return md5.convert(utf8.encode(content)).toString();
  }

  // ─── Read ──────────────────────────────────────────────────────────────────

  /// Returns the cached value for [key], or `null` on a miss or expiry.
  T? get<T>(String key) {
    if (_policy.isDisabled) return null;

    final entry = _entries[key];
    if (entry == null) {
      _misses++;
      return null;
    }

    if (entry.isExpired(_policy.ttl)) {
      // Stale-while-revalidate: return the stale value but still count it as
      // a miss so the caller knows to refresh.
      if (_policy.staleWhileRevalidate) {
        _misses++;
        _logger.debug('Cache STALE for key: ${_shortKey(key)}');
        return entry.value as T?;
      }
      _entries.remove(key);
      _tableKeys.forEach((_, keys) => keys.remove(key));
      _misses++;
      _logger.debug('Cache EXPIRED for key: ${_shortKey(key)}');
      return null;
    }

    // LRU: move the accessed entry to the end of the linked-hash-map.
    _entries
      ..remove(key)
      ..[key] = entry.withUpdatedAccess();
    _hits++;
    _logger.debug('Cache HIT for key: ${_shortKey(key)}');
    return entry.value as T?;
  }

  // ─── Write ─────────────────────────────────────────────────────────────────

  /// Stores [value] under [key] associated with [tableName].
  ///
  /// If the cache is at capacity, the least-recently-used entry is evicted
  /// first (LRU eviction).
  void set<T>(String key, T value, {String? tableName}) {
    if (_policy.isDisabled) return;

    // LRU eviction when at capacity.
    if (_entries.length >= _policy.maxSize) {
      final evictedKey = _entries.keys.first;
      _entries.remove(evictedKey);
      _tableKeys.forEach((_, keys) => keys.remove(evictedKey));
      _logger.debug('Cache EVICTED LRU entry: ${_shortKey(evictedKey)}');
    }

    _entries[key] = CacheEntry(
      value: value,
      createdAt: DateTime.now(),
    );

    if (tableName != null) {
      (_tableKeys[tableName] ??= {}).add(key);
    }

    _logger.debug('Cache SET for key: ${_shortKey(key)}');
  }

  // ─── Invalidation ──────────────────────────────────────────────────────────

  /// Removes all cached entries associated with [tableName].
  ///
  /// Called automatically by [BaseTable] after every write when
  /// [CachePolicy.autoInvalidateOnWrite] is `true`.
  void invalidateTable(String tableName) {
    if (!_policy.autoInvalidateOnWrite) return;
    if (_policy.excludedTables.contains(tableName)) return;

    final keys = _tableKeys[tableName];
    if (keys != null && keys.isNotEmpty) {
      for (final k in keys) {
        _entries.remove(k);
      }
      final count = keys.length;
      keys.clear();
      _logger.debug(
        'Cache INVALIDATED $count entries for table: $tableName',
      );
    } else {
      // Fallback: clear everything if table tracking is unavailable.
      final before = _entries.length;
      _entries.clear();
      _tableKeys.clear();
      _logger.debug(
        'Cache FULL CLEAR ($before entries) triggered by write to: $tableName',
      );
    }
  }

  /// Removes all entries regardless of table.
  void clear() {
    _entries.clear();
    _tableKeys.clear();
    _logger.debug('Cache CLEARED completely.');
  }

  // ─── Stats ─────────────────────────────────────────────────────────────────

  /// Returns a snapshot of cache performance statistics.
  CacheStats get stats => CacheStats(
        size: _entries.length,
        maxSize: _policy.maxSize,
        hits: _hits,
        misses: _misses,
        hitRate: _hitRate,
      );

  // ─── Private helpers ───────────────────────────────────────────────────────

  double get _hitRate {
    final total = _hits + _misses;
    return total == 0 ? 0 : _hits / total;
  }

  String _shortKey(String key) => '${key.substring(0, min(8, key.length))}…';
}

// ─── Stats DTO ────────────────────────────────────────────────────────────────

/// Snapshot of [QueryCache] performance metrics.
class CacheStats {
  /// Creates a [CacheStats].
  const CacheStats({
    required this.size,
    required this.maxSize,
    required this.hits,
    required this.misses,
    required this.hitRate,
  });

  /// Current number of entries in the cache.
  final int size;

  /// Maximum allowed entries ([CachePolicy.maxSize]).
  final int maxSize;

  /// Number of successful cache lookups.
  final int hits;

  /// Number of cache lookups that resulted in a miss or expiry.
  final int misses;

  /// `hits / (hits + misses)` — value between 0.0 and 1.0.
  final double hitRate;

  @override
  String toString() => 'CacheStats('
      'size: $size/$maxSize, '
      'hits: $hits, '
      'misses: $misses, '
      'hitRate: ${(hitRate * 100).toStringAsFixed(1)}%'
      ')';
}
