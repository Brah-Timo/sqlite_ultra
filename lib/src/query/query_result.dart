import '../model/base_model.dart';

/// The result of executing a [TypedQuery].
///
/// Contains the deserialised list of [T] items together with diagnostic
/// metadata useful for logging and debugging.
class QueryResult<T extends BaseModel> {
  /// Creates a [QueryResult].
  const QueryResult({
    required this.items,
    required this.sql,
    required this.args,
    this.fromCache = false,
    this.executionMs,
  });

  /// The deserialised rows returned by the query.
  final List<T> items;

  /// The SQL string that was executed.
  final String sql;

  /// The positional binding arguments used.
  final List<dynamic> args;

  /// Whether the result was served from the [QueryCache].
  final bool fromCache;

  /// Execution time in milliseconds (for queries that were timed).
  final int? executionMs;

  // ─── Convenience accessors ─────────────────────────────────────────────────

  /// `true` if no rows were returned.
  bool get isEmpty => items.isEmpty;

  /// `true` if at least one row was returned.
  bool get isNotEmpty => items.isNotEmpty;

  /// The number of rows returned.
  int get length => items.length;

  /// The first item, or `null` if [isEmpty].
  T? get firstOrNull => items.isEmpty ? null : items.first;

  /// The last item, or `null` if [isEmpty].
  T? get lastOrNull => items.isEmpty ? null : items.last;

  // ─── Transformations ───────────────────────────────────────────────────────

  /// Returns a new [QueryResult] whose [items] list is filtered by [test].
  QueryResult<T> where(bool Function(T) test) => QueryResult<T>(
        items: items.where(test).toList(),
        sql: sql,
        args: args,
        fromCache: fromCache,
        executionMs: executionMs,
      );

  /// Returns a new [QueryResult] whose [items] are mapped to [R].
  QueryResult<R> mapItems<R extends BaseModel>(R Function(T) convert) =>
      QueryResult<R>(
        items: items.map(convert).toList(),
        sql: sql,
        args: args,
        fromCache: fromCache,
        executionMs: executionMs,
      );

  @override
  String toString() => 'QueryResult<$T>('
      'count: ${items.length}, '
      'fromCache: $fromCache'
      '${executionMs != null ? ", ${executionMs}ms" : ""}'
      ')';
}
