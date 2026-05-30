import 'package:flutter_test/flutter_test.dart';

import '../fixtures/test_models.dart';

void main() {
  const mapper = TestUserMapper();

  group('TestUserMapper — fromMap', () {
    test('deserialises a full row', () {
      final user = mapper.fromMap({
        'id': 42,
        'name': 'Alice',
        'email': 'alice@example.com',
        'age': 28,
        'bio': 'A developer.',
      });

      expect(user.id, equals(42));
      expect(user.name, equals('Alice'));
      expect(user.email, equals('alice@example.com'));
      expect(user.age, equals(28));
      expect(user.bio, equals('A developer.'));
    });

    test('deserialises a row with null bio', () {
      final user = mapper.fromMap({
        'id': 1,
        'name': 'Bob',
        'email': 'bob@example.com',
        'age': 25,
        'bio': null,
      });

      expect(user.bio, isNull);
    });

    test('deserialises a row without id (new record)', () {
      final user = mapper.fromMap({
        'name': 'Charlie',
        'email': 'charlie@example.com',
        'age': 30,
      });

      expect(user.id, isNull);
    });
  });

  group('TestUserMapper — toMap', () {
    test('serialises a user with id', () {
      const user = TestUser(
        id: 10,
        name: 'Diana',
        email: 'diana@example.com',
        age: 22,
      );
      final map = mapper.toMap(user);

      expect(map['id'], equals(10));
      expect(map['name'], equals('Diana'));
      expect(map['email'], equals('diana@example.com'));
      expect(map['age'], equals(22));
    });

    test('omits id key when id is null', () {
      const user = TestUser(
        name: 'Eve',
        email: 'eve@example.com',
        age: 18,
      );
      final map = mapper.toMap(user);
      expect(map.containsKey('id'), isFalse);
    });

    test('round-trips through fromMap → toMap', () {
      const original = TestUser(
        id: 99,
        name: 'Frank',
        email: 'frank@example.com',
        age: 40,
        bio: 'Engineer',
      );
      final map = mapper.toMap(original);
      final restored = mapper.fromMap(map);
      expect(restored, equals(original));
    });
  });
}
