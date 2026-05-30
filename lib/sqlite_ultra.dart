/// sqlite_ultra — A professional, type-safe SQLite wrapper for Flutter.
///
/// Features:
/// - **Auto Migrations**: Automatic schema diff and migration execution.
/// - **Typed Queries**: Compile-time safe, fluent query builder API.
/// - **Reactive Tables**: Stream-based reactive data layer powered by RxDart.
/// - **Query Cache**: Intelligent LRU + TTL cache with auto-invalidation.
/// - **Background Execution**: Automatic Dart Isolate routing for heavy queries.
///
/// ## Quick Start
/// ```dart
/// import 'package:sqlite_ultra/sqlite_ultra.dart';
///
/// await SqliteUltraDatabase().initialize(
///   config: const SqliteUltraConfig(databaseName: 'app.db', version: 1),
///   tables: [UsersTable().definition],
/// );
///
/// final users = SqliteUltraDatabase().table<UsersTable>('users');
/// await users.insert(User(name: 'Ahmed', email: 'a@b.com', age: 25));
/// Stream<List<User>> stream = users.watchAll();
/// ```
library sqlite_ultra;

// ── Core ────────────────────────────────────────────────────────────────────
export 'src/core/sqlite_ultra_database.dart';
export 'src/core/sqlite_ultra_config.dart';
export 'src/core/sqlite_ultra_exception.dart';
export 'src/core/sqlite_ultra_logger.dart';

// ── Annotations ─────────────────────────────────────────────────────────────
export 'annotations/sqlite_table.dart';
export 'annotations/sqlite_column.dart';
export 'annotations/sqlite_primary_key.dart';
export 'annotations/sqlite_foreign_key.dart';
export 'annotations/sqlite_index.dart';

// ── Table ────────────────────────────────────────────────────────────────────
export 'src/table/table_definition.dart';
export 'src/table/column_definition.dart';
export 'src/table/base_table.dart';
export 'src/table/table_registry.dart';

// ── Model ────────────────────────────────────────────────────────────────────
export 'src/model/base_model.dart';
export 'src/model/model_mapper.dart';
export 'src/model/model_serializer.dart';

// ── Query ────────────────────────────────────────────────────────────────────
export 'src/query/query_builder.dart';
export 'src/query/typed_query.dart';
export 'src/query/where_clause.dart';
export 'src/query/order_by_clause.dart';
export 'src/query/join_builder.dart';
export 'src/query/query_result.dart';

// ── Reactive ─────────────────────────────────────────────────────────────────
export 'src/reactive/reactive_table.dart';
export 'src/reactive/table_watcher.dart';
export 'src/reactive/change_event.dart';
export 'src/reactive/reactive_query.dart';

// ── Cache ────────────────────────────────────────────────────────────────────
export 'src/cache/query_cache.dart';
export 'src/cache/cache_entry.dart';
export 'src/cache/cache_policy.dart';
export 'src/cache/cache_invalidator.dart';

// ── Background ───────────────────────────────────────────────────────────────
export 'src/background/background_executor.dart';
export 'src/background/isolate_message.dart';
export 'src/background/isolate_runner.dart';

// ── Migration ────────────────────────────────────────────────────────────────
export 'src/migration/migration_manager.dart';
export 'src/migration/migration_script.dart';
export 'src/migration/diff_engine.dart';
export 'src/migration/schema_inspector.dart';
