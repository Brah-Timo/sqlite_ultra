import 'package:flutter/material.dart';

import 'database/app_database.dart';
import 'models/user.dart';
import 'screens/users_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── 1. Initialise the database ─────────────────────────────────────────────
  await AppDatabase.instance.init();

  // ── 2. Seed demo data on first run ────────────────────────────────────────
  await _seedIfEmpty();

  runApp(const SqliteUltraExampleApp());
}

/// Seeds the database with demo data if it is empty.
Future<void> _seedIfEmpty() async {
  final db = AppDatabase.instance;
  final existingCount = await db.users.count();
  if (existingCount > 0) return;

  await db.users.insertAll([
    const User(
      name: 'Alice Johnson',
      email: 'alice@example.com',
      age: 28,
      bio: 'Flutter developer and open-source enthusiast.',
      score: 1250.0,
    ),
    const User(
      name: 'Bob Smith',
      email: 'bob@example.com',
      age: 34,
      bio: 'Backend engineer who dabbles in Dart.',
      score: 870.0,
    ),
    const User(
      name: 'Charlie Brown',
      email: 'charlie@example.com',
      age: 16,
      score: 310.0,
    ),
    const User(
      name: 'Diana Prince',
      email: 'diana@example.com',
      age: 22,
      bio: 'UI/UX designer turned developer.',
      score: 2100.0,
    ),
    const User(
      name: 'Eve Williams',
      email: 'eve@example.com',
      age: 19,
      score: 590.0,
    ),
  ]);
}

/// Root widget.
class SqliteUltraExampleApp extends StatelessWidget {
  const SqliteUltraExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'sqlite_ultra Example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
      ),
      home: const UsersScreen(),
    );
  }
}
