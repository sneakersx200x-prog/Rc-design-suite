import 'package:engineering_core/engineering_core.dart';

/// One validated input field.
class FieldCheck {
  final String field;
  final CalcStatus status;
  final String message;
  const FieldCheck(this.field, this.status, this.message);

  bool get ok => status == CalcStatus.pass;
}

/// Validators used before any calculation runs. A rejected input stops the
/// calculation; it is never clamped to a plausible value.
class Validators {
  static FieldCheck positive(String field, double? value, {String unit = ''}) {
    if (value == null) {
      return FieldCheck(field, CalcStatus.invalidInput, '$field is required');
    }
    if (value.isNaN || value.isInfinite) {
      return FieldCheck(
        field,
        CalcStatus.invalidInput,
        '$field is not a number',
      );
    }
    if (value <= 0) {
      return FieldCheck(
        field,
        CalcStatus.invalidInput,
        '$field must be greater than zero, got $value $unit',
      );
    }
    return FieldCheck(field, CalcStatus.pass, '$field = $value $unit');
  }

  static FieldCheck inRange(
    String field,
    double? value,
    double min,
    double max, {
    String unit = '',
  }) {
    final p = positive(field, value, unit: unit);
    if (!p.ok) return p;
    if (value! < min || value > max) {
      return FieldCheck(
        field,
        CalcStatus.review,
        '$field = $value $unit is outside the verified range $min–$max $unit',
      );
    }
    return FieldCheck(field, CalcStatus.pass, '$field = $value $unit');
  }

  static FieldCheck oneOf(String field, double? value, List<double> allowed) {
    if (value == null) {
      return FieldCheck(field, CalcStatus.invalidInput, '$field is required');
    }
    if (!allowed.contains(value)) {
      return FieldCheck(
        field,
        CalcStatus.invalidInput,
        '$field = $value is not one of ${allowed.join(", ")}',
      );
    }
    return FieldCheck(field, CalcStatus.pass, '$field = $value');
  }

  /// Every check must pass before a calculation is allowed to run.
  static CalcStatus overall(List<FieldCheck> checks) {
    if (checks.any((c) => c.status == CalcStatus.invalidInput)) {
      return CalcStatus.invalidInput;
    }
    if (checks.any((c) => c.status == CalcStatus.review))
      return CalcStatus.review;
    return CalcStatus.pass;
  }
}
