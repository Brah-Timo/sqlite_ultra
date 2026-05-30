/// Marks a field as the primary key of a `@SqliteTable` class.
///
/// Only one field per class may be annotated with `@PrimaryKey`.
///
/// ```dart
/// @PrimaryKey(autoIncrement: true)
/// final int? id;
/// ```
///
/// For composite primary keys define the columns manually in
/// [TableDefinition] — composite PKs are not yet supported by the generator.
class PrimaryKey {
  /// Creates a [PrimaryKey] annotation.
  const PrimaryKey({
    this.autoIncrement = true,
    this.name,
  });

  /// When `true` (the default) the column is `INTEGER PRIMARY KEY AUTOINCREMENT`.
  ///
  /// Set to `false` for UUID / string primary keys.
  final bool autoIncrement;

  /// Override the column name.
  ///
  /// Defaults to the Dart field name converted to `snake_case` (usually `id`).
  final String? name;
}
