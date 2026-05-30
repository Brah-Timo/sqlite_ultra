import 'package:flutter/material.dart';
import 'package:sqlite_ultra/sqlite_ultra.dart';

import '../database/app_database.dart';
import '../models/user.dart';
import 'user_detail_screen.dart';

/// Main screen: reactive user list with live count, filtering, and CRUD.
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _db = AppDatabase.instance;
  bool _adultsOnly = false;
  String _searchQuery = '';

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('sqlite_ultra Demo'),
        actions: [
          // Live count badge — updates without setState
          StreamBuilder<int>(
            stream: _db.users.watchCount(),
            builder: (ctx, snap) => Chip(
              label: Text('${snap.data ?? 0} users'),
              avatar: const Icon(Icons.people, size: 16),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),

      // ── Body ──────────────────────────────────────────────────────────────
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(child: _buildUserList()),
        ],
      ),

      // ── FAB ───────────────────────────────────────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddUserDialog,
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
    );
  }

  // ─── Filter bar ────────────────────────────────────────────────────────────

  Widget _buildFilterBar() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search by name…',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),
            const SizedBox(width: 12),
            FilterChip(
              label: const Text('Adults only'),
              selected: _adultsOnly,
              onSelected: (v) => setState(() => _adultsOnly = v),
            ),
          ],
        ),
      );

  // ─── User list ─────────────────────────────────────────────────────────────

  Widget _buildUserList() {
    // Build the reactive stream based on the current filter state.
    final stream = _adultsOnly
        ? _db.users.watchWhere(
            (t) => t.whereAge(18, op: WhereOperator.greaterOrEq)
                .orderBy('name'),
          )
        : _db.users.watchAll();

    return StreamBuilder<List<User>>(
      stream: stream,
      builder: (ctx, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        var users = snapshot.data ?? [];

        // Client-side name filter (on top of the DB-level age filter).
        if (_searchQuery.isNotEmpty) {
          users = users
              .where((u) =>
                  u.name.toLowerCase().contains(_searchQuery.toLowerCase()))
              .toList();
        }

        if (users.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.inbox, size: 64, color: Colors.grey),
                SizedBox(height: 8),
                Text('No users found', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: users.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (ctx, i) => _UserTile(
            user: users[i],
            onDelete: () => _db.users.deleteById(users[i].id!),
            onTap: () => _navigateToDetail(users[i]),
          ),
        );
      },
    );
  }

  // ─── Navigation & dialogs ──────────────────────────────────────────────────

  void _navigateToDetail(User user) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => UserDetailScreen(userId: user.id!),
      ),
    );
  }

  void _showAddUserDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final ageCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            TextField(
              controller: ageCtrl,
              decoration: const InputDecoration(labelText: 'Age'),
              keyboardType: TextInputType.number,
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
              final name = nameCtrl.text.trim();
              final email = emailCtrl.text.trim();
              final age = int.tryParse(ageCtrl.text.trim()) ?? 0;
              if (name.isEmpty || email.isEmpty || age <= 0) return;

              // INSERT — the list StreamBuilder updates automatically.
              await _db.users.insert(
                User(
                  name: name,
                  email: email,
                  age: age,
                  createdAt: DateTime.now(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

// ─── User tile ────────────────────────────────────────────────────────────────

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.onDelete,
    required this.onTap,
  });

  final User user;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: _colorForUser(user.id ?? 0),
        child: Text(
          user.name[0].toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text(user.name),
      subtitle: Text(
        '${user.email} • ${user.age} yrs • ⭐ ${user.score.toStringAsFixed(0)}',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!user.isActive)
            const Chip(
              label: Text('Inactive'),
              backgroundColor: Colors.orange,
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: onDelete,
            tooltip: 'Delete user',
          ),
        ],
      ),
    );
  }

  Color _colorForUser(int id) {
    const colors = [
      Colors.deepPurple,
      Colors.indigo,
      Colors.teal,
      Colors.cyan,
      Colors.green,
      Colors.orange,
    ];
    return colors[id % colors.length];
  }
}
