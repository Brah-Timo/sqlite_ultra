import 'package:sqlite_ultra/sqlite_ultra.dart';

// ─── TestUser model ───────────────────────────────────────────────────────────

/// Minimal in-memory model used by unit tests.  Does NOT require a real
/// database file — the mapper functions are exercised independently.
class TestUser extends BaseModel {
  const TestUser({
    this.id,
    required this.name,
    required this.email,
    required this.age,
    this.bio,
  });

  final int? id;
  final String name;
  final String email;
  final int age;
  final String? bio;

  @override
  dynamic get primaryKeyValue => id;

  @override
  bool operator ==(Object other) =>
      other is TestUser &&
      id == other.id &&
      name == other.name &&
      email == other.email &&
      age == other.age;

  @override
  int get hashCode => Object.hash(id, name, email, age);

  @override
  String toString() => 'TestUser(id: $id, name: $name)';
}

/// Mapper for [TestUser].
class TestUserMapper implements ModelMapper<TestUser> {
  const TestUserMapper();

  @override
  TestUser fromMap(Map<String, dynamic> map) => TestUser(
        id: map['id'] as int?,
        name: map['name'] as String,
        email: map['email'] as String,
        age: map['age'] as int,
        bio: map['bio'] as String?,
      );

  @override
  Map<String, dynamic> toMap(TestUser model) => {
        if (model.id != null) 'id': model.id,
        'name': model.name,
        'email': model.email,
        'age': model.age,
        'bio': model.bio,
      };
}

/// Sample [TableDefinition] for the `test_users` table.
const testUsersDefinition = TableDefinition(
  name: 'test_users',
  columns: [
    ColumnDefinition(
      name: 'id',
      sqliteType: 'INTEGER',
      isPrimaryKey: true,
      autoIncrement: true,
      nullable: true,
    ),
    ColumnDefinition(name: 'name',  sqliteType: 'TEXT',    nullable: false),
    ColumnDefinition(name: 'email', sqliteType: 'TEXT',    nullable: false, unique: true),
    ColumnDefinition(name: 'age',   sqliteType: 'INTEGER', nullable: false),
    ColumnDefinition(name: 'bio',   sqliteType: 'TEXT'),
  ],
  indexes: [
    IndexDefinition(
      name: 'test_users_email_idx',
      columns: ['email'],
      unique: true,
    ),
  ],
);

/// Factory helper — creates test users with predictable data.
List<TestUser> sampleUsers() => const [
      TestUser(id: 1, name: 'Alice',   email: 'alice@test.com',   age: 28),
      TestUser(id: 2, name: 'Bob',     email: 'bob@test.com',     age: 17),
      TestUser(id: 3, name: 'Charlie', email: 'charlie@test.com', age: 35),
      TestUser(id: 4, name: 'Diana',   email: 'diana@test.com',   age: 22),
      TestUser(id: 5, name: 'Eve',     email: 'eve@test.com',     age: 19),
    ];
