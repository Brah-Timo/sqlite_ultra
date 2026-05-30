import 'package:logger/logger.dart';

/// Minimum severity of messages emitted by [SqliteUltraLogger].
enum LogLevel {
  /// Everything, including trace-level internal details.
  verbose,

  /// Diagnostic information useful during development.
  debug,

  /// High-level operational events (initialisation, migrations, etc.).
  info,

  /// Non-fatal anomalies that should be investigated.
  warn,

  /// Errors that may affect correctness or data integrity.
  error,

  /// Suppress all output. Recommended for production.
  nothing,
}

/// Internal logging façade for the sqlite_ultra package.
///
/// Wraps the `logger` package with a fixed `[sqlite_ultra]` prefix so
/// every message is easily filterable in a mixed-package log stream.
///
/// End-users control verbosity through [SqliteUltraConfig.logLevel].
class SqliteUltraLogger {
  /// Creates a logger at the given [level].
  SqliteUltraLogger(this.level) {
    _inner = Logger(
      printer: PrettyPrinter(
        methodCount: 0,
        errorMethodCount: 8,
        lineLength: 80,
        colors: true,
        printEmojis: true,
        dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
      ),
      level: _toLoggerLevel(level),
    );
  }

  /// The minimum level at which messages are printed.
  final LogLevel level;

  late final Logger _inner;

  static const String _tag = '[sqlite_ultra]';

  /// Emit a verbose / trace message.
  void verbose(String message) => _inner.t('$_tag $message');

  /// Emit a debug message.
  void debug(String message) => _inner.d('$_tag $message');

  /// Emit an informational message.
  void info(String message) => _inner.i('$_tag $message');

  /// Emit a warning message.
  void warn(String message) => _inner.w('$_tag $message');

  /// Emit an error message, optionally with the originating [error] and
  /// [stackTrace].
  void error(String message, [Object? error, StackTrace? stackTrace]) =>
      _inner.e('$_tag $message', error: error, stackTrace: stackTrace);

  Level _toLoggerLevel(LogLevel l) => switch (l) {
        LogLevel.verbose => Level.trace,
        LogLevel.debug   => Level.debug,
        LogLevel.info    => Level.info,
        LogLevel.warn    => Level.warning,
        LogLevel.error   => Level.error,
        LogLevel.nothing => Level.off,
      };
}
