import '../src/table/column_definition.dart';

/// Declares a foreign-key relationship on a `@SqliteColumn` field.
///
/// Must be used together with `@SqliteColumn` on the same field.
///
/// ```dart
/// @SqliteColumn(name: 'user_id', nullable: false)
/// @ForeignKey(referencedTable: 'users', referencedColumn: 'id')
/// final int userId;
/// ```
class ForeignKey {
  /// Creates a [ForeignKey] annotation.
  const ForeignKey({
    required this.referencedTable,
    this.referencedColumn = 'id',
    this.onDelete = ForeignKeyAction.cascade,
    this.onUpdate = ForeignKeyAction.noAction,
  });

  /// Name of the referenced table.
  final String referencedTable;

  /// Name of the referenced column in [referencedTable].
  ///
  /// Defaults to `'id'`.
  final String referencedColumn;

  /// Action when the referenced row is deleted.
  ///
  /// Defaults to [ForeignKeyAction.cascade].
  final ForeignKeyAction onDelete;

  /// Action when the referenced row is updated.
  ///
  /// Defaults to [ForeignKeyAction.noAction].
  final ForeignKeyAction onUpdate;
}
