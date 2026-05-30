/// Marks a Dart class as a SQLite table.
///
/// The sqlite_ultra code generator will produce a `<ClassName>Table` class
/// alongside a `<ClassName>.sqlite_ultra.dart` part file.
///
/// ```dart
/// @SqliteTable()
/// class User extends BaseModel { ... }
///
/// // Custom table name:
/// @SqliteTable(name: 'app_users')
/// class User extends BaseModel { ... }
/// ```
class SqliteTable {
  /// Creates a [SqliteTable] annotation.
  const SqliteTable({
    this.name,
    this.withTimestamps = false,
    this.softDelete = false,
  });

  /// Override the generated table name.
  ///
  /// When `null` the table name is derived by converting the class name to
  /// snake_case and appending an `s` (e.g. `User` → `users`).
  final String? name;

  /// When `true`, the generator adds `created_at` and `updated_at` columns
  /// and automatically fills them on insert / update.
  final bool withTimestamps;

  /// When `true`, the generator adds a `deleted_at DATETIME` column and
  /// changes `deleteById` to set `deleted_at` instead of removing the row.
  final bool softDelete;
}
