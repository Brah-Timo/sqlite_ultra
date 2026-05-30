import 'base_model.dart';
import 'model_mapper.dart';

/// Utility that wraps a [ModelMapper] with extra serialisation helpers.
///
/// Use [ModelSerializer] when you need more control over how models are
/// converted — for example, for JSON export/import, CSV generation, or
/// diff-checking before an update.
class ModelSerializer<T extends BaseModel> {
  /// Creates a [ModelSerializer] backed by [mapper].
  const ModelSerializer(this.mapper);

  /// The underlying mapper.
  final ModelMapper<T> mapper;

  // ─── Single row ────────────────────────────────────────────────────────────

  /// Converts a raw row [map] to [T].
  T fromMap(Map<String, dynamic> map) => mapper.fromMap(map);

  /// Converts [model] to a raw row map.
  Map<String, dynamic> toMap(T model) => mapper.toMap(model);

  // ─── Lists ─────────────────────────────────────────────────────────────────

  /// Converts a list of raw row maps to a list of [T].
  List<T> fromMapList(List<Map<String, dynamic>> rows) =>
      rows.map(fromMap).toList();

  /// Converts a list of [T] to a list of raw row maps.
  List<Map<String, dynamic>> toMapList(List<T> models) =>
      models.map(toMap).toList();

  // ─── Diff ──────────────────────────────────────────────────────────────────

  /// Returns the column-level diff between [original] and [updated].
  ///
  /// Only columns whose values differ are included in the result.  Useful for
  /// generating targeted `UPDATE SET col = ?` statements.
  Map<String, dynamic> diff(T original, T updated) {
    final a = toMap(original);
    final b = toMap(updated);
    final result = <String, dynamic>{};
    for (final key in b.keys) {
      if (a[key] != b[key]) result[key] = b[key];
    }
    return result;
  }

  // ─── Merge ─────────────────────────────────────────────────────────────────

  /// Returns a new instance of [T] with [overrides] applied on top of [base].
  ///
  /// Useful for partial updates: fetch a row, merge in the changed fields,
  /// and call [BaseTable.update].
  T merge(T base, Map<String, dynamic> overrides) {
    final map = {...toMap(base), ...overrides};
    return fromMap(map);
  }
}
