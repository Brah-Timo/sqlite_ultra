import 'package:sqlite_ultra/sqlite_ultra.dart';

part 'post.sqlite_ultra.dart';

/// A blog post owned by a [User].
@SqliteTable(withTimestamps: true)
class Post extends BaseModel {
  /// Creates a [Post].
  const Post({
    this.id,
    required this.title,
    required this.content,
    required this.userId,
    this.likesCount = 0,
    this.isPinned = false,
    this.publishedAt,
    this.createdAt,
  });

  @PrimaryKey(autoIncrement: true)
  final int? id;

  @SqliteColumn(nullable: false)
  final String title;

  @SqliteColumn(nullable: false)
  final String content;

  @SqliteColumn(name: 'user_id', nullable: false)
  @ForeignKey(referencedTable: 'users', referencedColumn: 'id')
  final int userId;

  @SqliteColumn(name: 'likes_count', defaultValue: '0')
  final int likesCount;

  @SqliteColumn(name: 'is_pinned', defaultValue: '0')
  final bool isPinned;

  @SqliteColumn(name: 'published_at')
  final DateTime? publishedAt;

  @SqliteColumn(name: 'created_at')
  final DateTime? createdAt;

  @override
  dynamic get primaryKeyValue => id;

  /// Returns a copy with the given fields overridden.
  Post copyWith({
    int? id,
    String? title,
    String? content,
    int? userId,
    int? likesCount,
    bool? isPinned,
    DateTime? publishedAt,
    DateTime? createdAt,
  }) =>
      Post(
        id: id ?? this.id,
        title: title ?? this.title,
        content: content ?? this.content,
        userId: userId ?? this.userId,
        likesCount: likesCount ?? this.likesCount,
        isPinned: isPinned ?? this.isPinned,
        publishedAt: publishedAt ?? this.publishedAt,
        createdAt: createdAt ?? this.createdAt,
      );

  @override
  String toString() => 'Post(id: $id, title: $title, userId: $userId)';
}
