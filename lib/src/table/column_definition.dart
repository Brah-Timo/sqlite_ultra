/// The set of SQLite storage classes used in column definitions.
enum SqliteStorageClass {
  /// UTF-8 or UTF-16 text string.
  text,

  /// Signed integer (1–8 bytes depending on magnitude).
  integer,

  /// 8-byte IEEE floating-point number.
  real,

  /// Raw binary data.
  blob,

  /// Numeric affinity (stores as INTEGER or REAL when lossless).
  numeric,
}

/// Defines a single column in a [TableDefinition].
///
/// Instances are created either manually or by the sqlite_ultra code
/// generator when it processes `@SqliteColumn` annotations.
class ColumnDefinition {
  /// Creates a [ColumnDefinition].
  const ColumnDefinition({
    required this.name,
    required this.sqliteType,
    this.isPrimaryKey = false,
    this.autoIncrement = false,
    this.nullable = true,
    this.unique = false,
    this.defaultValue,
    this.dartType,
    this.checkConstraint,
  }) : assert(
          !autoIncrement || isPrimaryKey,
          'autoIncrement can only be true when isPrimaryKey is also true.',
        );

  /// Column name as stored in the SQLite file.
  final String name;

  /// SQLite type affinity string, e.g. `'INTEGER'`, `'TEXT'`, `'REAL'`.
  final String sqliteType;

  /// Whether this column is part of the primary key.
  final bool isPrimaryKey;

  /// Whether the primary key auto-increments.
  ///
  /// Only valid when [isPrimaryKey] is `true`.
  final bool autoIncrement;

  /// Whether `NULL` values are allowed.
  ///
  /// When `false` a `NOT NULL` constraint is added.
  final bool nullable;

  /// Whether a `UNIQUE` constraint is added.
  final bool unique;

  /// Optional `DEFAULT` value expression (e.g. `'0'`, `'CURRENT_TIMESTAMP'`).
  ///
  /// The value is inserted verbatim into the `CREATE TABLE` statement, so
  /// string literals must include their surrounding quotes:
  /// `defaultValue: "'active'"`.
  final dynamic defaultValue;

  /// The Dart type name for this column, used by the code generator.
  ///
  /// e.g. `'String'`, `'int'`, `'bool'`, `'DateTime'`.
  final String? dartType;

  /// Optional `CHECK` constraint expression, e.g. `'age >= 0'`.
  final String? checkConstraint;

  /// Returns a copy of this definition with the given fields overridden.
  ColumnDefinition copyWith({
    String? name,
    String? sqliteType,
    bool? isPrimaryKey,
    bool? autoIncrement,
    bool? nullable,
    bool? unique,
    dynamic defaultValue,
    String? dartType,
    String? checkConstraint,
  }) =>
      ColumnDefinition(
        name: name ?? this.name,
        sqliteType: sqliteType ?? this.sqliteType,
        isPrimaryKey: isPrimaryKey ?? this.isPrimaryKey,
        autoIncrement: autoIncrement ?? this.autoIncrement,
        nullable: nullable ?? this.nullable,
        unique: unique ?? this.unique,
        defaultValue: defaultValue ?? this.defaultValue,
        dartType: dartType ?? this.dartType,
        checkConstraint: checkConstraint ?? this.checkConstraint,
      );

  @override
  String toString() => 'ColumnDefinition($name: $sqliteType'
      '${isPrimaryKey ? ' PK' : ''}'
      '${autoIncrement ? ' AI' : ''}'
      '${nullable ? '' : ' NOT NULL'}'
      '${unique ? ' UNIQUE' : ''}'
      ')';
}

// ─── Foreign key ─────────────────────────────────────────────────────────────

/// Action taken on the referencing row when the referenced row is modified.
enum ForeignKeyAction {
  /// Propagate the change to referencing rows.
  cascade('CASCADE'),

  /// Set the referencing column to `NULL`.
  setNull('SET NULL'),

  /// Prevent the change if referencing rows exist.
  restrict('RESTRICT'),

  /// Take no action (default SQLite behaviour).
  noAction('NO ACTION');

  const ForeignKeyAction(this.sqlValue);

  /// The SQL keyword sequence used in `CREATE TABLE` statements.
  final String sqlValue;
}

/// Defines a `FOREIGN KEY` constraint for a [TableDefinition].
class ForeignKeyDefinition {
  /// Creates a [ForeignKeyDefinition].
  const ForeignKeyDefinition({
    required this.column,
    required this.referencedTable,
    required this.referencedColumn,
    this.onDelete = ForeignKeyAction.cascade,
    this.onUpdate = ForeignKeyAction.noAction,
  });

  /// The local column name that holds the foreign key value.
  final String column;

  /// The name of the table being referenced.
  final String referencedTable;

  /// The column in [referencedTable] that this key points to.
  final String referencedColumn;

  /// Action when the referenced row is deleted.
  final ForeignKeyAction onDelete;

  /// Action when the referenced row is updated.
  final ForeignKeyAction onUpdate;
}

// ─── Index ────────────────────────────────────────────────────────────────────

/// Defines a database index for a [TableDefinition].
class IndexDefinition {
  /// Creates an [IndexDefinition].
  const IndexDefinition({
    required this.name,
    required this.columns,
    this.unique = false,
    this.where,
  });

  /// The index name, e.g. `'users_email_idx'`.
  final String name;

  /// Ordered list of column names included in the index.
  final List<String> columns;

  /// Whether a `UNIQUE` constraint is enforced.
  final bool unique;

  /// Optional partial-index `WHERE` expression, e.g. `'is_deleted = 0'`.
  final String? where;
}
