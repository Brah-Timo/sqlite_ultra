import 'package:build/build.dart';
import 'package:source_gen/source_gen.dart';

import 'table_generator.dart';

/// Entry-point for the sqlite_ultra code generator.
///
/// Registers the [TableGenerator] with `build_runner`.
/// The generator is activated via `build.yaml` (see below).
Builder sqliteUltraBuilder(BuilderOptions options) =>
    SharedPartBuilder([TableGenerator()], 'sqlite_ultra');
