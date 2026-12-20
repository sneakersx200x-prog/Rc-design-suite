/// The five-state verdict the application must use everywhere.
///
/// A binary pass/fail is not enough: a calculation whose clause is not
/// verified is not a pass, and a missing input is not a fail.
enum CalcStatus {
  pass('PASS'),
  fail('FAIL'),
  review('REVIEW'),
  invalidInput('INVALID INPUT'),
  notVerified('NOT VERIFIED');

  const CalcStatus(this.label);
  final String label;

  bool get isAcceptable => this == CalcStatus.pass;
  bool get blocksDesign => this == CalcStatus.fail || this == CalcStatus.review;
}
