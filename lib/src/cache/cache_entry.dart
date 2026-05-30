/// A single entry stored in the [QueryCache].
///
/// Each entry holds the cached [value], the time it was created, and the time
/// it was most recently accessed (used for LRU eviction ordering).
class CacheEntry {
  /// Creates a [CacheEntry].
  const CacheEntry({
    required this.value,
    required this.createdAt,
    DateTime? lastAccessedAt,
  }) : lastAccessedAt = lastAccessedAt ?? createdAt;

  /// The cached value — typically `List<BaseModel>`.
  final Object? value;

  /// When the entry was inserted.
  final DateTime createdAt;

  /// When the entry was last read.  Updated on every cache hit.
  final DateTime lastAccessedAt;

  // ─── Helpers ───────────────────────────────────────────────────────────────

  /// Returns `true` if the entry is older than [ttl].
  bool isExpired(Duration ttl) =>
      DateTime.now().difference(createdAt) > ttl;

  /// Returns the entry's age.
  Duration get age => DateTime.now().difference(createdAt);

  /// Returns a copy of this entry with [lastAccessedAt] updated to now.
  CacheEntry withUpdatedAccess() => CacheEntry(
        value: value,
        createdAt: createdAt,
        lastAccessedAt: DateTime.now(),
      );

  @override
  String toString() =>
      'CacheEntry(age: ${age.inSeconds}s, expired: false)';
}
