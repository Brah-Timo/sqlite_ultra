import 'package:sqflite/sqflite.dart';

import '../model/base_model.dart';
import '../model/model_mapper.dart';
import 'join_builder.dart';
import 'order_by_clause.dart';
import 'query_result.dart';
import 'where_clause.dart';

/// An immutable, compiled query ready to be executed against a [DatabaseExecutor].
///
/// [TypedQuery] instances are produced by [QueryBuilder.build] and carry the
/// full query specification: table name, WHERE conditions, ORDER BY, LIMIT,
/// OFFSET, selected columns, and optional JOINs.
///
/// Use [toSqlString] to inspect the generated SQL, or [execute] to run it.
class TypedQuery<T extends BaseModel> {
  /// Creates a [TypedQuery].
  const TypedQuery({
    required this.tableName,
    required this.mapper,
    this.whereClauses = const [],
    this.orderByClauses = const [],
    this.joins = const [],
    this.limit,
    this.offset,
    this.distinct = false,
    this.selectedColumns,
    this.groupByColumns,
    this.havingClause,
  });

  /// The primary table name.
  final String tableName;

  /// The [ModelMapper] used to deserialise raw rows.
  final ModelMapper<T> mapper;

  /// Ordered list of `WHERE` predicates.
  final List<WhereClause> whereClauses;

  /// Ordered list of `ORDER BY` terms.
  final List<OrderByClause> orderByClauses;

  /// `JOIN` clauses.
  final List<JoinClause> joins;

  /// `LIMIT` value, or `null` for no limit.
  final int? limit;

  /// `OFFSET` value, or `null` for no offset.
  final int? offset;

  /// Whether `DISTINCT` is included.
  final bool distinct;

  /// Explicit list of columns to select, or `null` for `*`.
  final List<String>? selectedColumns;

  /// Columns for `GROUP BY`, or `null` for none.
  final List<String>? groupByColumns;

  /// `HAVING` clause expression, or `null` for none.
  final String? havingClause;

  // ─── SQL rendering ─────────────────────────────────────────────────────────

  /// Renders the full SQL string for this query.
  ///
  /// Positional `?` placeholders match [bindingArgs] in order.
  String toSqlString() {
    final selectPart = selectedColumns != null
        ? selectedColumns!.map((c) => '"$c"').join(', ')
        : '*';
    final distinctPart = distinct ? 'DISTINCT ' : '';

    var sql = 'SELECT $distinctPart$selectPart FROM "$tableName"';

    if (joins.isNotEmpty) {
      sql += ' ${joins.map((j) => j.toSqlFragment()).join(' ')}';
    }

    if (whereClauses.isNotEmpty) {
      sql += ' WHERE ${_buildWhereSql()}';
    }

    if (groupByColumns != null && groupByColumns!.isNotEmpty) {
      sql += ' GROUP BY ${groupByColumns!.map((c) => '"$c"').join(', ')}';
    }

    if (havingClause != null) {
      sql += ' HAVING $havingClause';
    }

    if (orderByClauses.isNotEmpty) {
      sql +=
          ' ORDER BY ${orderByClauses.map((o) => o.toSqlFragment()).join(', ')}';
    }

    if (limit != null) sql += ' LIMIT $limit';
    if (offset != null) sql += ' OFFSET $offset';

    return sql;
  }

  /// Returns the positional binding arguments in the same order as the `?`
  /// placeholders in [toSqlString].
  List<dynamic> get bindingArgs {
    final args = <dynamic>[];
    for (final clause in whereClauses) {
      args.addAll(clause.bindingArgs);
    }
    return args;
  }

  // ─── Execution ─────────────────────────────────────────────────────────────

  /// Executes the query against [db] and returns a [QueryResult].
  Future<QueryResult<T>> execute(DatabaseExecutor db) async {
    final sql = toSqlString();
    final args = bindingArgs;
    final stopwatch = Stopwatch()..start();
    final rawRows = await db.rawQuery(sql, args.isEmpty ? null : args);
    stopwatch.stop();
    final items = rawRows.map(mapper.fromMap).toList();
    return QueryResult<T>(
      items: items,
      sql: sql,
      args: args,
      executionMs: stopwatch.elapsedMilliseconds,
    );
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  String _buildWhereSql() {
    final buffer = StringBuffer();
    for (var i = 0; i < whereClauses.length; i++) {
      final clause = whereClauses[i];
      if (i > 0) {
        final logicalStr =
            clause.logical == LogicalOperator.or ? ' OR ' : ' AND ';
        buffer.write(logicalStr);
      }
      buffer.write(clause.toSqlFragment());
    }
    return buffer.toString();
  }
}
