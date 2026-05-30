import 'package:sqflite/sqflite.dart';

import '../core/sqlite_ultra_logger.dart';
import '../table/column_definition.dart';
import '../table/table_definition.dart';
import 'diff_engine.dart';
import 'migration_runner.dart';
import 'migration_script.dart';
import 'schema_inspector.dart';

/// Orchestrates the full migration lifecycle.
///
/// [createSchema] is called by sqflite's `onCreate` callback when the database
/// file is first created.
///
/// [runMigrations] is called by sqflite's `onUpgrade` callback. It reads the
/// live schema, diffs it against the desired schema, and runs the resulting
/// scripts via [MigrationRunner].
///
/// [runDowngrade] is called only when
/// [SqliteUltraConfig.allowDowngrade] is `true`.
class MigrationManager {
  /// Creates a [MigrationManager].
  MigrationManager({
    required List<TableDefinition> tables,
    required SqliteUltraLogger logger,
  })  : _tables = List.unmodifiable(tables),
        _logger = logger,
        _diffEngine = DiffEngine(logger: logger),
        _runner = MigrationRunner(logger: logger),
        _inspector = SchemaInspector(logger: logger);

  final List<TableDefinition> _tables;
  final SqliteUltraLogger _logger;
  final DiffEngine _diffEngine;
  final MigrationRunner _runner;
  final SchemaInspector _inspector;

  // ─── onCreate ──────────────────────────────────────────────────────────────

  /// Creates all tables and indexes from scratch.
  ///
  /// Called when the database file does not yet exist.
  Future<void> createSchema(Database db) async {
    _logger.info(
      'MigrationManager: creating initial schema (${_tables.length} tables)…',
    );

    final scripts = <MigrationScript>[];
    for (final table in _tables) {
      scripts.add(
        MigrationScript(
          type: MigrationScriptType.createTable,
          sql: _diffEngine.buildCreateTableSql(table),
          description: 'Create table ${table.name}',
        ),
      );
      for (final idx in table.indexes) {
        scripts.add(
          MigrationScript(
            type: MigrationScriptType.createIndex,
            sql: _buildIndexSql(table.name, idx),
            description: 'Create index ${idx.name} on ${table.name}',
          ),
        );
      }
    }

    await _runner.run(db, scripts);
    _logger.info('MigrationManager: initial schema created ✅');
  }

  // ─── onUpgrade ─────────────────────────────────────────────────────────────

  /// Automatically migrates from [fromVersion] to [toVersion].
  ///
  /// Reads the live schema, computes a diff, and executes the required SQL.
  Future<void> runMigrations(
    Database db,
    int fromVersion,
    int toVersion,
  ) async {
    _logger.info(
      'MigrationManager: upgrading v$fromVersion → v$toVersion',
    );

    final currentSchema = await _inspector.inspect(db);
    final scripts = _diffEngine.diff(
      oldSchema: currentSchema,
      newSchema: _tables,
    );

    if (scripts.isEmpty) {
      _logger.info(
        'MigrationManager: schema is already up-to-date, no migration needed.',
      );
      return;
    }

    _logger.info(
      'MigrationManager: ${scripts.length} migration script(s) to execute…',
    );

    await _runner.run(db, scripts);
    _logger.info('MigrationManager: upgrade complete ✅');
  }

  // ─── onDowngrade ───────────────────────────────────────────────────────────

  /// Attempts a schema downgrade.
  ///
  /// The current implementation drops all tables and recreates them from the
  /// desired [_tables] list — this is intentionally destructive and is only
  /// permitted when [SqliteUltraConfig.allowDowngrade] is `true`.
  Future<void> runDowngrade(
    Database db,
    int fromVersion,
    int toVersion,
  ) async {
    _logger.warn(
      'MigrationManager: ⚠️  DOWNGRADE from v$fromVersion → v$toVersion. '
      'All data will be dropped and the schema recreated.',
    );

    final currentSchema = await _inspector.inspect(db);

    // Drop all existing tables in reverse order to respect FK constraints.
    final dropScripts = currentSchema.reversed
        .map(
          (t) => MigrationScript(
            type: MigrationScriptType.dropTable,
            sql: 'DROP TABLE IF EXISTS "${t.name}";',
            description: 'Drop table ${t.name} (downgrade)',
            isDestructive: true,
          ),
        )
        .toList();

    await _runner.run(db, dropScripts);
    await createSchema(db);
    _logger.info('MigrationManager: downgrade complete.');
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  String _buildIndexSql(String tableName, IndexDefinition idx) {
    final unique = idx.unique ? 'UNIQUE ' : '';
    final cols = idx.columns.map((c) => '"$c"').join(', ');
    final where = idx.where != null ? ' WHERE ${idx.where}' : '';
    return 'CREATE ${unique}INDEX IF NOT EXISTS '
        '"${idx.name}" ON "$tableName" ($cols)$where;';
  }
}
