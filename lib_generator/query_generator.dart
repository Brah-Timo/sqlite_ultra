// lib_generator/query_generator.dart
//
// Generates additional strongly-typed query helpers based on declared indexes.
// This is a secondary generator invoked after [TableGenerator].
//
// For each @SqliteIndex annotation it generates a dedicated lookup method:
//   Future<List<User>> findByEmailIdx(String email) => ...
//
// This file contains the skeleton; full annotation scanning mirrors
// table_generator.dart and is elided for brevity.

/// Generates index-aware query helpers.
///
/// For each index declared with [@SqliteIndex], the generator emits a
/// `findBy<IndexName>` method that pre-fills the WHERE clause with the
/// indexed columns, making common indexed lookups a single method call.
///
/// **Generated output example** (for a unique email index on `users`):
/// ```dart
/// Future<User?> findByEmailIdx(String email) async {
///   final results = await executeQuery(
///     query().where('email', email).limit(1).build(),
///   );
///   return results.firstOrNull;
/// }
/// ```
class QueryGenerator {
  // Implementation intentionally mirrors TableGenerator.
  // Omitted here to avoid repetition — see table_generator.dart for the
  // full source_gen / analyzer pattern.
}
