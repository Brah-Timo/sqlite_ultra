/// Describes the kind of data mutation that triggered a [ChangeEvent].
enum ChangeType {
  /// The watcher was just attached — triggers an initial data load.
  initial,

  /// One or more rows were inserted.
  insert,

  /// One or more rows were updated.
  update,

  /// One or more rows were deleted.
  delete,

  /// Multiple mutation types occurred in the same batch/transaction.
  mixed,
}

/// An event emitted by [TableWatcher] whenever a table's data changes.
///
/// Reactive consumers receive a [ChangeEvent] whenever an `INSERT`, `UPDATE`,
/// or `DELETE` is performed through sqlite_ultra's table API.  They can then
/// re-run their query to obtain fresh results.
class ChangeEvent {
  /// Creates a [ChangeEvent].
  const ChangeEvent({
    required this.tableName,
    required this.type,
    this.affectedIds,
    this.timestamp,
  });

  /// The name of the table that changed.
  final String tableName;

  /// The category of mutation.
  final ChangeType type;

  /// Optional list of primary-key values for the rows that were modified.
  ///
  /// When `null` the watcher should assume all rows may be stale.
  final List<dynamic>? affectedIds;

  /// When the change occurred.
  ///
  /// Defaults to `null` for lightweight events where the timestamp is not
  /// needed.
  final DateTime? timestamp;

  @override
  String toString() =>
      'ChangeEvent($tableName, ${type.name}'
      '${affectedIds != null ? ", ids: $affectedIds" : ""}'
      ')';
}
