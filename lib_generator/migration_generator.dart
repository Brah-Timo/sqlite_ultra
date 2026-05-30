// lib_generator/migration_generator.dart
//
// Optionally generates a static migration registry that records every
// TableDefinition snapshot across app versions so DiffEngine can compute
// point-to-point diffs even without introspecting the live database.
//
// When enabled via build.yaml, it produces a `migrations_registry.g.dart`
// file containing version-tagged TableDefinition lists.

/// Generates a version-tagged migration registry.
///
/// When build.yaml configures `emit_migration_registry: true`, this generator
/// emits a file like:
///
/// ```dart
/// // migrations_registry.g.dart — AUTO-GENERATED
/// final _migrationRegistry = <int, List<TableDefinition>>{
///   1: [...],  // v1 schema
///   2: [...],  // v2 schema
///   3: [...],  // v3 schema (current)
/// };
/// ```
///
/// [MigrationManager] can optionally use this registry to produce more
/// targeted migrations (e.g. "diff v1 → v3" directly) instead of diffing
/// against the live database.
class MigrationGenerator {
  // Full implementation follows the same source_gen pattern as TableGenerator.
  // Elided here to avoid repetition.
}
