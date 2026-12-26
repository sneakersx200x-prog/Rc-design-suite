// The frame's schedule, held to the engine and to itself.
//
// The schedule is the page a man cuts steel from, so the checks here are the
// ones that matter at the yard: a row's weight is its own count times its own
// cut length at its own diameter; the total is the sum of the numbers printed
// above it; and every cut length has its derivation under the table, in the
// same unit, with the same numbers.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/portal_frame_engine.dart';
import 'package:astruct/portal_frame_schedule.dart';
import 'package:astruct/portal_frame_steel.dart';

const _input = PortalFrameInput(fcu: 35, fy: 420);

/// The note that carries [mark]'s derivation, with the isolate marks stripped.
String? _noteFor(ElementSchedule s, String mark) {
  for (final n in s.notes) {
    final clean = n.replaceAll('\u2066', '').replaceAll('\u2069', '');
    if (clean.startsWith('$mark ')) return clean;
  }
  return null;
}

void main() {
  test('every row weighs what its own count and cut say', () {
    final s = portalFrameSchedule(designPortalFrame(_input));
    for (final r in s.rows.where((r) => r.counted)) {
      final expected = r.count * (r.cutMm / 1000) * barKgPerM(r.diameterMm);
      expect(
        r.weightKg,
        closeTo(expected, 1e-9),
        reason: '${r.mark} weighs something other than its own bars',
      );
    }
  });

  test('the total is the sum of the weights it prints', () {
    final s = portalFrameSchedule(designPortalFrame(_input));
    final printed = s.rows.fold<double>(
      0,
      (a, r) =>
          a + (r.counted ? double.parse(r.weightKg.toStringAsFixed(1)) : 0),
    );
    expect(s.totalKg, closeTo(printed, 1e-9));
    expect(s.totalKg, greaterThan(0));
  });

  test('the beam rows carry the drawing\'s own counts', () {
    final d = designPortalFrame(_input);
    final s = portalFrameSchedule(d);
    final steel = PortalJointSteel.of(d);
    BarScheduleRow row(String mark) => s.rows.firstWhere((r) => r.mark == mark);
    expect(row('FR-B1').count, steel.beamTopBars);
    expect(row('FR-B2').count, steel.beamBottomBars);
    expect(row('FR-J1').count, steel.hoopCount);
    expect(row('FR-B1').diameterMm, steel.topBarMm);
    expect(row('FR-J1').diameterMm, steel.hoopDiaMm);
  });

  test('every counted cut length has its derivation, in metres', () {
    final s = portalFrameSchedule(designPortalFrame(_input));
    for (final r in s.rows.where((r) => r.counted)) {
      final note = _noteFor(s, r.mark);
      expect(note, isNotNull, reason: '${r.mark} has no derivation');
      final metres = (r.cutMm / 1000).toStringAsFixed(2);
      expect(
        note,
        contains('${r.mark} $metres ='),
        reason: '${r.mark} prints a cut the note does not open with',
      );
    }
  });

  test(
    'a link cut carries its two bends and two tails, not a bare perimeter',
    () {
      final s = portalFrameSchedule(designPortalFrame(_input));
      final note = _noteFor(s, 'FR-J1')!;
      // perimeter + 2 × tail + 2 × bend, three terms and two of them doubled.
      expect(note.split('+').length, 3);
      expect(note, contains('2×'));
    },
  );

  test('a column with no stirrup spacing is a row without a number', () {
    final s = portalFrameSchedule(designPortalFrame(_input));
    final row = s.rows.firstWhere((r) => r.mark == 'FR-C2');
    expect(row.counted, isFalse);
    expect(row.gap, GapKind.noProjectInput);
    expect(row.cannotCount, isNotEmpty);

    // And with a spacing entered, it counts: the same frame, one input more.
    final entered = portalFrameSchedule(
      designPortalFrame(
        const PortalFrameInput(fcu: 35, fy: 420, columnStirrupSpacingMm: 150),
      ),
    );
    final counted = entered.rows.firstWhere((r) => r.mark == 'FR-C2');
    expect(counted.counted, isTrue);
    expect(counted.spacingMm, 150);
    expect(counted.count, (4000 / 150).ceil() + 1);
  });

  test('a bar cut straight is drawn straight, and its shortfall is said', () {
    final d = designPortalFrame(_input);
    final s = portalFrameSchedule(d);
    final top = s.rows.firstWhere((r) => r.mark == 'FR-B1');
    expect(top.shape, ScheduleShape.straight);
    if (!d.continuity.beamTopAnchored) {
      expect(
        s.notes.any((n) => n.contains('L_d')),
        isTrue,
        reason: 'a straight bar short of L_d says so under the table',
      );
    }
  });
}
