import '../core/sqlite_ultra_logger.dart';
import 'query_cache.dart';

/// A helper that groups cache invalidation calls for multiple tables.
///
/// Use [CacheInvalidator] when you need to manually invalidate caches after
/// a cross-table operation that sqlite_ultra cannot automatically detect —
/// for example, a raw SQL transaction that touches several tables.
///
/// ```dart
/// final invalidator = CacheInvalidator(cache: db.cache, logger: db.logger);
/// await db.transaction((txn) async {
///   await txn.execute('INSERT INTO orders ...');
///   await txn.execute('UPDATE inventory ...');
/// });
/// invalidator.invalidate(['orders', 'inventory']);
/// ```
class CacheInvalidator {
  /// Creates a [CacheInvalidator].
  CacheInvalidator({
    required QueryCache cache,
    required SqliteUltraLogger logger,
  })  : _cache = cache,
        _logger = logger;

  final QueryCache _cache;
  final SqliteUltraLogger _logger;

  /// Invalidates the cache for each table in [tableNames].
  void invalidate(List<String> tableNames) {
    for (final table in tableNames) {
      _cache.invalidateTable(table);
    }
    _logger.debug(
      'CacheInvalidator: invalidated ${tableNames.length} table(s): '
      '${tableNames.join(', ')}',
    );
  }

  /// Invalidates the entire cache.
  void invalidateAll() {
    _cache.clear();
    _logger.debug('CacheInvalidator: entire cache cleared.');
  }
}
