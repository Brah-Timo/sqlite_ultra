import 'package:sqflite/sqflite.dart';

import '../core/sqlite_ultra_logger.dart';
import '../table/column_definition.dart';
import '../table/table_definition.dart';

/// Reads the live SQLite schema and converts it to a list of [TableDefinition].
///
/// [MigrationManager] calls [inspect] before running migrations so the
/// [DiffEngine] can compare the on-disk schema with the desired schema defined
/// in code.
class SchemaInspector {
  /// Creates a [SchemaInspector].
  SchemaInspector({required SqliteUltraLogger logger}) : _logger = logger;

  final SqliteUltraLogger _logger;

  // Tables created internally by SQLite / the migration system that we do not
  // want to appear in the diff.
  static const _ignoredTables = {
    'sqlite_master',
    'sqlite_sequence',
    'sqlite_stat1',
    'sqlite_stat4',
    'android_metadata',
  };

  /// Reads the schema from [db] and returns a [TableDefinition] for each
  /// user-defined table.
  Future<List<TableDefinition>> inspect(Database db) async {
    _logger.debug('Inspecting current database schema…');

    final tableRows = await db.rawQuery(
      "SELECT name FROM sqlite_master "
      "WHERE type = 'table' AND name NOT LIKE 'sqlite_%' "
      "AND name != 'android_metadata' "
      "ORDER BY name;",
    );

    final definitions = <TableDefinition>[];

    for (final row in tableRows) {
      final tableName = row['name'] as String;
      if (_ignoredTables.contains(tableName)) continue;

      final columns = await _readColumns(db, tableName);
      final indexes = await _readIndexes(db, tableName);

      definitions.add(
        TableDefinition(
          name: tableName,
          columns: columns,
          indexes: indexes,
        ),
      );
      _logger.debug(
        'Inspected table "$tableName": '
        '${columns.length} columns, ${indexes.length} indexes',
      );
    }

    _logger.debug('Schema inspection complete: ${definitions.length} tables found.');
    return definitions;
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  Future<List<ColumnDefinition>> _readColumns(
    Database db,
    String tableName,
  ) async {
    final rows = await db.rawQuery('PRAGMA table_info("$tableName");');
    return rows.map((row) {
      final typeStr = (row['type'] as String? ?? 'TEXT').toUpperCase();
      return ColumnDefinition(
        name: row['name'] as String,
        sqliteType: typeStr,
        nullable: (row['notnull'] as int? ?? 0) == 0,
        isPrimaryKey: (row['pk'] as int? ?? 0) != 0,
        defaultValue: row['dflt_value'],
      );
    }).toList();
  }

  Future<List<IndexDefinition>> _readIndexes(
    Database db,
    String tableName,
  ) async {
    final indexRows = await db.rawQuery(
      'PRAGMA index_list("$tableName");',
    );

    final indexes = <IndexDefinition>[];
    for (final iRow in indexRows) {
      final indexName = iRow['name'] as String;
      // Skip auto-generated indexes for UNIQUE columns
      if (indexName.startsWith('sqlite_autoindex_')) continue;

      final unique = (iRow['unique'] as int? ?? 0) == 1;
      final colRows = await db.rawQuery(
        'PRAGMA index_info("$indexName");',
      );
      final columns = colRows
          .map((c) => c['name'] as String)
          .toList()
        ..sort(
          // index_info returns columns in key-order (seqno)
          (a, b) {
            final aRow = colRows.firstWhere((r) => r['name'] == a);
            final bRow = colRows.firstWhere((r) => r['name'] == b);
            return (aRow['seqno'] as int).compareTo(bRow['seqno'] as int);
          },
        );
      indexes.add(
        IndexDefinition(name: indexName, columns: columns, unique: unique),
      );
    }
    return indexes;
  }
}
