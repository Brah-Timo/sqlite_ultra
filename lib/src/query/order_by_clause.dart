/// Represents a single `ORDER BY` term.
///
/// Multiple [OrderByClause]s are accumulated by [QueryBuilder.orderBy] and
/// rendered in the order they were added.
class OrderByClause {
  /// Creates an [OrderByClause].
  const OrderByClause({
    required this.column,
    this.ascending = true,
    this.nullsFirst = false,
  });

  /// The column to sort by.
  final String column;

  /// Sort direction.
  ///
  /// `true` → `ASC`, `false` → `DESC`.
  final bool ascending;

  /// When `true`, `NULL` values sort before non-null values.
  ///
  /// Rendered as `NULLS FIRST` / `NULLS LAST`.
  final bool nullsFirst;

  /// Renders this clause as `"column" ASC` / `"column" DESC`.
  String toSqlFragment() {
    final direction = ascending ? 'ASC' : 'DESC';
    final nulls = nullsFirst ? ' NULLS FIRST' : '';
    return '"$column" $direction$nulls';
  }

  @override
  String toString() => toSqlFragment();
}
