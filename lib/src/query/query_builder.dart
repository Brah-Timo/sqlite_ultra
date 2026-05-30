import '../model/base_model.dart';
import '../model/model_mapper.dart';
import 'join_builder.dart';
import 'order_by_clause.dart';
import 'typed_query.dart';
import 'where_clause.dart';

/// Fluent, type-safe query builder.
///
/// Every method returns `this` so calls can be chained. Call [build] to
/// produce an immutable [TypedQuery] ready for execution.
///
/// ```dart
/// final query = db.users
///   .query()
///   .where('age',    18,       op: WhereOperator.greaterOrEq)
///   .and('is_active', 1)
///   .orderBy('name')
///   .limit(20)
///   .build();
///
/// final result = await db.users.executeQuery(query);
/// ```
class QueryBuilder<T extends BaseModel> {
  /// Creates a [QueryBuilder].
  QueryBuilder({
    required String tableName,
    required ModelMapper<T> mapper,
  })  : _tableName = tableName,
        _mapper = mapper;

  final String _tableName;
  final ModelMapper<T> _mapper;

  final List<WhereClause> _where = [];
  final List<OrderByClause> _order = [];
  final JoinBuilder _joins = JoinBuilder();
  int? _limit;
  int? _offset;
  bool _distinct = false;
  List<String>? _selectedColumns;
  List<String>? _groupBy;
  String? _having;

  // ─── WHERE ─────────────────────────────────────────────────────────────────

  /// Adds an `AND column OP value` predicate.
  ///
  /// On the first call there is no preceding logical operator (no `AND` is
  /// prepended). On subsequent calls the operator defaults to `AND`.
  QueryBuilder<T> where(
    String column,
    dynamic value, {
    WhereOperator op = WhereOperator.equals,
  }) {
    _where.add(
      WhereClause(column: column, value: value, operator: op),
    );
    return this;
  }

  /// Adds an explicit `AND column OP value` predicate.
  QueryBuilder<T> and(
    String column,
    dynamic value, {
    WhereOperator op = WhereOperator.equals,
  }) {
    _where.add(
      WhereClause(
        column: column,
        value: value,
        operator: op,
        logical: LogicalOperator.and,
      ),
    );
    return this;
  }

  /// Adds an `OR column OP value` predicate.
  QueryBuilder<T> or(
    String column,
    dynamic value, {
    WhereOperator op = WhereOperator.equals,
  }) {
    _where.add(
      WhereClause(
        column: column,
        value: value,
        operator: op,
        logical: LogicalOperator.or,
      ),
    );
    return this;
  }

  /// Adds a `column LIKE %value%` predicate.
  QueryBuilder<T> whereLike(String column, String pattern) {
    _where.add(WhereClause(column: column, value: pattern, operator: WhereOperator.like));
    return this;
  }

  /// Adds a `column NOT LIKE %value%` predicate.
  QueryBuilder<T> whereNotLike(String column, String pattern) {
    _where.add(WhereClause(column: column, value: pattern, operator: WhereOperator.notLike));
    return this;
  }

  /// Adds a `column IN (values)` predicate.
  QueryBuilder<T> whereIn(String column, List<dynamic> values) {
    _where.add(WhereClause.inList(column: column, values: values));
    return this;
  }

  /// Adds a `column NOT IN (values)` predicate.
  QueryBuilder<T> whereNotIn(String column, List<dynamic> values) {
    _where.add(WhereClause.notInList(column: column, values: values));
    return this;
  }

  /// Adds a `column BETWEEN from AND to` predicate.
  QueryBuilder<T> whereBetween(
    String column,
    dynamic from,
    dynamic to,
  ) {
    _where.add(
      WhereClause.betweenValues(column: column, from: from, to: to),
    );
    return this;
  }

  /// Adds a `column IS NULL` predicate.
  QueryBuilder<T> whereNull(String column) {
    _where.add(WhereClause(
      column: column,
      value: null,
      operator: WhereOperator.isNull,
    ));
    return this;
  }

  /// Adds a `column IS NOT NULL` predicate.
  QueryBuilder<T> whereNotNull(String column) {
    _where.add(WhereClause(
      column: column,
      value: null,
      operator: WhereOperator.isNotNull,
    ));
    return this;
  }

  // ─── ORDER BY ──────────────────────────────────────────────────────────────

  /// Adds an `ORDER BY column [ASC|DESC]` term.
  QueryBuilder<T> orderBy(String column, {bool ascending = true}) {
    _order.add(OrderByClause(column: column, ascending: ascending));
    return this;
  }

  /// Adds an `ORDER BY column ASC` term.
  QueryBuilder<T> orderByAsc(String column) =>
      orderBy(column);

  /// Adds an `ORDER BY column DESC` term.
  QueryBuilder<T> orderByDesc(String column) =>
      orderBy(column, ascending: false);

  // ─── JOIN ──────────────────────────────────────────────────────────────────

  /// Adds an `INNER JOIN table ON left = right` clause.
  QueryBuilder<T> innerJoin(
    String table,
    String onLeft,
    String onRight, {
    String? alias,
  }) {
    _joins.innerJoin(table, onLeft, onRight, alias: alias);
    return this;
  }

  /// Adds a `LEFT JOIN table ON left = right` clause.
  QueryBuilder<T> leftJoin(
    String table,
    String onLeft,
    String onRight, {
    String? alias,
  }) {
    _joins.leftJoin(table, onLeft, onRight, alias: alias);
    return this;
  }

  // ─── LIMIT / OFFSET ────────────────────────────────────────────────────────

  /// Sets the maximum number of rows to return.
  QueryBuilder<T> limit(int count) {
    _limit = count;
    return this;
  }

  /// Sets the number of rows to skip before returning results.
  QueryBuilder<T> offset(int skip) {
    _offset = skip;
    return this;
  }

  /// Convenience helper — equivalent to [limit] + [offset] for pagination.
  ///
  /// [page] is zero-based, [pageSize] is the number of rows per page.
  QueryBuilder<T> paginate({required int page, required int pageSize}) {
    _limit = pageSize;
    _offset = page * pageSize;
    return this;
  }

  // ─── SELECT ────────────────────────────────────────────────────────────────

  /// Selects only the given [columns].
  QueryBuilder<T> select(List<String> columns) {
    _selectedColumns = columns;
    return this;
  }

  // ─── DISTINCT ──────────────────────────────────────────────────────────────

  /// Adds `SELECT DISTINCT`.
  QueryBuilder<T> distinct() {
    _distinct = true;
    return this;
  }

  // ─── GROUP BY / HAVING ─────────────────────────────────────────────────────

  /// Adds a `GROUP BY` clause.
  QueryBuilder<T> groupBy(List<String> columns) {
    _groupBy = columns;
    return this;
  }

  /// Adds a `HAVING` expression.
  QueryBuilder<T> having(String expression) {
    _having = expression;
    return this;
  }

  // ─── Build ─────────────────────────────────────────────────────────────────

  /// Compiles all accumulated clauses into an immutable [TypedQuery].
  TypedQuery<T> build() => TypedQuery<T>(
        tableName: _tableName,
        mapper: _mapper,
        whereClauses: List.unmodifiable(_where),
        orderByClauses: List.unmodifiable(_order),
        joins: List.unmodifiable(_joins.clauses),
        limit: _limit,
        offset: _offset,
        distinct: _distinct,
        selectedColumns: _selectedColumns != null
            ? List.unmodifiable(_selectedColumns!)
            : null,
        groupByColumns: _groupBy,
        havingClause: _having,
      );
}
