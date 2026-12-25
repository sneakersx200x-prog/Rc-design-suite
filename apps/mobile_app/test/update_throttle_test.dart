import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/check_log.dart';
import 'package:astruct/update/release_check.dart';
import 'package:astruct/update/update_gate.dart';

// How often the app is allowed to ask.
//
// His connection is metered, and the release list does not change every hour:
// one question a day is the budget, and the alarm keeps the same one. The build
// is handed to other people, and their data is not his to spend either.
// The record both halves write is what makes the rule hold across a restart - a
// launch ten minutes after the background check asks nothing.
//
// The exception is the attempt that never reached the server. It spent nothing,
// so a phone that opened the app in a lift is allowed another try soon after,
// rather than being silent for six hours because of where it was standing.

LastCheck _ok(DateTime at) =>
    LastCheck(at: at, ok: true, version: '1.20.0', source: 'app');

LastCheck _failed(DateTime at, String reason, {String source = 'app'}) =>
    LastCheck(at: at, ok: false, failure: reason, source: source);

void main() {
  final now = DateTime(2026, 12, 25, 12, 0);

  test('a phone that has never checked asks at once', () {
    expect(UpdateGate.checkDue(null, now), isTrue);
  });

  test('an answer twenty-three hours old is not asked again', () {
    expect(
      UpdateGate.checkDue(_ok(now.subtract(const Duration(hours: 23))), now),
      isFalse,
    );
  });

  test('a day is the next question', () {
    expect(
      UpdateGate.checkDue(_ok(now.subtract(const Duration(hours: 24))), now),
      isTrue,
    );
  });

  test('a check from the other half holds this one back too', () {
    // The line the alarm writes, parsed exactly as it writes it.
    final last = CheckLog.parse('2026-12-25T06:30:00.000Z ok 1.20.0 bg');
    expect(last, isNotNull);
    expect(UpdateGate.checkDue(last, now), isFalse);
    expect(
      UpdateGate.checkDue(last, now.add(const Duration(hours: 24))),
      isTrue,
    );
  });

  test('an error from the server is still a check that was made', () {
    expect(
      UpdateGate.checkDue(
        _failed(now.subtract(const Duration(hours: 1)), CheckFailure.server),
        now,
      ),
      isFalse,
    );
  });

  test('no network is retried in minutes, not in a day', () {
    final tenMinutesAgo = now.subtract(const Duration(minutes: 10));
    expect(
      UpdateGate.checkDue(_failed(tenMinutesAgo, CheckFailure.noNetwork), now),
      isFalse,
    );
    expect(
      UpdateGate.checkDue(
        _failed(
          now.subtract(const Duration(minutes: 16)),
          CheckFailure.noNetwork,
        ),
        now,
      ),
      isTrue,
    );
    // A timeout is the same story: nothing was read, so nothing was spent.
    expect(
      UpdateGate.checkDue(
        _failed(
          now.subtract(const Duration(minutes: 20)),
          CheckFailure.timeout,
        ),
        now,
      ),
      isTrue,
    );
  });

  test('a phone whose clock went backwards is not locked out', () {
    expect(
      UpdateGate.checkDue(_ok(now.add(const Duration(hours: 2))), now),
      isTrue,
    );
  });
}
