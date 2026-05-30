import '../core/sqlite_ultra_logger.dart';
import '../table/column_definition.dart';
import '../table/table_definition.dart';
import 'migration_script.dart';

/// Computes the set of [MigrationScript]s needed to evolve an [oldSchema] into
/// a [newSchema].
///
/// Handles:
/// - New tables → `CREATE TABLE`
/// - Dropped tables → `DROP TABLE`
/// - New columns → `ALTER TABLE … ADD COLUMN`
/// - Dropped columns → 4-step SQLite rebuild strategy
/// - New indexes → `CREATE [UNIQUE] INDEX`
/// - Dropped indexes → `DROP INDEX`
///
/// **SQLite limitations handled transparently:**
/// - SQLite does not support `DROP COLUMN` directly (pre-3.35).
///   sqlite_ultra uses the 4-step rename strategy for maximum compatibility.
/// - Column type changes and renames are not currently detected (they appear
///   as a drop + add).
class DiffEngine {
  /// Creates a [DiffEngine].
  DiffEngine({required SqliteUltraLogger logger}) : _logger = logger;

  final SqliteUltraLogger _logger;

  // ─── Public API ────────────────────────────────────────────────────────────

  /// Computes and returns the ordered list of [MigrationScript]s that
  /// transforms [oldSchema] into [newSchema].
  ///
  /// Returns an empty list when the two schemas are identical.
  List<MigrationScript> diff({
    required List<TableDefinition> oldSchema,
    required List<TableDefinition> newSchema,
  }) {
    final scripts = <MigrationScript>[];

    final oldMap = {for (final t in oldSchema) t.name: t};
    final newMap = {for (final t in newSchema) t.name: t};

    // ── 1. New tables ────────────────────────────────────────────────────────
    for (final name in newMap.keys) {
      if (!oldMap.containsKey(name)) {
        _logger.debug('DiffEngine: new table detected → $name');
        final table = newMap[name]!;
        scripts.add(
          MigrationScript(
            type: MigrationScriptType.createTable,
            sql: buildCreateTableSql(table),
            description: 'Create table $name',
          ),
        );
        for (final idx in table.indexes) {
          scripts.add(_buildCreateIndexScript(name, idx));
        }
      }
    }

    // ── 2. Dropped tables ────────────────────────────────────────────────────
    for (final name in oldMap.keys) {
      if (!newMap.containsKey(name)) {
        _logger.debug('DiffEngine: dropped table detected → $name');
        scripts.add(
          MigrationScript(
            type: MigrationScriptType.dropTable,
            sql: 'DROP TABLE IF EXISTS "$name";',
            description: 'Drop table $name',
            isDestructive: true,
          ),
        );
      }
    }

    // ── 3. Column changes in existing tables ─────────────────────────────────
    for (final name in newMap.keys) {
      if (!oldMap.containsKey(name)) continue; // already handled above

      final oldTable = oldMap[name]!;
      final newTable = newMap[name]!;

      final oldCols = {for (final c in oldTable.columns) c.name: c};
      final newCols = {for (final c in newTable.columns) c.name: c};

      // 3a. Added columns
      for (final colName in newCols.keys) {
        if (!oldCols.containsKey(colName)) {
          final col = newCols[colName]!;
          _logger.debug('DiffEngine: new column → $name.$colName');
          scripts.add(
            MigrationScript(
              type: MigrationScriptType.addColumn,
              sql: 'ALTER TABLE "$name" ADD COLUMN ${buildColumnSql(col)};',
              description: 'Add column $colName to $name',
            ),
          );
        }
      }

      // 3b. Dropped columns — SQLite 4-step rebuild
      final droppedCols = oldCols.keys
          .where((c) => !newCols.containsKey(c))
          .toList();
      if (droppedCols.isNotEmpty) {
        _logger.debug(
          'DiffEngine: dropped columns in $name → ${droppedCols.join(', ')}',
        );
        scripts.addAll(
          _buildDropColumnScripts(oldTable, newTable, droppedCols),
        );
      }

      // ── 4. Index changes ──────────────────────────────────────────────────
      final oldIdxMap = {for (final i in oldTable.indexes) i.name: i};
      final newIdxMap = {for (final i in newTable.indexes) i.name: i};

      for (final idxName in newIdxMap.keys) {
        if (!oldIdxMap.containsKey(idxName)) {
          scripts.add(_buildCreateIndexScript(name, newIdxMap[idxName]!));
        }
      }
      for (final idxName in oldIdxMap.keys) {
        if (!newIdxMap.containsKey(idxName)) {
          scripts.add(
            MigrationScript(
              type: MigrationScriptType.dropIndex,
              sql: 'DROP INDEX IF EXISTS "$idxName";',
              description: 'Drop index $idxName',
            ),
          );
        }
      }
    }

    return scripts;
  }

  // ─── SQL builders (package-private) ───────────────────────────────────────

  /// Generates a complete `CREATE TABLE` statement for [table].
  String buildCreateTableSql(TableDefinition table, {String? overrideName}) {
    final name = overrideName ?? table.name;
    final colDefs = table.columns.map(buildColumnSql).join(',\n  ');

    final fkDefs = table.foreignKeys.map((fk) {
      return 'FOREIGN KEY ("${fk.column}") '
          'REFERENCES "${fk.referencedTable}"("${fk.referencedColumn}") '
          'ON DELETE ${fk.onDelete.sqlValue} '
          'ON UPDATE ${fk.onUpdate.sqlValue}';
    }).join(',\n  ');

    final allDefs = [
      colDefs,
      if (fkDefs.isNotEmpty) fkDefs,
    ].join(',\n  ');

    final suffix = [
      if (table.withoutRowId) 'WITHOUT ROWID',
      if (table.strict) 'STRICT',
    ].join(', ');

    return 'CREATE TABLE IF NOT EXISTS "$name" (\n  $allDefs\n)'
        '${suffix.isNotEmpty ? " $suffix" : ""};';
  }

  /// Generates the SQL fragment for a single [ColumnDefinition].
  String buildColumnSql(ColumnDefinition col) {
    final parts = <String>['"${col.name}"', col.sqliteType];
    if (col.isPrimaryKey) parts.add('PRIMARY KEY');
    if (col.autoIncrement) parts.add('AUTOINCREMENT');
    if (!col.nullable && !col.isPrimaryKey) parts.add('NOT NULL');
    if (col.unique && !col.isPrimaryKey) parts.add('UNIQUE');
    if (col.defaultValue != null) parts.add('DEFAULT ${col.defaultValue}');
    if (col.checkConstraint != null) {
      parts.add('CHECK (${col.checkConstraint})');
    }
    return parts.join(' ');
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  List<MigrationScript> _buildDropColumnScripts(
    TableDefinition oldTable,
    TableDefinition newTable,
    List<String> droppedCols,
  ) {
    final tempName = '__temp_${newTable.name}';
    final keepCols = newTable.columns.map((c) => '"${c.name}"').join(', ');

    return [
      MigrationScript(
        type: MigrationScriptType.custom,
        sql: buildCreateTableSql(newTable, overrideName: tempName),
        description: 'Create temp table for column drop in ${newTable.name}',
      ),
      MigrationScript(
        type: MigrationScriptType.custom,
        sql: 'INSERT INTO "$tempName" ($keepCols) '
            'SELECT $keepCols FROM "${oldTable.name}";',
        description: 'Copy data to temp table',
      ),
      MigrationScript(
        type: MigrationScriptType.dropTable,
        sql: 'DROP TABLE "${oldTable.name}";',
        description: 'Drop old table ${oldTable.name}',
        isDestructive: true,
      ),
      MigrationScript(
        type: MigrationScriptType.custom,
        sql: 'ALTER TABLE "$tempName" RENAME TO "${newTable.name}";',
        description: 'Rename temp table to ${newTable.name}',
      ),
    ];
  }

  MigrationScript _buildCreateIndexScript(
    String tableName,
    IndexDefinition idx,
  ) {
    final unique = idx.unique ? 'UNIQUE ' : '';
    final cols = idx.columns.map((c) => '"$c"').join(', ');
    final where = idx.where != null ? ' WHERE ${idx.where}' : '';
    return MigrationScript(
      type: MigrationScriptType.createIndex,
      sql: 'CREATE ${unique}INDEX IF NOT EXISTS '
          '"${idx.name}" ON "$tableName" ($cols)$where;',
      description: 'Create index ${idx.name} on $tableName',
    );
  }
}
