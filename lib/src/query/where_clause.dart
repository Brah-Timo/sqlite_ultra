/// The comparison operator applied in a `WHERE` condition.
enum WhereOperator {
  /// `column = ?`
  equals,

  /// `column != ?`
  notEquals,

  /// `column > ?`
  greaterThan,

  /// `column >= ?`
  greaterOrEq,

  /// `column < ?`
  lessThan,

  /// `column <= ?`
  lessOrEq,

  /// `column LIKE ?` — sqlite_ultra wraps the value with `%` automatically.
  like,

  /// `column NOT LIKE ?`
  notLike,

  /// `column IS NULL`
  isNull,

  /// `column IS NOT NULL`
  isNotNull,

  /// `column IN (?, ?, …)`
  inList,

  /// `column BETWEEN ? AND ?`
  between,

  /// `column NOT IN (?, ?, …)`
  notInList,
}

/// Logical combinator between two consecutive [WhereClause]s.
enum LogicalOperator {
  /// `AND`
  and,

  /// `OR`
  or,
}

/// A single predicate in a `WHERE` expression.
///
/// [WhereClause] instances are created by [QueryBuilder] and stored in
/// [TypedQuery.whereClauses].
class WhereClause {
  /// Creates a [WhereClause].
  const WhereClause({
    required this.column,
    required this.value,
    this.operator = WhereOperator.equals,
    this.logical = LogicalOperator.and,
  });

  /// Convenience constructor for `IN (…)` predicates.
  const WhereClause.inList({
    required this.column,
    required List<dynamic> values,
    this.logical = LogicalOperator.and,
  })  : value = values,
        operator = WhereOperator.inList;

  /// Convenience constructor for `NOT IN (…)` predicates.
  const WhereClause.notInList({
    required this.column,
    required List<dynamic> values,
    this.logical = LogicalOperator.and,
  })  : value = values,
        operator = WhereOperator.notInList;

  /// Convenience constructor for `BETWEEN ? AND ?` predicates.
  ///
  /// Pass `from` and `to` as a two-element list `[from, to]` in [value].
  const WhereClause.between({
    required this.column,
    required dynamic from,
    required dynamic to,
    this.logical = LogicalOperator.and,
  })  : value = const [null, null], // placeholder — actual values set below
        operator = WhereOperator.between;

  // ignore: prefer_constructors_over_static_methods
  /// Constructs a proper BETWEEN clause with [from] and [to].
  static WhereClause betweenValues({
    required String column,
    required dynamic from,
    required dynamic to,
    LogicalOperator logical = LogicalOperator.and,
  }) =>
      _BetweenClause(
        column: column,
        from: from,
        to: to,
        logical: logical,
      );

  /// The column name.
  final String column;

  /// The comparison value(s).
  ///
  /// - For [WhereOperator.inList] / [WhereOperator.notInList]: a `List<dynamic>`.
  /// - For [WhereOperator.between]: use [WhereClause.betweenValues] factory.
  /// - For [WhereOperator.isNull] / [WhereOperator.isNotNull]: ignored.
  /// - Otherwise: a scalar value.
  final dynamic value;

  /// The comparison operator.
  final WhereOperator operator;

  /// How this clause is combined with the previous one.
  final LogicalOperator logical;

  /// Returns the positional binding arguments for this clause.
  List<dynamic> get bindingArgs {
    switch (operator) {
      case WhereOperator.isNull:
      case WhereOperator.isNotNull:
        return [];
      case WhereOperator.inList:
      case WhereOperator.notInList:
        return (value as List<dynamic>).toList();
      case WhereOperator.between:
        return (this is _BetweenClause)
            ? [(this as _BetweenClause).from, (this as _BetweenClause).to]
            : [value, value];
      case WhereOperator.like:
      case WhereOperator.notLike:
        return ['%$value%'];
      default:
        return [value];
    }
  }

  /// Renders this clause as a SQL fragment (without binding values).
  String toSqlFragment() {
    switch (operator) {
      case WhereOperator.equals:      return '"$column" = ?';
      case WhereOperator.notEquals:   return '"$column" != ?';
      case WhereOperator.greaterThan: return '"$column" > ?';
      case WhereOperator.greaterOrEq: return '"$column" >= ?';
      case WhereOperator.lessThan:    return '"$column" < ?';
      case WhereOperator.lessOrEq:    return '"$column" <= ?';
      case WhereOperator.like:        return '"$column" LIKE ?';
      case WhereOperator.notLike:     return '"$column" NOT LIKE ?';
      case WhereOperator.isNull:      return '"$column" IS NULL';
      case WhereOperator.isNotNull:   return '"$column" IS NOT NULL';
      case WhereOperator.inList:
        final placeholders =
            List.filled((value as List).length, '?').join(', ');
        return '"$column" IN ($placeholders)';
      case WhereOperator.notInList:
        final placeholders =
            List.filled((value as List).length, '?').join(', ');
        return '"$column" NOT IN ($placeholders)';
      case WhereOperator.between:
        return '"$column" BETWEEN ? AND ?';
    }
  }
}

// Internal subclass that stores from/to for BETWEEN.
class _BetweenClause extends WhereClause {
  const _BetweenClause({
    required super.column,
    required this.from,
    required this.to,
    super.logical,
  }) : super(
          value: null,
          operator: WhereOperator.between,
        );

  final dynamic from;
  final dynamic to;

  @override
  List<dynamic> get bindingArgs => [from, to];
}
