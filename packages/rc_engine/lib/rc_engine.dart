import 'package:engineering_core/engineering_core.dart';

/// A member design engine. Every implementation must return a [CalcResult]
/// with an explicit status: never a bare double, never an assumed PASS.
abstract interface class MemberDesignEngine {
  /// Stable module id, e.g. `rc.slab.oneway`.
  String get moduleId;

  /// Human-readable name for reports and the UI.
  String get title;

  /// Clause set this engine is written against.
  String get codeReference;

  /// Runs the design. Throws [UnimplementedError] until the module is migrated.
  CalcResult<Object> design(Map<String, Object?> inputs);
}

/// Placeholder that refuses to answer rather than returning a plausible number.
class NotMigratedEngine implements MemberDesignEngine {
  @override
  final String moduleId;
  @override
  final String title;
  @override
  final String codeReference;
  const NotMigratedEngine(
    this.moduleId,
    this.title, {
    this.codeReference = 'ECP 203-2025',
  });

  @override
  CalcResult<Object> design(Map<String, Object?> inputs) => CalcResult.review(
    'module $moduleId is not migrated yet: no calculation is performed',
    codeReference: codeReference,
  );
}
