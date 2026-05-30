import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite_ultra/sqlite_ultra.dart';

void main() {
  late DiffEngine engine;

  setUp(() {
    engine = DiffEngine(logger: SqliteUltraLogger(LogLevel.nothing));
  });

  group('DiffEngine — table-level changes', () {
    test('detects a new table', () {
      final scripts = engine.diff(
        oldSchema: [],
        newSchema: [
          const TableDefinition(
            name: 'users',
            columns: [
              ColumnDefinition(
                name: 'id',
                sqliteType: 'INTEGER',
                isPrimaryKey: true,
                autoIncrement: true,
              ),
            ],
          ),
        ],
      );

      expect(scripts, hasLength(1));
      expect(scripts.first.type, equals(MigrationScriptType.createTable));
      expect(scripts.first.sql, contains('CREATE TABLE IF NOT EXISTS "users"'));
    });

    test('detects a dropped table', () {
      const oldTable = TableDefinition(
        name: 'old_stuff',
        columns: [ColumnDefinition(name: 'id', sqliteType: 'INTEGER')],
      );

      final scripts = engine.diff(
        oldSchema: [oldTable],
        newSchema: [],
      );

      expect(scripts, hasLength(1));
      expect(scripts.first.type, equals(MigrationScriptType.dropTable));
      expect(scripts.first.sql, contains('DROP TABLE IF EXISTS "old_stuff"'));
      expect(scripts.first.isDestructive, isTrue);
    });

    test('returns empty list when schemas are identical', () {
      const schema = [
        TableDefinition(
          name: 'users',
          columns: [ColumnDefinition(name: 'id', sqliteType: 'INTEGER')],
        ),
      ];

      expect(
        engine.diff(oldSchema: schema, newSchema: schema),
        isEmpty,
      );
    });
  });

  group('DiffEngine — column-level changes', () {
    const baseTable = TableDefinition(
      name: 'users',
      columns: [ColumnDefinition(name: 'id', sqliteType: 'INTEGER', isPrimaryKey: true)],
    );

    test('detects a new column', () {
      const newTable = TableDefinition(
        name: 'users',
        columns: [
          ColumnDefinition(name: 'id',    sqliteType: 'INTEGER', isPrimaryKey: true),
          ColumnDefinition(name: 'email', sqliteType: 'TEXT',    nullable: false),
        ],
      );

      final scripts = engine.diff(
        oldSchema: [baseTable],
        newSchema: [newTable],
      );

      expect(
        scripts.any((s) => s.type == MigrationScriptType.addColumn),
        isTrue,
      );
      expect(
        scripts.firstWhere((s) => s.type == MigrationScriptType.addColumn).sql,
        contains('ADD COLUMN "email"'),
      );
    });

    test('detects a dropped column (4-step rebuild)', () {
      const oldTable = TableDefinition(
        name: 'users',
        columns: [
          ColumnDefinition(name: 'id',  sqliteType: 'INTEGER', isPrimaryKey: true),
          ColumnDefinition(name: 'bio', sqliteType: 'TEXT'),
        ],
      );

      const newTable = TableDefinition(
        name: 'users',
        columns: [
          ColumnDefinition(name: 'id', sqliteType: 'INTEGER', isPrimaryKey: true),
        ],
      );

      final scripts = engine.diff(
        oldSchema: [oldTable],
        newSchema: [newTable],
      );

      // Expect 4 scripts: create temp, copy, drop old, rename
      expect(scripts.length, equals(4));
      expect(
        scripts.any((s) => s.sql.contains('__temp_users')),
        isTrue,
      );
      expect(
        scripts.any((s) => s.sql.contains('RENAME TO "users"')),
        isTrue,
      );
    });
  });

  group('DiffEngine — index changes', () {
    test('detects a new index', () {
      const oldTable = TableDefinition(
        name: 'users',
        columns: [ColumnDefinition(name: 'id', sqliteType: 'INTEGER', isPrimaryKey: true)],
      );

      const newTable = TableDefinition(
        name: 'users',
        columns: [ColumnDefinition(name: 'id', sqliteType: 'INTEGER', isPrimaryKey: true)],
        indexes: [IndexDefinition(name: 'users_id_idx', columns: ['id'])],
      );

      final scripts = engine.diff(
        oldSchema: [oldTable],
        newSchema: [newTable],
      );

      expect(
        scripts.any((s) => s.type == MigrationScriptType.createIndex),
        isTrue,
      );
    });
  });

  group('DiffEngine — SQL builder', () {
    test('buildColumnSql for a PK with autoincrement', () {
      const col = ColumnDefinition(
        name: 'id',
        sqliteType: 'INTEGER',
        isPrimaryKey: true,
        autoIncrement: true,
        nullable: true,
      );
      final sql = engine.buildColumnSql(col);
      expect(sql, contains('PRIMARY KEY'));
      expect(sql, contains('AUTOINCREMENT'));
    });

    test('buildColumnSql for a NOT NULL UNIQUE column', () {
      const col = ColumnDefinition(
        name: 'email',
        sqliteType: 'TEXT',
        nullable: false,
        unique: true,
      );
      final sql = engine.buildColumnSql(col);
      expect(sql, contains('NOT NULL'));
      expect(sql, contains('UNIQUE'));
    });

    test('buildColumnSql with DEFAULT value', () {
      const col = ColumnDefinition(
        name: 'score',
        sqliteType: 'REAL',
        defaultValue: '0.0',
      );
      final sql = engine.buildColumnSql(col);
      expect(sql, contains('DEFAULT 0.0'));
    });
  });
}
