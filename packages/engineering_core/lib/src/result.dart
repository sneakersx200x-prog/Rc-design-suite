import 'calc_status.dart';

/// One step of a calculation trace, so a report can show how a number was made.
class TraceStep {
  final String label;
  final String expression;
  final String? value;
  final String? reference;
  const TraceStep(this.label, this.expression, {this.value, this.reference});

  @override
  String toString() =>
      '$label: $expression${value == null ? '' : ' = $value'}'
      '${reference == null ? '' : '  [$reference]'}';
}

/// A calculation outcome with its status, its value, why it has that status,
/// the code reference it relies on, and the trace that produced it.
class CalcResult<T> {
  final CalcStatus status;
  final T? value;
  final String reason;
  final String? codeReference;
  final List<TraceStep> trace;

  const CalcResult._(
    this.status,
    this.value,
    this.reason,
    this.codeReference,
    this.trace,
  );

  factory CalcResult.pass(
    T value, {
    String reason = 'computed',
    String? codeReference,
    List<TraceStep> trace = const [],
  }) => CalcResult._(CalcStatus.pass, value, reason, codeReference, trace);

  factory CalcResult.fail(
    T value,
    String reason, {
    String? codeReference,
    List<TraceStep> trace = const [],
  }) => CalcResult._(CalcStatus.fail, value, reason, codeReference, trace);

  factory CalcResult.review(
    String reason, {
    T? value,
    String? codeReference,
    List<TraceStep> trace = const [],
  }) => CalcResult._(CalcStatus.review, value, reason, codeReference, trace);

  factory CalcResult.invalidInput(
    String reason, {
    List<TraceStep> trace = const [],
  }) => CalcResult._(CalcStatus.invalidInput, null, reason, null, trace);

  factory CalcResult.notVerified(
    T? value,
    String reason, {
    String? codeReference,
    List<TraceStep> trace = const [],
  }) =>
      CalcResult._(CalcStatus.notVerified, value, reason, codeReference, trace);

  CalcResult<R> map<R>(R Function(T) f) => CalcResult._(
    status,
    value == null ? null : f(value as T),
    reason,
    codeReference,
    trace,
  );

  @override
  String toString() =>
      '${status.label}${value == null ? '' : ': $value'} — $reason';
}
