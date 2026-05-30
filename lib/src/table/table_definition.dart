import 'column_definition.dart';

/// A complete description of a SQLite table.
///
/// [TableDefinition] instances are either created manually or produced by the
/// sqlite_ultra code generator from `@SqliteTable` annotated classes.  They
/// are consumed by [MigrationManager] to build `CREATE TABLE` statements and
/// diff schemas for automatic migrations.
///
/// ```dart
/// const usersTable = TableDefinition(
///   name: 'users',
///   columns: [
///     ColumnDefinition(name: 'id',    sqliteType: 'INTEGER', isPrimaryKey: true, autoIncrement: true),
///     ColumnDefinition(name: 'name',  sqliteType: 'TEXT',    nullable: false),
///     ColumnDefinition(name: 'email', sqliteType: 'TEXT',    nullable: false, unique: true),
///   ],
/// );
/// ```
class TableDefinition {
  /// Creates a [TableDefinition].
  const TableDefinition({
    required this.name,
    required this.columns,
    this.foreignKeys = const [],
    this.indexes = const [],
    this.withoutRowId = false,
    this.strict = false,
  });

  /// SQLite table name.
  final String name;

  /// Ordered list of column definitions.
  ///
  /// The order determines the column order in `CREATE TABLE`.
  final List<ColumnDefinition> columns;

  /// Foreign key constraints for this table.
  final List<ForeignKeyDefinition> foreignKeys;

  /// Index definitions associated with this table.
  final List<IndexDefinition> indexes;

  /// When `true`, the generated `CREATE TABLE` statement includes
  /// `WITHOUT ROWID` (requires an explicit primary key).
  final bool withoutRowId;

  /// When `true`, the generated `CREATE TABLE` statement includes `STRICT`
  /// (requires SQLite ≥ 3.37.0).
  final bool strict;

  // ─── Convenience accessors ─────────────────────────────────────────────────

  /// Returns the primary-key column(s) for this table.
  List<ColumnDefinition> get primaryKeyColumns =>
      columns.where((c) => c.isPrimaryKey).toList();

  /// Returns `true` if the table has a single auto-increment integer PK.
  bool get hasAutoIncrementPk =>
      primaryKeyColumns.length == 1 &&
      primaryKeyColumns.first.autoIncrement &&
      primaryKeyColumns.first.sqliteType == 'INTEGER';

  /// Returns the column with [name], or `null` if it does not exist.
  ColumnDefinition? columnByName(String name) {
    for (final c in columns) {
      if (c.name == name) return c;
    }
    return null;
  }

  /// Returns a copy of this definition with the given fields overridden.
  TableDefinition copyWith({
    String? name,
    List<ColumnDefinition>? columns,
    List<ForeignKeyDefinition>? foreignKeys,
    List<IndexDefinition>? indexes,
    bool? withoutRowId,
    bool? strict,
  }) =>
      TableDefinition(
        name: name ?? this.name,
        columns: columns ?? this.columns,
        foreignKeys: foreignKeys ?? this.foreignKeys,
        indexes: indexes ?? this.indexes,
        withoutRowId: withoutRowId ?? this.withoutRowId,
        strict: strict ?? this.strict,
      );

  @override
  String toString() => 'TableDefinition($name, ${columns.length} columns)';
}
