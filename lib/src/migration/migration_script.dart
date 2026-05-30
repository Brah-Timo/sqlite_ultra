/// The category of change that a [MigrationScript] represents.
enum MigrationScriptType {
  /// `CREATE TABLE …` statement.
  createTable,

  /// `DROP TABLE …` statement.
  dropTable,

  /// `ALTER TABLE … ADD COLUMN …` statement.
  addColumn,

  /// Column removal (implemented as a multi-step table-rebuild).
  dropColumn,

  /// `CREATE [UNIQUE] INDEX …` statement.
  createIndex,

  /// `DROP INDEX …` statement.
  dropIndex,

  /// Arbitrary SQL that does not fit the other categories.
  custom,
}

/// A single migration step: one SQL statement plus metadata.
///
/// [MigrationScript] objects are produced by [DiffEngine.diff] and executed
/// in order by [MigrationRunner].
class MigrationScript {
  /// Creates a [MigrationScript].
  const MigrationScript({
    required this.type,
    required this.sql,
    required this.description,
    this.isDestructive = false,
  });

  /// The semantic category of this migration.
  final MigrationScriptType type;

  /// The SQL statement to execute.
  final String sql;

  /// Human-readable description logged during migration.
  final String description;

  /// Whether executing this script can cause data loss.
  ///
  /// The migration runner will emit a warning for destructive scripts.
  final bool isDestructive;

  @override
  String toString() =>
      'MigrationScript(${type.name}: $description)';
}
