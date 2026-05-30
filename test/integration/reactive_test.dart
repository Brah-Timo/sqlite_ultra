// Integration test for reactive (Stream) behaviour.
// Requires sqflite_ffi (desktop/CI) or a real device.

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqlite_ultra/sqlite_ultra.dart';

import '../fixtures/test_models.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late SqliteUltraDatabase db;

  setUp(() async {
    db = SqliteUltraDatabase();
    await db.initialize(
      config: const SqliteUltraConfig(
        databaseName: ':memory:',
        version: 1,
        cachePolicy: CachePolicy.none,
        logLevel: LogLevel.nothing,
      ),
      tables: [testUsersDefinition],
    );
  });

  tearDown(() => db.close());

  group('ReactiveTableMixin — watchAll', () {
    test('emits initial empty list immediately on subscription', () async {
      final table = _users(db);
      final first = await table.watchAll().first;
      expect(first, isEmpty);
    });

    test('emits updated list after insert', () async {
      final table = _users(db);
      final emitted = <List<TestUser>>[];
      final sub = table.watchAll().listen(emitted.add);

      // Wait for the initial emission before inserting.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await table.insert(
        const TestUser(name: 'Alice', email: 'a@t.com', age: 28),
      );

      // Allow the stream to deliver the post-insert event.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await sub.cancel();

      expect(emitted.length, greaterThan(1));
      expect(emitted.last.length, equals(1));
    });

    test('emits updated list after delete', () async {
      final table = _users(db);
      final id = await table.insert(
        const TestUser(name: 'Bob', email: 'b@t.com', age: 25),
      );

      final emitted = <List<TestUser>>[];
      final sub = table.watchAll().listen(emitted.add);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await table.deleteById(id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(emitted.last, isEmpty);
    });
  });

  group('ReactiveTableMixin — watchCount', () {
    test('emits correct count after insertAll', () async {
      final table = _users(db);
      final counts = <int>[];
      final sub = table.watchCount().listen(counts.add);

      // Wait for initial emission before mutating.
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await table.insertAll([
        const TestUser(name: 'C', email: 'c@t.com', age: 20),
        const TestUser(name: 'D', email: 'd@t.com', age: 21),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await sub.cancel();

      expect(counts.last, equals(2));
    });
  });

  group('ReactiveTableMixin — watchById', () {
    test('emits null when the row is deleted', () async {
      final table = _users(db);
      final id = await table.insert(
        const TestUser(name: 'Eve', email: 'e@t.com', age: 22),
      );

      final items = <TestUser?>[];
      final sub = table.watchById(id).listen(items.add);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await table.deleteById(id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(items.last, isNull);
    });
  });
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

/// Minimal table class for reactive integration tests.
class _TestUsersTable extends BaseTable<TestUser>
    with ReactiveTableMixin<TestUser> {
  _TestUsersTable();

  @override
  String get tableName => 'test_users';

  @override
  TableDefinition get definition => testUsersDefinition;

  @override
  TestUser fromMap(Map<String, dynamic> map) =>
      const TestUserMapper().fromMap(map);

  @override
  Map<String, dynamic> toMap(TestUser model) =>
      const TestUserMapper().toMap(model);
}

_TestUsersTable _users(SqliteUltraDatabase db) {
  final t = _TestUsersTable();
  t.inject(
    db: db.rawDatabase,
    cache: db.cache,
    watcher: db.watcher,
    executor: db.executor,
    logger: db.logger,
  );
  return t;
}
