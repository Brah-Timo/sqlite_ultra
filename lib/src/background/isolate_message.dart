/// The message sent from the main isolate to a background [IsolateRunner].
///
/// All fields must be primitive / JSON-serialisable because Dart Isolates
/// share no heap — data crosses the boundary via [SendPort] as plain objects.
class IsolateMessage {
  /// Creates an [IsolateMessage].
  const IsolateMessage({
    required this.sql,
    required this.args,
    required this.databasePath,
    this.id,
  });

  /// The SQL query to execute.
  final String sql;

  /// Positional binding arguments.
  final List<dynamic> args;

  /// Absolute file-system path to the SQLite database file.
  ///
  /// The background isolate opens its own [Database] connection at this path.
  final String databasePath;

  /// Optional correlation ID for matching responses to requests.
  final int? id;

  // ─── Serialisation ─────────────────────────────────────────────────────────

  /// Converts the message to a plain [Map] that can cross isolate boundaries.
  Map<String, dynamic> toMap() => {
        'sql': sql,
        'args': args,
        'databasePath': databasePath,
        if (id != null) 'id': id,
      };

  /// Reconstructs an [IsolateMessage] from a [Map] received in the background
  /// isolate.
  factory IsolateMessage.fromMap(Map<dynamic, dynamic> map) => IsolateMessage(
        sql: map['sql'] as String,
        args: (map['args'] as List<dynamic>?) ?? const [],
        databasePath: map['databasePath'] as String,
        id: map['id'] as int?,
      );

  @override
  String toString() =>
      'IsolateMessage(id: $id, sql: ${sql.length > 60 ? '${sql.substring(0, 60)}…' : sql})';
}

/// The response sent back from a background [IsolateRunner].
class IsolateResponse {
  /// Creates an [IsolateResponse].
  const IsolateResponse({
    required this.id,
    this.rows,
    this.error,
  });

  /// Correlation ID matching the originating [IsolateMessage.id].
  final int id;

  /// Query result rows, or `null` if [error] is set.
  final List<Map<String, dynamic>>? rows;

  /// Error string, or `null` if the query succeeded.
  final String? error;

  /// Whether the query succeeded.
  bool get isSuccess => error == null;
}
