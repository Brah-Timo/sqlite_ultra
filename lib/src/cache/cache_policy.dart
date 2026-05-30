/// Defines the eviction strategy and limits for [QueryCache].
///
/// sqlite_ultra ships four presets — [none], [light], [moderate], and
/// [aggressive] — that cover the most common scenarios.  You can also
/// construct a custom policy with fine-grained control over every parameter.
///
/// ```dart
/// // Custom policy:
/// const myPolicy = CachePolicy(
///   ttl: Duration(minutes: 10),
///   maxSize: 300,
///   autoInvalidateOnWrite: true,
///   excludedTables: {'analytics_events'},
/// );
/// ```
class CachePolicy {
  /// Creates a [CachePolicy].
  const CachePolicy({
    this.ttl = const Duration(minutes: 5),
    this.maxSize = 200,
    this.autoInvalidateOnWrite = true,
    this.excludedTables = const {},
    this.staleWhileRevalidate = false,
  });

  // ─── Presets ───────────────────────────────────────────────────────────────

  /// Disables the cache entirely.  Every read goes directly to SQLite.
  ///
  /// Useful in development or for tables that are always mutated externally.
  static const CachePolicy none = CachePolicy(maxSize: 0);

  /// Short TTL and small cache — suitable for frequently changing data.
  static const CachePolicy light = CachePolicy(
    ttl: Duration(seconds: 30),
    maxSize: 50,
  );

  /// 5-minute TTL and 200 entries — the default.
  ///
  /// A good starting point for most production apps.
  static const CachePolicy moderate = CachePolicy(
    ttl: Duration(minutes: 5),
    maxSize: 200,
  );

  /// 1-hour TTL and 500 entries — for semi-static data.
  ///
  /// Examples: configuration tables, country/currency lists, category trees.
  static const CachePolicy aggressive = CachePolicy(
    ttl: Duration(hours: 1),
    maxSize: 500,
  );

  // ─── Parameters ────────────────────────────────────────────────────────────

  /// Time-to-live for a single cache entry.
  ///
  /// Entries older than [ttl] are treated as misses and re-fetched from SQLite.
  final Duration ttl;

  /// Maximum number of entries in the cache.
  ///
  /// When this limit is reached, the least-recently-used entry is evicted
  /// (LRU eviction strategy).
  ///
  /// Set to `0` to disable caching completely.
  final int maxSize;

  /// When `true` (the default), any write operation (INSERT, UPDATE, DELETE)
  /// clears all cached entries for the affected table immediately.
  ///
  /// Set to `false` if you manage cache invalidation manually via
  /// [CacheInvalidator].
  final bool autoInvalidateOnWrite;

  /// Tables that are never cached, regardless of other settings.
  ///
  /// Useful for append-only event logs or audit tables that change constantly.
  final Set<String> excludedTables;

  /// When `true`, a stale (expired) entry is returned immediately while a
  /// background refresh is triggered.
  ///
  /// This avoids blocking the UI on cache misses at the cost of momentarily
  /// displaying stale data.
  final bool staleWhileRevalidate;

  /// Whether caching is completely disabled.
  bool get isDisabled => maxSize <= 0;

  @override
  String toString() => 'CachePolicy('
      'ttl: $ttl, '
      'maxSize: $maxSize, '
      'autoInvalidate: $autoInvalidateOnWrite'
      ')';
}
