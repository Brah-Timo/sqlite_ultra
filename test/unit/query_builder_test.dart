import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite_ultra/sqlite_ultra.dart';

import '../fixtures/test_models.dart';

void main() {
  group('QueryBuilder — SQL generation', () {
    late QueryBuilder<TestUser> builder;

    setUp(() {
      builder = QueryBuilder<TestUser>(
        tableName: 'test_users',
        mapper: const TestUserMapper(),
      );
    });

    // ── SELECT ───────────────────────────────────────────────────────────────

    test('generates basic SELECT *', () {
      final sql = builder.build().toSqlString();
      expect(sql, equals('SELECT * FROM "test_users"'));
    });

    test('generates SELECT DISTINCT', () {
      final sql = builder.distinct().build().toSqlString();
      expect(sql, contains('SELECT DISTINCT'));
    });

    test('generates SELECT with explicit columns', () {
      final sql =
          builder.select(['name', 'email']).build().toSqlString();
      expect(sql, contains('"name"'));
      expect(sql, contains('"email"'));
      expect(sql, isNot(contains('*')));
    });

    // ── WHERE ────────────────────────────────────────────────────────────────

    test('builds simple WHERE equals', () {
      final q = builder.where('age', 18).build();
      expect(q.toSqlString(), contains('"age" = ?'));
      expect(q.bindingArgs, equals([18]));
    });

    test('builds WHERE >= (greaterOrEq)', () {
      final q = builder
          .where('age', 18, op: WhereOperator.greaterOrEq)
          .build();
      expect(q.toSqlString(), contains('"age" >= ?'));
      expect(q.bindingArgs, equals([18]));
    });

    test('builds WHERE < (lessThan)', () {
      final q = builder.where('age', 65, op: WhereOperator.lessThan).build();
      expect(q.toSqlString(), contains('"age" < ?'));
    });

    test('builds WHERE != (notEquals)', () {
      final q = builder.where('age', 0, op: WhereOperator.notEquals).build();
      expect(q.toSqlString(), contains('"age" != ?'));
    });

    test('builds AND condition', () {
      final q = builder
          .where('age', 18, op: WhereOperator.greaterOrEq)
          .and('is_active', 1)
          .build();
      expect(q.toSqlString(), contains('"age" >= ?'));
      expect(q.toSqlString(), contains('AND "is_active" = ?'));
      expect(q.bindingArgs, equals([18, 1]));
    });

    test('builds OR condition', () {
      final q = builder
          .where('name', 'Alice')
          .or('name', 'Bob')
          .build();
      expect(q.toSqlString(), contains('OR "name" = ?'));
    });

    test('builds WHERE LIKE', () {
      final q = builder.whereLike('name', 'ali').build();
      expect(q.toSqlString(), contains('"name" LIKE ?'));
      expect(q.bindingArgs.first, equals('%ali%'));
    });

    test('builds WHERE IN', () {
      final q = builder.whereIn('id', [1, 2, 3]).build();
      expect(q.toSqlString(), contains('"id" IN (?, ?, ?)'));
      expect(q.bindingArgs, equals([1, 2, 3]));
    });

    test('builds WHERE NOT IN', () {
      final q = builder.whereNotIn('id', [4, 5]).build();
      expect(q.toSqlString(), contains('"id" NOT IN (?, ?)'));
    });

    test('builds WHERE BETWEEN', () {
      final q = builder.whereBetween('age', 18, 65).build();
      expect(q.toSqlString(), contains('"age" BETWEEN ? AND ?'));
      expect(q.bindingArgs, equals([18, 65]));
    });

    test('builds WHERE IS NULL', () {
      final q = builder.whereNull('bio').build();
      expect(q.toSqlString(), contains('"bio" IS NULL'));
      expect(q.bindingArgs, isEmpty);
    });

    test('builds WHERE IS NOT NULL', () {
      final q = builder.whereNotNull('bio').build();
      expect(q.toSqlString(), contains('"bio" IS NOT NULL'));
    });

    // ── ORDER BY ─────────────────────────────────────────────────────────────

    test('builds ORDER BY ASC', () {
      final q = builder.orderBy('name').build();
      expect(q.toSqlString(), contains('ORDER BY "name" ASC'));
    });

    test('builds ORDER BY DESC', () {
      final q = builder.orderByDesc('age').build();
      expect(q.toSqlString(), contains('ORDER BY "age" DESC'));
    });

    test('builds multiple ORDER BY terms', () {
      final q = builder
          .orderBy('name')
          .orderByDesc('age')
          .build();
      expect(
        q.toSqlString(),
        contains('ORDER BY "name" ASC, "age" DESC'),
      );
    });

    // ── LIMIT / OFFSET ───────────────────────────────────────────────────────

    test('applies LIMIT', () {
      final q = builder.limit(10).build();
      expect(q.toSqlString(), contains('LIMIT 10'));
    });

    test('applies OFFSET', () {
      final q = builder.limit(10).offset(20).build();
      expect(q.toSqlString(), contains('OFFSET 20'));
    });

    test('paginate helper sets correct LIMIT and OFFSET', () {
      final q = builder.paginate(page: 2, pageSize: 25).build();
      expect(q.toSqlString(), contains('LIMIT 25'));
      expect(q.toSqlString(), contains('OFFSET 50'));
    });

    // ── GROUP BY / HAVING ────────────────────────────────────────────────────

    test('builds GROUP BY', () {
      final q = builder
          .select(['age'])
          .groupBy(['age'])
          .build();
      expect(q.toSqlString(), contains('GROUP BY "age"'));
    });

    test('builds HAVING', () {
      final q = builder
          .groupBy(['age'])
          .having('COUNT(*) > 1')
          .build();
      expect(q.toSqlString(), contains('HAVING COUNT(*) > 1'));
    });

    // ── JOIN ─────────────────────────────────────────────────────────────────

    test('builds INNER JOIN', () {
      final q = builder
          .innerJoin(
            'posts',
            '"test_users"."id"',
            '"posts"."user_id"',
          )
          .build();
      expect(q.toSqlString(), contains('INNER JOIN "posts"'));
      expect(q.toSqlString(), contains('ON "test_users"."id" = "posts"."user_id"'));
    });

    test('builds LEFT JOIN', () {
      final q = builder
          .leftJoin('posts', '"test_users"."id"', '"posts"."user_id"')
          .build();
      expect(q.toSqlString(), contains('LEFT JOIN'));
    });
  });
}
