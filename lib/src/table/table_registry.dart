import '../core/sqlite_ultra_exception.dart';
import 'base_table.dart';

/// A lightweight registry that maps table names to [BaseTable] factories.
///
/// Tables are registered with [register] (called automatically by generated
/// code or by [SqliteUltraDatabase.registerTable]) and retrieved with [get].
///
/// The registry is internal to the package — application code interacts with
/// it only indirectly through `SqliteUltraDatabase.table`.
class TableRegistry {
  /// Creates an empty [TableRegistry].
  TableRegistry();

  final Map<String, BaseTable Function()> _factories = {};

  /// Registers a factory function that produces instances of [T].
  ///
  /// [name] is the table name as it appears in the database file.
  /// [factory] will be called each time [get] is invoked for [name].
  void register<T extends BaseTable>(String name, T Function() factory) {
    _factories[name] = factory;
  }

  /// Returns a fresh instance of [T] for the given [tableName].
  ///
  /// Throws [SqliteUltraException] if no factory has been registered for
  /// [tableName].
  T get<T extends BaseTable>(String tableName) {
    final factory = _factories[tableName];
    if (factory == null) {
      throw SqliteUltraException(
        'No table registered with name "$tableName". '
        'Did you forget to call registerTable() or include it in the '
        'SqliteUltraDatabase.initialize() tables list?',
      );
    }
    return factory() as T;
  }

  /// Returns `true` if a factory is registered for [tableName].
  bool contains(String tableName) => _factories.containsKey(tableName);

  /// Returns all registered table names.
  Iterable<String> get registeredNames => _factories.keys;
}
