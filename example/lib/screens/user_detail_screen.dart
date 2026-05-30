import 'package:flutter/material.dart';

import '../database/app_database.dart';
import '../models/post.dart';
import '../models/user.dart';

/// Displays a single user's profile and their posts.
///
/// Both the user card and the posts list are driven by reactive streams —
/// they update automatically when the underlying data changes, without any
/// manual `setState` calls.
class UserDetailScreen extends StatelessWidget {
  const UserDetailScreen({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context) {
    final db = AppDatabase.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('User Profile')),
      body: Column(
        children: [
          // ── User card — reactive ─────────────────────────────────────────
          StreamBuilder<User?>(
            stream: db.users.watchById(userId),
            builder: (ctx, snap) {
              final user = snap.data;
              if (user == null) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: LinearProgressIndicator(),
                );
              }
              return _UserCard(user: user);
            },
          ),

          // ── Post list for this user — reactive ───────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                const Text(
                  'Posts',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                // Live post count
                StreamBuilder<int>(
                  stream: db.posts.watchCount(
                    query: db.posts.whereUserId(userId).build(),
                  ),
                  builder: (ctx, snap) =>
                      Text('${snap.data ?? 0} post(s)'),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<List<Post>>(
              stream: db.posts.watchByUser(userId),
              builder: (ctx, snap) {
                final posts = snap.data ?? [];
                if (posts.isEmpty) {
                  return const Center(
                    child: Text(
                      'No posts yet.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: posts.length,
                  itemBuilder: (ctx, i) => _PostTile(
                    post: posts[i],
                    onDelete: () =>
                        db.posts.deleteById(posts[i].id!),
                    onLike: () => db.posts.update(
                      posts[i].copyWith(likesCount: posts[i].likesCount + 1),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),

      // ── Add post FAB ──────────────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPostDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('New Post'),
      ),
    );
  }

  void _showAddPostDialog(BuildContext context) {
    final db = AppDatabase.instance;
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Post'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: contentCtrl,
              decoration: const InputDecoration(labelText: 'Content'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final title = titleCtrl.text.trim();
              final content = contentCtrl.text.trim();
              if (title.isEmpty || content.isEmpty) return;

              await db.posts.insert(
                Post(
                  title: title,
                  content: content,
                  userId: userId,
                  createdAt: DateTime.now(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }
}

// ─── Widgets ──────────────────────────────────────────────────────────────────

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                user.name[0].toUpperCase(),
                style: const TextStyle(fontSize: 24, color: Colors.white),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(user.email, style: const TextStyle(color: Colors.grey)),
                  Text('Age: ${user.age}  •  Score: ${user.score.toStringAsFixed(0)}'),
                  if (user.bio != null)
                    Text(
                      user.bio!,
                      style: const TextStyle(fontStyle: FontStyle.italic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({
    required this.post,
    required this.onDelete,
    required this.onLike,
  });

  final Post post;
  final VoidCallback onDelete;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        title: Text(post.title),
        subtitle: Text(
          post.content,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Like button
            IconButton(
              icon: const Icon(Icons.thumb_up_outlined),
              onPressed: onLike,
              tooltip: '${post.likesCount} likes',
            ),
            Text('${post.likesCount}'),
            // Delete button
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
