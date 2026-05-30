import 'dart:async';
import 'dart:isolate';

import 'package:sqflite/sqflite.dart';

import '../core/sqlite_ultra_exception.dart';
import '../core/sqlite_ultra_logger.dart';
import 'isolate_message.dart';

/// A single long-lived Dart Isolate that accepts [IsolateMessage]s, executes
/// the SQL query, and sends back the rows (or an error).
///
/// The isolate is spawned lazily and lives until [dispose] is called.
/// [BackgroundExecutor] maintains a pool of [IsolateRunner]s and picks the
/// least-busy one for each heavy query.
class IsolateRunner {
  /// Creates an [IsolateRunner] identified by [id].
  IsolateRunner({required this.id, required SqliteUltraLogger logger})
      : _logger = logger;

  /// Human-readable identifier for this runner (e.g. `'worker-0'`).
  final int id;

  final SqliteUltraLogger _logger;

  Isolate? _isolate;
  SendPort? _sendPort;
  ReceivePort? _controlPort;

  bool _ready = false;
  bool _busy = false;

  /// Whether the runner has been spawned and is ready to accept work.
  bool get isReady => _ready;

  /// Whether the runner is currently executing a query.
  bool get isBusy => _busy;

  /// Whether the runner is idle and available for work.
  bool get isAvailable => _ready && !_busy;

  // ─── Lifecycle ─────────────────────────────────────────────────────────────

  /// Spawns the background isolate.  Must be called before [execute].
  Future<void> spawn() async {
    if (_ready) return;
    _controlPort = ReceivePort();
    _isolate = await Isolate.spawn(
      _workerEntryPoint,
      _controlPort!.sendPort,
      debugName: 'sqlite_ultra_worker_$id',
      errorsAreFatal: false,
    );
    _sendPort = await _controlPort!.first as SendPort;
    _ready = true;
    _logger.debug('IsolateRunner #$id spawned.');
  }

  /// Executes [message] in the background isolate and returns the rows.
  Future<List<Map<String, dynamic>>> execute(IsolateMessage message) async {
    if (!_ready) throw const IsolateException('IsolateRunner is not ready.');
    _busy = true;

    final replyPort = ReceivePort();
    _sendPort!.send({
      'message': message.toMap(),
      'replyPort': replyPort.sendPort,
    });

    try {
      final raw = await replyPort.first;
      if (raw is List) {
        return raw.cast<Map<String, dynamic>>();
      }
      // Error string from the isolate
      throw IsolateException('Background isolate error: $raw');
    } finally {
      replyPort.close();
      _busy = false;
    }
  }

  /// Kills the background isolate and cleans up resources.
  void dispose() {
    _isolate?.kill(priority: Isolate.beforeNextEvent);
    _controlPort?.close();
    _ready = false;
    _logger.debug('IsolateRunner #$id disposed.');
  }

  // ─── Static isolate entry point ────────────────────────────────────────────

  /// Entry point for the background isolate.
  ///
  /// This function runs in a fresh Dart isolate with no access to the main
  /// isolate's memory.  It opens its own sqflite connection to the database
  /// file and handles requests until the isolate is killed.
  static Future<void> _workerEntryPoint(SendPort mainSendPort) async {
    final receivePort = ReceivePort();
    mainSendPort.send(receivePort.sendPort);

    await for (final data in receivePort) {
      if (data is! Map) continue;

      final message = IsolateMessage.fromMap(
        data['message'] as Map<dynamic, dynamic>,
      );
      final replyPort = data['replyPort'] as SendPort;

      Database? db;
      try {
        db = await openDatabase(message.databasePath);
        final rows = await db.rawQuery(
          message.sql,
          message.args.isEmpty ? null : message.args,
        );
        replyPort.send(rows.toList());
      } catch (e) {
        replyPort.send('ERROR: $e');
      } finally {
        await db?.close();
      }
    }
  }
}
