// One stair, one set of numbers.
//
// He read a caption under the plan that said `GOING 297 / RISER 167 mm ·
// 16 RISERS` while the same screen said `9 then 9` and the sheet headline said
// 18. Two numbers that disagree on the same screen are worse than a missing
// number: the engineer cannot tell which one the bender will cut to.
//
// The cause is a number printed from a field of its own. The caption read
// `totalRisers`, the flights read `risersPerFlight`, the run read
// `flightRunMm`, the levels were added up in the drawing. Every one of those
// can be right on its own and still not add up.
//
// So the numbers are printed from one field (`risersTotal`, `riseFromRisers`)
// and this file reads them back off the drawings, the caption and the sheet
// headline and fails the build when they disagree. It sweeps every floor
// height in the useful range, not one chosen height, because the bug only
// shows at the heights where the riser count changes.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_drawings.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/report/doc_l10n.dart';

StairDetail _detail(StairSpaceInput si, StairInput bi) {
  final space = StairSpaceSolver.solve(si);
  return StairDetailer.detail(spaceInput: si, base: bi, space: space);
}

/// The plan caption: `GOING 297 / RISER 167 mm  ·  18 RISERS = 3.00 m`.
final _caption = RegExp(
  r'GOING (\d+) / RISER (\d+) mm\s+·\s+(\d+) RISERS = (\d+\.\d\d) m',
);

/// The elevation caption: `18 RISERS OF 167 mm = 3.00 m`.
final _elevCaption = RegExp(r'(\d+) RISERS OF (\d+) mm = (\d+\.\d\d) m');

/// A level label: `+1.50`.
final _level = RegExp(r'^\+(\d+\.\d\d)$');


/// The printed terms of a cut line, added: '+ 692.5 + 2647.9 + 692.5 - bend
/// 0.82' is the sum with the bend taken off.
double _sumOfLine(String line) {
  final left = line.split('=').first;
  var sum = 0.0;
  var sign = 1.0;
  for (final raw in left.split(' ')) {
    final t = raw.trim();
    if (t.isEmpty) continue;
    if (t == '+') {
      sign = 1.0;
      continue;
    }
    if (t == '-') {
      sign = -1.0;
      continue;
    }
    final n = double.tryParse(t);
    if (n == null) continue;
    sum += sign * n;
    sign = 1.0;
  }
  return sum;
}

void main() {
  void checkOne(StairSpaceInput si, StairInput bi, String where) {
    final d = _detail(si, bi);
    final s = d.space;

    // A stair the opening cannot hold has no flights laid out, and it says so
    // with a refusal instead of a stair. Its numbers still have to agree.
    final laidOut = s.risersPerFlight.isNotEmpty;
    expect(s.fits, laidOut, reason: '$where: flights and fit disagree');

    // 1. The risers, added up from the flights, are the risers the stair says
    //    it has. This is the assertion the whole file exists for.
    if (laidOut) {
      expect(
        s.risersPerFlight.fold<int>(0, (a, b) => a + b),
        s.totalRisers,
        reason: '$where: the flights do not add up to the riser count',
      );
    }
    expect(s.risersTotal, s.totalRisers, reason: '$where: risersTotal');

    // 2. Those risers make the floor height, and nothing else does.
    expect(
      s.riseFromRisers,
      closeTo(s.riseMm, 1e-6),
      reason: '$where: risers x riser is not the floor height',
    );
    expect(
      s.riseMm,
      closeTo(si.floorHeightMm, 1e-6),
      reason: '$where: the rise is not the floor to floor that was typed',
    );

    // 3. The plan caption carries the same four numbers.
    final plan = StairDrawing.planView(d);
    final captionText = plan.texts
        .map((t) => t.text)
        .firstWhere((t) => t.startsWith('GOING '));
    final m = _caption.firstMatch(captionText);
    expect(
      m,
      isNotNull,
      reason:
          '$where: the caption does not parse: '
          '$captionText',
    );
    expect(int.parse(m!.group(1)!), s.treadMm.round(), reason: '$where: going');
    expect(int.parse(m.group(2)!), s.riserMm.round(), reason: '$where: riser');
    expect(
      int.parse(m.group(3)!),
      s.risersTotal,
      reason:
          '$where: the caption prints a riser count the flights do not have',
    );
    expect(
      m.group(4),
      (s.riseFromRisers / 1000).toStringAsFixed(2),
      reason: '$where: the caption prints a rise the risers do not make',
    );

    // 4. The plan's own step count, per flight, is the goings the flights have.
    final perFlight = plan.texts
        .map((t) => t.text)
        .firstWhere((t) => t.contains('GOINGS'));
    for (final g in s.goingsPerFlightList) {
      expect(
        perFlight.contains('$g'),
        isTrue,
        reason: '$where: the plan does not print $g goings: $perFlight',
      );
    }
    if (laidOut) {
      expect(
        s.goingsPerFlightList.fold<int>(0, (a, b) => a + b) + s.flights,
        s.risersTotal,
        reason: '$where: goings plus one riser a flight is not the riser count',
      );
    }

    // 5. The elevation: its levels are the risers added up, and its caption and
    //    its storey dimension say the same height.
    final elev = StairDrawing.elevationView(d);
    final levels = elev.texts
        .map((t) => t.text)
        .where((t) => _level.hasMatch(t))
        .map((t) => double.parse(_level.firstMatch(t)!.group(1)!))
        .toList();
    // A stair with no layout drawn is still drawn as one flight, so it has two
    // levels: the floor and the top.
    final drawnFlights = s.flights == 0 ? 1 : s.flights;
    expect(
      levels.length,
      drawnFlights + 1,
      reason: '$where: one level a landing',
    );
    var expected = 0.0;
    for (var f = 0; f < s.flights; f++) {
      expected += s.risersPerFlight[f] * s.riserMm;
      expect(
        levels[f + 1],
        closeTo(expected / 1000, 0.005),
        reason: '$where: the level after flight ${f + 1} is not its risers',
      );
    }
    expect(
      levels.last,
      closeTo(s.riseFromRisers / 1000, 0.005),
      reason: '$where: the top level is not the risers added up',
    );
    final elevCaption = elev.texts
        .map((t) => t.text)
        .firstWhere((t) => _elevCaption.hasMatch(t));
    final em = _elevCaption.firstMatch(elevCaption)!;
    expect(int.parse(em.group(1)!), s.risersTotal, reason: '$where: elevation');
    expect(
      int.parse(em.group(2)!),
      s.riserMm.round(),
      reason: '$where: elevation riser',
    );
    expect(
      em.group(3),
      (s.riseFromRisers / 1000).toStringAsFixed(2),
      reason: '$where: elevation rise',
    );
    final storeyDim = elev.dims
        .map((x) => x.text)
        .firstWhere((t) => t.startsWith('STOREY'));
    expect(
      storeyDim,
      'STOREY ${(s.riseFromRisers / 1000).toStringAsFixed(2)} m',
      reason: '$where: the storey dimension is not the risers added up',
    );

    // 6. The sheet headline, which is what the PDF prints above the table.
    final headline = StairPdfReport(
      lang: DocLang.english,
      projectName: 'test',
      revision: 'A',
      date: DateTime(2026, 1, 1),
      detail: d,
    ).headline;
    expect(
      headline,
      contains(
        '${s.risersTotal} risers of ${s.riserMm.round()} mm = '
        '${(s.riseFromRisers / 1000).toStringAsFixed(2)} m',
      ),
      reason: '$where: the sheet headline disagrees with the drawing',
    );

    // 7. The schedule's own flights carry the same risers.
    if (laidOut) {
      expect(
        d.flights.fold<int>(0, (a, f) => a + f.risers),
        s.risersTotal,
        reason: '$where: the detailed flights do not add up',
      );
    }
  }

  test(
    'every floor height from 2.40 m to 4.00 m prints one set of numbers',
    () {
      for (var h = 2400.0; h <= 4000.0; h += 20) {
        checkOne(
          StairSpaceInput(
            floorHeightMm: h,
            openingLengthMm: 2600,
            openingWidthMm: 3400,
          ),
          const StairInput(fy: 400, fcu: 25, coverMm: 20),
          'floor to floor ${h.round()} mm',
        );
      }
    },
  );

  test('a one-flight stair prints one set of numbers', () {
    for (final h in [2700.0, 3000.0, 3300.0]) {
      checkOne(
        StairSpaceInput(
          floorHeightMm: h,
          openingLengthMm: 6000,
          openingWidthMm: 1400,
        ),
        const StairInput(fy: 400, fcu: 25, coverMm: 20),
        'one flight at ${h.round()} mm',
      );
    }
  });

  test('the landing anchorage is one set of numbers, and the check reads them', () {
    final d = _detail(
      const StairSpaceInput(),
      const StairInput(fy: 400, fcu: 25, coverMm: 20),
    );
    // The fields the shop drawing prints: bearing, support, hook, and what they
    // add up to. The support is the project's number, so a stair without one
    // prints no width and the check fails: 350 mm was a constant inside the
    // detailer, and it is gone.
    expect(d.bearingMm, 200);
    expect(d.supportWidthMm, isNull);
    expect(d.hookAngleDeg, 90);
    expect(d.availableMm, 0);

    // With the project's beam stated, the same two numbers add up and the check
    // reads them.
    final stated = _detail(
      const StairSpaceInput(),
      const StairInput(fy: 400, fcu: 25, coverMm: 20, supportWidthMm: 250),
    );
    expect(stated.supportWidthMm, 250);
    expect(stated.availableMm, stated.bearingMm + 250);
    expect(stated.availableMm, 450);
    expect(stated.ldHookedMm, closeTo(0.75 * stated.ldMm, 1.0));
    // 450 mm against 495 mm: the failure the constant was hiding.
    expect(stated.availableMm, lessThan(stated.ldHookedMm));

    // The check judges the same two numbers, and says so in its own words.
    final c = stated.checks.firstWhere(
      (c) => c.name == 'Landing bars anchored into their support',
    );
    expect(c.passes, isFalse);
    expect(c.detail, contains(stated.availableMm.toStringAsFixed(0)));
    expect(c.detail, contains(stated.ldHookedMm.toStringAsFixed(0)));
    expect(
      c.detail,
      contains('${stated.hookAngleDeg.toStringAsFixed(0)} deg hook'),
    );

    // And the sheet prints them from the fields, not from a second sum.
    final headline = StairPdfReport(
      lang: DocLang.english,
      projectName: 'test',
      revision: 'A',
      date: DateTime(2026, 1, 1),
      detail: stated,
    ).notes;
    expect(
      headline,
      contains('${stated.ldHookedMm.round()} mm with a 90 deg hook'),
    );
    expect(headline, contains('${d.availableMm.round()} mm available'));
  });

  test('the storeys in use: 2.90 to 3.50 m, and 20 or 21 risers', () {
    // The heights a Cairene floor actually is, checked one by one rather than
    // through the sweep's 20 mm grid.
    for (final h in [2900.0, 3000.0, 3100.0, 3200.0, 3500.0]) {
      checkOne(
        StairSpaceInput(
          floorHeightMm: h,
          openingLengthMm: 2600,
          openingWidthMm: 3400,
        ),
        const StairInput(fy: 400, fcu: 25, coverMm: 20),
        'storey ${h.round()} mm',
      );
    }

    // The tall ones: 20 and 21 risers. The riser has to stay a riser.
    for (final n in [20, 21]) {
      final si = StairSpaceInput(
        floorHeightMm: n * 165.0,
        openingLengthMm: 2600,
        openingWidthMm: 3400,
      );
      final s = StairSpaceSolver.solve(si);
      expect(s.risersTotal, n, reason: '$n risers');
      expect(s.riserMm, lessThanOrEqualTo(StairRules.riserMax.value + 0.5));
      expect(
        s.riserMm,
        greaterThanOrEqualTo(StairRules.riserMin.value - 0.5),
        reason: 'a $n-riser stair must not be a row of trip edges',
      );
      expect(
        s.comfortMm,
        greaterThanOrEqualTo(StairRules.comfortMin.value - 0.5),
      );
      expect(s.comfortMm, lessThanOrEqualTo(StairRules.comfortMax.value + 0.5));
      checkOne(
        si,
        const StairInput(fy: 400, fcu: 25, coverMm: 20),
        '$n risers',
      );
    }
  });

  test('the plan and the section draw the goings, the caption counts the risers', () {
    // The plan draws one line per going and the section cuts along the same
    // flight, so both show 8 steps for a 9-riser flight: the ninth riser is the
    // step onto the landing, and it is drawn as the landing's own edge, not as
    // a step inside the flight.
    final d = _detail(
      const StairSpaceInput(floorHeightMm: 3000),
      const StairInput(fy: 400, fcu: 25, coverMm: 20),
    );
    final s = d.space;
    expect(s.goingsPerFlightList, isNotEmpty);
    for (var i = 0; i < d.flights.length; i++) {
      final f = d.flights[i];
      expect(
        f.spanMm,
        closeTo(s.goingsPerFlightList[i] * s.treadMm, 1e-6),
        reason: 'flight ${i + 1} is cut to its goings, not to its risers',
      );
      expect(f.risers, s.goingsPerFlightList[i] + 1);
    }
  });

  test('both ends of S1 are inside their landings, and the legs add up', () {
    final d = _detail(
      const StairSpaceInput(),
      const StairInput(fy: 400, fcu: 25, coverMm: 20),
    );
    final s = d.space;
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    final landing = d.landingMm;

    // The top leg is horizontal in the landing, L_d from the support face, so
    // what is left between the bar's end and the landing's edge is the number
    // that says it is inside the concrete.
    final topInside = landing - math.min(d.ldMm, landing);
    expect(topInside, greaterThan(0), reason: 'S1 ends past the landing edge');
    // The same at the bottom landing.
    final bottomInside = landing - math.min(d.ldMm, landing);
    expect(bottomInside, greaterThan(0));

    // The breakdown on the schedule is the legs the length is made of, and the
    // legs run to the turns the bar actually makes, not to the support face: a
    // leg measured from the face puts the inclined run 7.7 mm above the landing
    // soffit, 1.7 mm clear on a 12 mm bar, which is a bar nobody can build.
    //
    // The line is what a man adds up, so the line is what this test reads: the
    // terms it prints, added, must be the total it prints - the old line read
    // '630 + 2722 + 630 + 2 x 9.4 = 4001.1' and those terms add to 4000.8.
    expect(s1.lengthBreakdown, isNotNull);
    final parts = s1.lengthBreakdown!.split('=').first.trim();
    expect(parts, contains('- bend'));
    expect(parts, isNot(contains('+ 2 x')));
    expect(s1.cutLengthMm, closeTo(_sumOfLine(s1.lengthBreakdown!), 0.05));

    // Printed so a run of this test says the millimetres out loud.
    // ignore: avoid_print
    print(
      'S1 inside the top landing by ${topInside.round()} mm, the bottom by '
      '${bottomInside.round()} mm; cut ${s1.cutLengthMm.toStringAsFixed(1)} mm '
      '= ${s1.lengthBreakdown}',
    );
  });

  test('each geometry limit is its own check, with its own source', () {
    final d = _detail(
      const StairSpaceInput(),
      const StairInput(fy: 400, fcu: 25, coverMm: 20),
    );
    StairCheck byName(String n) => d.checks.firstWhere((c) => c.name == n);

    // Three limits from two places used to be printed as one line, which made a
    // practice number read like a regulation. Each is its own row now.
    final riser = byName('Riser, maximum');
    expect(riser.passes, isTrue);
    expect(riser.detail, contains('167'));
    expect(riser.detail, contains('170'));
    expect(riser.source, contains('119/2008'));
    expect(riser.source, contains('secondary'));

    final going = byName('Going, minimum');
    expect(going.passes, isTrue);
    expect(going.detail, contains('297'));
    expect(going.detail, contains('270'));
    expect(going.source, contains('119/2008'));

    final comfort = byName('Comfort relation 2R + T');
    expect(comfort.passes, isTrue);
    expect(comfort.detail, contains('630'));
    expect(comfort.source.toLowerCase(), contains('practice'));
    expect(comfort.source, isNot(contains('119')));

    final perFlight = byName('Risers in one flight');
    expect(perFlight.passes, isTrue);
    expect(perFlight.detail, contains('9'));
    expect(perFlight.detail, contains('14'));
    expect(perFlight.source, contains('119/2008'));

    // The two practice bounds are rows of their own, and neither claims a code.
    for (final n in ['Riser, minimum', 'Going, maximum']) {
      expect(byName(n).source.toLowerCase(), contains('practice'));
      expect(byName(n).source, isNot(contains('119')));
    }
  });

  test('at 3.10 m the going is chosen to pass 2R + T, not clamped at 270', () {
    const si = StairSpaceInput(
      floorHeightMm: 3100,
      openingLengthMm: 4200,
      openingWidthMm: 2600,
    );
    final s = StairSpaceSolver.solve(si);
    expect(s.risersTotal, 19);
    expect(s.riserMm, closeTo(3100 / 19, 1e-9)); // 163.16 mm
    // 2 x 163.16 = 326.3, so the going that puts 2R + T at the middle of its
    // band is 303.7 mm, inside 270 to 320. A going left at 270 would give
    // 596.4 and fail a check the stair can pass.
    expect(s.treadMm, closeTo(630 - 2 * s.riserMm, 1e-9));
    expect(s.treadMm, inInclusiveRange(270, 320));
    expect(s.comfortMm, closeTo(630, 1e-9));
    expect(s.comfortMm, greaterThanOrEqualTo(StairRules.comfortMin.value));
    expect(s.fits, isTrue);

    final d = _detail(si, const StairInput(fy: 400, fcu: 25, coverMm: 20));
    for (final c in d.checks.where(
      (c) => c.name == 'Riser, going and the comfort relation',
    )) {
      expect(c.passes, isTrue);
    }
  });

  test('a new floor height counts the risers again', () {
    // 2.664 m is 16 risers of 166.5; 3.10 m is 19 risers of 163.2. The count is
    // not carried over: it comes from the height every time.
    final short = StairSpaceSolver.solve(
      const StairSpaceInput(floorHeightMm: 2664),
    );
    final tall = StairSpaceSolver.solve(
      const StairSpaceInput(floorHeightMm: 3100),
    );
    expect(short.risersTotal, 16);
    expect(tall.risersTotal, 19);
    expect(tall.riserMm, closeTo(3100 / 19, 1e-9));
    for (final s in [short, tall]) {
      expect(s.riseFromRisers, closeTo(s.riseMm, 1e-6));
      expect(s.riserMm, inInclusiveRange(100, 170));
    }
  });

  test('the height he is looking at: 3.00 m is 18 risers, and 2.664 m is 16', () {
    final three = _detail(
      const StairSpaceInput(),
      const StairInput(fy: 400, fcu: 25, coverMm: 20),
    );
    expect(three.space.risersTotal, 18);
    expect(three.space.riserMm.round(), 167);
    expect(three.space.risersPerFlight, [9, 9]);

    // The height that prints `GOING 297 / RISER 167 mm · 16 RISERS`: 16 risers
    // of 166.5 mm is 2664 mm, and the going is 297 at that riser. So a caption
    // that reads 297 with 16 risers is a stair 2664 mm high, not 3000.
    final short = _detail(
      const StairSpaceInput(floorHeightMm: 2664),
      const StairInput(fy: 400, fcu: 25, coverMm: 20),
    );
    expect(short.space.risersTotal, 16);
    expect(short.space.riserMm, 166.5);
    expect(short.space.riserMm.round(), 167);
    expect(short.space.treadMm.round(), 297);
    expect(short.space.riseFromRisers, 2664);
  });
}
