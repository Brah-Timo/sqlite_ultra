import 'package:sqflite/sqflite.dart';

import '../core/sqlite_ultra_exception.dart';
import '../core/sqlite_ultra_logger.dart';
import 'migration_script.dart';

/// Executes an ordered list of [MigrationScript]s inside a single SQLite
/// transaction, guaranteeing atomicity.
///
/// If any script fails, the whole transaction is rolled back and a
/// [MigrationException] is thrown.
class MigrationRunner {
  /// Creates a [MigrationRunner].
  MigrationRunner({required SqliteUltraLogger logger}) : _logger = logger;

  final SqliteUltraLogger _logger;

  /// Runs [scripts] against [db] inside a transaction.
  ///
  /// Logs each script before execution.  Destructive scripts are additionally
  /// flagged with a warning.
  Future<void> run(
    Database db,
    List<MigrationScript> scripts,
  ) async {
    if (scripts.isEmpty) {
      _logger.info('MigrationRunner: no scripts to run.');
      return;
    }

    _logger.info(
      'MigrationRunner: executing ${scripts.length} migration script(s)…',
    );

    await db.transaction((txn) async {
      for (var i = 0; i < scripts.length; i++) {
        final script = scripts[i];
        if (script.isDestructive) {
          _logger.warn(
            'MigrationRunner [${i + 1}/${scripts.length}] '
            '⚠️  DESTRUCTIVE — ${script.description}',
          );
        } else {
          _logger.debug(
            'MigrationRunner [${i + 1}/${scripts.length}] '
            '[${script.type.name}] ${script.description}',
          );
        }
        _logger.verbose('SQL: ${script.sql}');

        try {
          await txn.execute(script.sql);
        } catch (e) {
          throw MigrationException(
            'Script ${i + 1} failed: ${script.description}\n'
            'SQL: ${script.sql}\n'
            'Error: $e',
            cause: e,
          );
        }
      }
    });

    _logger.info('MigrationRunner: all scripts executed successfully ✅');
  }
}
