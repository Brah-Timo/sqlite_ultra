/// Declares a database index on one or more columns of a `@SqliteTable` class.
///
/// Can be applied to a `static const` field (the field value is ignored;
/// only the annotation metadata is used by the generator).
///
/// ```dart
/// @SqliteTable()
/// class User extends BaseModel {
///   // ...
///
///   @SqliteIndex(['email'], unique: true)
///   static const String emailIndex = 'users_email_idx';
///
///   @SqliteIndex(['last_name', 'first_name'])
///   static const String nameIndex = 'users_name_idx';
/// }
/// ```
class SqliteIndex {
  /// Creates a [SqliteIndex] annotation.
  const SqliteIndex(
    this.columns, {
    this.unique = false,
    this.name,
    this.where,
  });

  /// Ordered list of column names to include in the index.
  final List<String> columns;

  /// Whether the index enforces uniqueness.
  final bool unique;

  /// Override the generated index name.
  ///
  /// When `null` the name is `'<table>_<col1>_<col2>_idx'`.
  final String? name;

  /// Optional partial-index `WHERE` expression.
  ///
  /// Example: `'is_deleted = 0'` — only active rows are indexed.
  final String? where;
}
