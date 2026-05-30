import 'package:sqlite_ultra/sqlite_ultra.dart';

import '../models/post.dart';
import '../models/user.dart';

/// Application-level database singleton.
///
/// All table accessors are exposed as typed getters so the rest of the app
/// never touches [SqliteUltraDatabase] directly.
///
/// ```dart
/// final user = await AppDatabase.instance.users.findByEmail('a@b.com');
/// ```
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const _version = 1;

  bool _initialised = false;

  // ─── Table accessors ───────────────────────────────────────────────────────

  /// Accessor for the `users` table.
  UsersTable get users {
    _assertInitialised();
    final t = UsersTable();
    t.inject(
      db: SqliteUltraDatabase().rawDatabase,
      cache: SqliteUltraDatabase().cache,
      watcher: SqliteUltraDatabase().watcher,
      executor: SqliteUltraDatabase().executor,
      logger: SqliteUltraDatabase().logger,
    );
    return t;
  }

  /// Accessor for the `posts` table.
  PostsTable get posts {
    _assertInitialised();
    final t = PostsTable();
    t.inject(
      db: SqliteUltraDatabase().rawDatabase,
      cache: SqliteUltraDatabase().cache,
      watcher: SqliteUltraDatabase().watcher,
      executor: SqliteUltraDatabase().executor,
      logger: SqliteUltraDatabase().logger,
    );
    return t;
  }

  // ─── Initialisation ────────────────────────────────────────────────────────

  /// Initialises the database.  Call once in `main()` before `runApp`.
  Future<void> init() async {
    if (_initialised) return;

    await SqliteUltraDatabase().initialize(
      config: SqliteUltraConfig(
        databaseName: 'app_example.db',
        version: _version,
        cachePolicy: CachePolicy.moderate,
        logLevel: LogLevel.debug,
        enableWalMode: true,
        foreignKeysEnabled: true,
      ),
      tables: [
        UsersTable().definition,
        PostsTable().definition,
      ],
    );

    _initialised = true;
  }

  /// Closes all connections.  Call on app termination.
  Future<void> close() => SqliteUltraDatabase().close();

  /// Prints the current cache statistics.
  void printDiagnostics() {
    final diag = SqliteUltraDatabase().diagnostics();
    // ignore: avoid_print
    print('AppDatabase diagnostics: $diag');
  }

  // ─── Private ───────────────────────────────────────────────────────────────

  void _assertInitialised() {
    assert(_initialised, 'AppDatabase is not initialised. Call AppDatabase.instance.init() first.');
  }
}
