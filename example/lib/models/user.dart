import 'package:sqlite_ultra/sqlite_ultra.dart';

part 'user.sqlite_ultra.dart';

/// A user model — demonstrates all supported column types and annotations.
@SqliteTable(withTimestamps: true)
class User extends BaseModel {
  /// Creates a [User].
  const User({
    this.id,
    required this.name,
    required this.email,
    required this.age,
    this.bio,
    this.avatarUrl,
    this.isActive = true,
    this.score = 0.0,
    this.createdAt,
  });

  /// Auto-increment integer primary key.
  @PrimaryKey(autoIncrement: true)
  final int? id;

  /// Full display name.
  @SqliteColumn(nullable: false)
  final String name;

  /// Email address — must be unique across all users.
  @SqliteColumn(nullable: false, unique: true)
  final String email;

  /// User age in years.
  @SqliteColumn(nullable: false)
  final int age;

  /// Optional short biography.
  @SqliteColumn()
  final String? bio;

  /// Optional URL to the avatar image.
  @SqliteColumn(name: 'avatar_url')
  final String? avatarUrl;

  /// Whether the account is active.
  @SqliteColumn(defaultValue: '1')
  final bool isActive;

  /// Gamification score.
  @SqliteColumn(defaultValue: '0.0')
  final double score;

  /// Timestamp of record creation (managed by withTimestamps).
  @SqliteColumn(name: 'created_at')
  final DateTime? createdAt;

  @override
  dynamic get primaryKeyValue => id;

  /// Returns a copy of this user with the given fields overridden.
  User copyWith({
    int? id,
    String? name,
    String? email,
    int? age,
    String? bio,
    String? avatarUrl,
    bool? isActive,
    double? score,
    DateTime? createdAt,
  }) =>
      User(
        id: id ?? this.id,
        name: name ?? this.name,
        email: email ?? this.email,
        age: age ?? this.age,
        bio: bio ?? this.bio,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        isActive: isActive ?? this.isActive,
        score: score ?? this.score,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  String toString() => 'User(id: $id, name: $name, email: $email, age: $age)';
}
