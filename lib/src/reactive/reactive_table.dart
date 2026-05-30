import 'package:rxdart/rxdart.dart';

import '../model/base_model.dart';
import '../query/query_builder.dart';
import '../query/typed_query.dart';
import '../table/base_table.dart';
import 'change_event.dart';

/// Mixin that adds reactive (Stream-based) query capabilities to [BaseTable].
///
/// Mix this into a [BaseTable] subclass to expose [watchAll], [watchById],
/// [watchQuery], and [watchCount].
///
/// The streams are powered by [TableWatcher] + RxDart's [BehaviorSubject].
/// They emit whenever the underlying table changes, making them ideal for
/// driving Flutter widgets via [StreamBuilder].
///
/// ```dart
/// class UsersTable extends BaseTable<User> with ReactiveTableMixin<User> { … }
///
/// // In a widget:
/// StreamBuilder<List<User>>(
///   stream: db.users.watchAll(),
///   builder: (ctx, snap) { … },
/// );
/// ```
mixin ReactiveTableMixin<T extends BaseModel> on BaseTable<T> {
  // ─── Core reactive helpers ─────────────────────────────────────────────────

  /// Returns a stream that emits a fresh result list every time the table
  /// changes.
  ///
  /// The stream starts with an [ChangeType.initial] event so the first
  /// value is emitted immediately upon subscription.
  ///
  /// Identical consecutive results are suppressed (distinctness is checked by
  /// ID equality so that reference inequality does not cause spurious redraws).
  Stream<List<T>> watchQuery(TypedQuery<T> query) {
    return tableWatcher
        .watch(tableName)
        .startWith(
          ChangeEvent(tableName: tableName, type: ChangeType.initial),
        )
        .switchMap((_) => Stream.fromFuture(executeQuery(query)))
        .distinct(
          (prev, next) =>
              prev.length == next.length &&
              _listsEqualById(prev, next),
        );
  }

  // ─── Convenience stream methods ────────────────────────────────────────────

  /// Stream of all rows in the table, unordered.
  Stream<List<T>> watchAll() => watchQuery(
        QueryBuilder<T>(tableName: tableName, mapper: this).build(),
      );

  /// Stream for a single row identified by [id].
  ///
  /// Emits the row (or `null` if it was deleted) every time the table changes.
  Stream<T?> watchById(dynamic id) {
    return tableWatcher
        .watch(tableName)
        .startWith(
          ChangeEvent(tableName: tableName, type: ChangeType.initial),
        )
        .switchMap((_) => Stream.fromFuture(findById(id)))
        .distinct();
  }

  /// Stream of the row count for the table, optionally filtered.
  Stream<int> watchCount({TypedQuery<T>? query}) {
    return tableWatcher
        .watch(tableName)
        .startWith(
          ChangeEvent(tableName: tableName, type: ChangeType.initial),
        )
        .switchMap((_) => Stream.fromFuture(count(query: query)))
        .distinct();
  }

  /// Stream driven by a custom [QueryBuilder] factory.
  ///
  /// ```dart
  /// users.watchWhere((t) => t.query().where('age', 18, op: WhereOperator.greaterOrEq));
  /// ```
  Stream<List<T>> watchWhere(
    QueryBuilder<T> Function(ReactiveTableMixin<T>) builder,
  ) =>
      watchQuery(builder(this).build());

  /// Stream that watches multiple tables simultaneously.
  ///
  /// Use this for queries that JOIN across tables — pass the names of all
  /// tables that could affect the result.
  Stream<List<T>> watchQueryAcross(
    TypedQuery<T> query,
    List<String> additionalTables,
  ) {
    final allTables = [tableName, ...additionalTables];
    return tableWatcher
        .watchMultiple(allTables)
        .startWith(
          ChangeEvent(tableName: tableName, type: ChangeType.initial),
        )
        .switchMap((_) => Stream.fromFuture(executeQuery(query)))
        .distinct((a, b) => a.length == b.length && _listsEqualById(a, b));
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  bool _listsEqualById(List<T> a, List<T> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i].primaryKeyValue != b[i].primaryKeyValue) return false;
    }
    return true;
  }
}
