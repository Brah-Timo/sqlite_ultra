// Integration tests require a real sqflite environment.
// Run these on a device/emulator or with sqflite_ffi in a desktop environment.
//
// Usage:
//   flutter test test/integration/crud_test.dart
//   (or on desktop: dart test test/integration/crud_test.dart --platform vm)

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqlite_ultra/sqlite_ultra.dart';

import '../fixtures/test_models.dart';

// Minimal table class for integration tests — no code generation needed.
class TestUsersTable extends BaseTable<TestUser> with ReactiveTableMixin<TestUser> {
  TestUsersTable();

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

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Use sqflite_ffi for desktop/CI environments (no Android/iOS needed).
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late SqliteUltraDatabase db;

  setUp(() async {
    db = SqliteUltraDatabase();
    // Re-initialise for each test with an in-memory database.
    // ignore: invalid_use_of_visible_for_testing_member
    await db.initialize(
      config: const SqliteUltraConfig(
        databaseName: ':memory:',
        version: 1,
        cachePolicy: CachePolicy.none, // disable cache for deterministic tests
        logLevel: LogLevel.nothing,
      ),
      tables: [testUsersDefinition],
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('CRUD — insert & findAll', () {
    test('insert returns a positive row id', () async {
      final table = _users(db);
      final id = await table.insert(
        const TestUser(name: 'Alice', email: 'alice@test.com', age: 28),
      );
      expect(id, greaterThan(0));
    });

    test('findAll returns all inserted rows', () async {
      final table = _users(db);
      await table.insertAll(sampleUsers()
          .map((u) => TestUser(
                name: u.name,
                email: u.email,
                age: u.age,
              ))
          .toList());

      final all = await table.findAll();
      expect(all.length, equals(sampleUsers().length));
    });
  });

  group('CRUD — findById', () {
    test('returns the correct user', () async {
      final table = _users(db);
      final id = await table.insert(
        const TestUser(name: 'Bob', email: 'bob@test.com', age: 17),
      );
      final found = await table.findById(id);
      expect(found, isNotNull);
      expect(found!.name, equals('Bob'));
    });

    test('returns null for non-existent id', () async {
      final table = _users(db);
      final found = await table.findById(9999);
      expect(found, isNull);
    });
  });

  group('CRUD — update', () {
    test('updates a field correctly', () async {
      final table = _users(db);
      final id = await table.insert(
        const TestUser(name: 'Charlie', email: 'charlie@test.com', age: 30),
      );
      final original = (await table.findById(id))!;
      final updated =
          TestUser(id: original.id, name: 'Charles', email: original.email, age: original.age);
      await table.update(updated);

      final reloaded = await table.findById(id);
      expect(reloaded!.name, equals('Charles'));
    });
  });

  group('CRUD — deleteById', () {
    test('removes the row', () async {
      final table = _users(db);
      final id = await table.insert(
        const TestUser(name: 'Diana', email: 'diana@test.com', age: 22),
      );
      await table.deleteById(id);
      final found = await table.findById(id);
      expect(found, isNull);
    });

    test('returns 1 for a successful delete', () async {
      final table = _users(db);
      final id = await table.insert(
        const TestUser(name: 'Eve', email: 'eve@test.com', age: 19),
      );
      final count = await table.deleteById(id);
      expect(count, equals(1));
    });
  });

  group('CRUD — upsert', () {
    test('inserts when row does not exist', () async {
      final table = _users(db);
      final id = await table.upsert(
        const TestUser(name: 'Frank', email: 'frank@test.com', age: 44),
      );
      expect(id, greaterThan(0));
    });
  });

  group('CRUD — count', () {
    test('returns correct row count', () async {
      final table = _users(db);
      await table.insertAll([
        const TestUser(name: 'G', email: 'g@t.com', age: 25),
        const TestUser(name: 'H', email: 'h@t.com', age: 30),
      ]);
      expect(await table.count(), equals(2));
    });

    test('returns 0 for an empty table', () async {
      final table = _users(db);
      expect(await table.count(), equals(0));
    });
  });

  group('CRUD — query builder', () {
    test('where age >= 18 returns only adults', () async {
      final table = _users(db);
      await table.insertAll([
        const TestUser(name: 'Adult1', email: 'a1@t.com', age: 20),
        const TestUser(name: 'Adult2', email: 'a2@t.com', age: 30),
        const TestUser(name: 'Minor',  email: 'm@t.com',  age: 16),
      ]);

      final adults = await table.executeQuery(
        table.query()
            .where('age', 18, op: WhereOperator.greaterOrEq)
            .build(),
      );

      expect(adults.length, equals(2));
      expect(adults.every((u) => u.age >= 18), isTrue);
    });
  });
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

TestUsersTable _users(SqliteUltraDatabase db) {
  final t = TestUsersTable();
  t.inject(
    db: db.rawDatabase,
    cache: db.cache,
    watcher: db.watcher,
    executor: db.executor,
    logger: db.logger,
  );
  return t;
}
