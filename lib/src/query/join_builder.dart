/// The type of SQL JOIN.
enum JoinType {
  /// `INNER JOIN` — only rows with matching values in both tables.
  inner('INNER JOIN'),

  /// `LEFT JOIN` — all rows from the left table, matching rows from the right.
  left('LEFT JOIN'),

  /// `LEFT OUTER JOIN` — explicit alias for [left].
  leftOuter('LEFT OUTER JOIN'),

  /// `CROSS JOIN` — Cartesian product of both tables.
  cross('CROSS JOIN');

  const JoinType(this.keyword);

  /// The SQL keyword sequence.
  final String keyword;
}

/// Represents a single `JOIN … ON …` clause.
///
/// [JoinClause] objects are accumulated by [QueryBuilder.join] and rendered
/// in the order they were added.
class JoinClause {
  /// Creates a [JoinClause].
  const JoinClause({
    required this.table,
    required this.onLeft,
    required this.onRight,
    this.type = JoinType.inner,
    this.alias,
  });

  /// The table to join.
  final String table;

  /// Left-hand side of the `ON` condition, e.g. `'users.id'`.
  final String onLeft;

  /// Right-hand side of the `ON` condition, e.g. `'posts.user_id'`.
  final String onRight;

  /// The join type. Defaults to [JoinType.inner].
  final JoinType type;

  /// Optional alias for the joined table, e.g. `'u'`.
  final String? alias;

  /// Renders the full join clause fragment, e.g.:
  /// `INNER JOIN "posts" ON "users"."id" = "posts"."user_id"`
  String toSqlFragment() {
    final tableRef = alias != null ? '"$table" AS "$alias"' : '"$table"';
    return '${type.keyword} $tableRef ON $onLeft = $onRight';
  }

  @override
  String toString() => toSqlFragment();
}

/// Fluent builder for constructing the JOIN portion of a query.
///
/// Used internally by [QueryBuilder]; not normally instantiated directly.
class JoinBuilder {
  final List<JoinClause> _clauses = [];

  /// Adds an [JoinType.inner] join.
  JoinBuilder innerJoin(String table, String onLeft, String onRight,
      {String? alias}) {
    _clauses.add(JoinClause(
      table: table,
      onLeft: onLeft,
      onRight: onRight,
      alias: alias,
    ));
    return this;
  }

  /// Adds a [JoinType.left] join.
  JoinBuilder leftJoin(String table, String onLeft, String onRight,
      {String? alias}) {
    _clauses.add(JoinClause(
      table: table,
      onLeft: onLeft,
      onRight: onRight,
      type: JoinType.left,
      alias: alias,
    ));
    return this;
  }

  /// Adds a [JoinType.cross] join.
  JoinBuilder crossJoin(String table) {
    _clauses.add(JoinClause(
      table: table,
      onLeft: '',
      onRight: '',
      type: JoinType.cross,
    ));
    return this;
  }

  /// Returns all accumulated [JoinClause]s.
  List<JoinClause> get clauses => List.unmodifiable(_clauses);

  /// Renders the full JOIN portion of a query.
  String toSqlFragment() => _clauses.map((c) => c.toSqlFragment()).join(' ');

  /// Whether any joins have been added.
  bool get isEmpty => _clauses.isEmpty;
}
