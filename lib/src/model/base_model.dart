/// Abstract base class for all sqlite_ultra model objects.
///
/// Every class annotated with `@SqliteTable()` must extend [BaseModel].
/// The class enforces that every model can provide its primary-key value
/// (used by the reactive layer for distinct comparisons).
///
/// ```dart
/// @SqliteTable()
/// class User extends BaseModel {
///   @PrimaryKey(autoIncrement: true)
///   final int? id;
///
///   @SqliteColumn()
///   final String name;
///
///   const User({this.id, required this.name});
///
///   @override
///   dynamic get primaryKeyValue => id;
/// }
/// ```
abstract class BaseModel {
  /// Creates a [BaseModel].
  const BaseModel();

  /// The value of this model's primary key.
  ///
  /// Returns `null` for unsaved models (e.g. before the first [insert]).
  ///
  /// The reactive layer uses this to compare lists element-by-element and
  /// suppress spurious stream emissions when the data has not actually changed.
  dynamic get primaryKeyValue;
}
