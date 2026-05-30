/// Marks a field as a mapped SQLite column.
///
/// When applied to a field in a `@SqliteTable` class the code generator
/// includes the field in `CREATE TABLE`, `fromMap`, and `toMap`.
///
/// ```dart
/// @SqliteColumn()
/// final String name;
///
/// @SqliteColumn(name: 'user_age', nullable: false, unique: false)
/// final int age;
///
/// @SqliteColumn(defaultValue: "'active'")
/// final String status;
/// ```
class SqliteColumn {
  /// Creates a [SqliteColumn] annotation.
  const SqliteColumn({
    this.name,
    this.nullable = true,
    this.unique = false,
    this.defaultValue,
    this.sqliteType,
    this.checkConstraint,
    this.ignore = false,
  });

  /// Override the column name.
  ///
  /// Defaults to the Dart field name converted to `snake_case`.
  final String? name;

  /// Whether `NULL` is allowed. Adds `NOT NULL` when `false`.
  final bool nullable;

  /// Whether a `UNIQUE` constraint is added.
  final bool unique;

  /// Optional SQL `DEFAULT` value expression.
  ///
  /// String literals must include surrounding quotes, e.g. `"'pending'"`.
  final dynamic defaultValue;

  /// Override the inferred SQLite type affinity.
  ///
  /// The generator infers the type from the Dart field type:
  /// - `int` / `bool` → `INTEGER`
  /// - `double` → `REAL`
  /// - `String` → `TEXT`
  /// - `Uint8List` → `BLOB`
  ///
  /// Use this parameter only when you need a different mapping.
  final String? sqliteType;

  /// Optional `CHECK` constraint expression, e.g. `'length(email) > 5'`.
  final String? checkConstraint;

  /// When `true`, the field is excluded from the generated column list.
  ///
  /// Useful for computed / transient fields that should not be persisted.
  final bool ignore;
}
