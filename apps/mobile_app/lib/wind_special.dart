// The special cases of 7-6-5 to 7-6-11, each behind its own input.
//
// Every one of them is a different coefficient from a different page, and each
// has one input that flips the answer and that no other case has:
//
//   a fence      grounded or lifted, 1.2 against 2.0 above d/h = 10
//   a chimney    its section shape, 2.0 against 0.7 at the same h/d
//   a vault      above a building or on the ground, suction against pressure
//   a canopy     the slope, and the load acts normal to the surface
//   a tower      the solidity ratio, read row by row and never a formula
//   a frame      the same d*sqrt(q) as the chimney, doing a different job
//
// None of them shares a coefficient with the ordinary building, and none of
// them is reached by a default: the case is named by the engineer, its inputs
// are null until entered, and a missing one is a refusal that says which.
//
// The reference area is part of the case and not an afterthought. A tower is
// designed on the area of its members, not on the outline it encloses, and a
// canopy's load is a force normal to its surface that has to be resolved into
// two components.

import 'dart:math' as math;

import 'wind_engine.dart';
import 'wind_gates.dart';
import 'wind_tables.dart';

/// One line of a special case's card: a label and the value beside it.
class WindLine {
  const WindLine(this.label, this.value, {this.source = '', this.note = ''});

  final String label;
  final String value;
  final String source;
  final String note;
}

/// What a special case produced: the coefficient, the force, the gates it
/// passed or failed, and the refusals that stop it.
class WindCaseResult {
  const WindCaseResult({
    required this.name,
    required this.lines,
    this.refusals = const [],
    this.gates = const [],
    this.cf,
    this.forceKn,
    this.areaM2,
    this.notes = const [],
  });

  /// The case as the screen names it.
  final String name;

  /// The card's rows, in the order they were computed.
  final List<WindLine> lines;

  final List<WindRefusal> refusals;
  final List<WindGate> gates;
  final TableReading? cf;
  final double? forceKn;
  final double? areaM2;
  final List<String> notes;

  bool get blocked => refusals.isNotEmpty;

  /// The gates that stopped the work, which is the list the screen shows in
  /// place of a number.
  List<WindGate> get stoppingGates => [
    for (final g in gates)
      if (g.stops) g,
  ];

  /// The gates that changed which column was read and let the work continue.
  List<WindGate> get selectingGates => [
    for (final g in gates)
      if (!g.stops && !g.passed) g,
  ];
}

// ---------------------------------------------------------------------------
// 7-6-5, p. 7-96: a fence or a billboard.
// ---------------------------------------------------------------------------

class WindFenceInputs {
  const WindFenceInputs({
    required this.lengthM,
    required this.heightM,
    required this.support,
  });

  /// The fence's length, d in the figure.
  final double? lengthM;

  /// The fence's height, h in the figure.
  final double? heightM;

  /// Grounded or lifted. There is no default: the difference is 67 percent
  /// above d/h = 10 and four percent at d/h = 1, so a wrong assumption is
  /// invisible on a short fence and 40 percent unsafe on a long one.
  final WindFenceSupport? support;
}

WindCaseResult fenceDesign({
  required double qKnm2,
  required WindExposure exposure,
  required WindFenceInputs i,
}) {
  const name = 'Fence or billboard, 7-6-5';
  final refusals = <WindRefusal>[];
  final lines = <WindLine>[];
  final gates = <WindGate>[];
  final notes = <String>[];

  if (i.support == null) {
    refusals.add(
      const WindRefusal(
        code: 'FENCE_SUPPORT_NOT_SET',
        what: 'whether the fence stands on the ground or is lifted on columns',
        why:
            'figure (7-7) prints two coefficients and they are not close: '
            'above d/h = 10, 1.20 standing on the ground against 2.00 lifted. '
            'At d/h = 1 the two are 1.10 and 1.15, so the wrong answer looks '
            'right on a short fence',
        clause: 'figure (7-7)',
        page: '7-96',
        effect: 'C_f, and the force on the fence',
      ),
    );
  }
  if (i.lengthM == null || i.heightM == null) {
    refusals.add(
      const WindRefusal(
        code: 'FENCE_DIMENSIONS_NOT_SET',
        what: 'the fence length and height',
        why:
            'the coefficient is read against d/h and the force on the area '
            'd times h',
        clause: 'figure (7-7)',
        page: '7-96',
        effect: 'C_f and the force',
      ),
    );
  }
  if (refusals.isNotEmpty) {
    return WindCaseResult(name: name, lines: lines, refusals: refusals);
  }

  final d = i.lengthM!;
  final h = i.heightM!;
  if (h <= 0) {
    return WindCaseResult(
      name: name,
      lines: lines,
      refusals: const [
        WindRefusal(
          code: 'FENCE_HEIGHT_ZERO',
          what: 'the fence height',
          why: 'a height of zero has no d/h and no area',
          effect: 'C_f and the force',
        ),
      ],
    );
  }
  final dOverH = d / h;
  final gate = fenceDhGate(dOverH);
  gates.add(gate);
  if (gate.stops) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: gate.code,
          what: gate.what,
          why: gate.why,
          clause: gate.clause,
          page: gate.page,
          effect: gate.effect,
        ),
      ],
    );
  }
  final cf = fenceCf(dOverH: dOverH, support: i.support!);
  if (cf == null) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: const [
        WindRefusal(
          code: 'FENCE_OUT_OF_TABLE',
          what: 'd/h',
          why: 'the figure prints 1, 10 and over 10 and nothing else',
          clause: 'figure (7-7)',
          page: '7-96',
          effect: 'C_f',
        ),
      ],
    );
  }
  final kReading = kAt(zM: h, exposure: exposure);
  if (kReading == null) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: 'K_ABOVE_TABLE',
          what: 'k at the fence height ${h.toStringAsFixed(2)} m',
          why: 'table (7-3) stops at 240 m',
          clause: '7-5-3',
          page: '7-88',
          effect: 'the force on the fence',
        ),
      ],
    );
  }
  final k = kReading.low;
  final area = d * h;
  final force = cf.low * k * qKnm2 * area;

  lines.add(WindLine('d/h', dOverH.toStringAsFixed(3), source: 'd over h'));
  lines.add(
    WindLine(
      'C_f',
      cf.text,
      source: cf.source,
      note: i.support == WindFenceSupport.grounded
          ? 'standing on the ground'
          : 'lifted on columns',
    ),
  );
  lines.add(
    WindLine(
      'k at ${h.toStringAsFixed(2)} m',
      k.toStringAsFixed(3),
      source: kReading.source,
    ),
  );
  lines.add(
    WindLine('q', qKnm2.toStringAsFixed(3), source: 'Eq. (7-4), p. 7-85'),
  );
  lines.add(
    WindLine(
      'A = d x h',
      '${area.toStringAsFixed(1)} m2',
      source: '${d.toStringAsFixed(2)} x ${h.toStringAsFixed(2)}',
    ),
  );
  lines.add(
    WindLine(
      'F = C_f k q A',
      '${force.toStringAsFixed(1)} kN',
      source: 'Eq. (7-3), p. 7-85',
    ),
  );
  notes.add(
    'Clause 7-6-5 says in words that this force is taken into account in the '
    'design of the foundations, p. 7-96. A foundation designed on vertical '
    'load alone has not carried it.',
  );
  notes.add(
    'The coefficient is the whole force, not a pressure to spread over a face: '
    'a fence has two faces and the figure already gives the force on it.',
  );
  return WindCaseResult(
    name: name,
    lines: lines,
    gates: gates,
    cf: cf,
    forceKn: force,
    areaM2: area,
    notes: notes,
  );
}

// ---------------------------------------------------------------------------
// 7-6-6, pp. 7-97 and 7-98: a chimney, a minaret or a cylindrical structure.
// ---------------------------------------------------------------------------

class WindChimneyInputs {
  const WindChimneyInputs({
    required this.shape,
    required this.diameterM,
    required this.heightM,
    required this.state,
    this.protrusionDepthM,
    this.wind,
    this.phiDeg,
  });

  final WindChimneyShape? shape;

  /// The diameter, or the smaller side of the plan, d in the tables.
  final double? diameterM;

  final double? heightM;

  /// Working, closed or a minaret: +0.10 against -0.80 is an overturn of sign.
  final WindChimneyState? state;

  /// The depth of the projections, d' in the table. It is a length and the
  /// ratio is formed from it: a word like "smooth" cannot reach 0.02 or 0.08,
  /// and the two are 29 percent apart.
  final double? protrusionDepthM;

  /// Square only: wind square to a face or along the diagonal.
  final WindChimneyWind? wind;

  /// The angle round the perimeter for table (7-7). Null reads the worst of the
  /// printed angles and says so.
  final double? phiDeg;
}

WindCaseResult chimneyDesign({
  required double qKnm2,
  required WindExposure exposure,
  required WindChimneyInputs i,
}) {
  const name = 'Chimney, 7-6-6';
  final refusals = <WindRefusal>[];
  final lines = <WindLine>[];
  final gates = <WindGate>[];

  if (i.shape == null) {
    refusals.add(
      const WindRefusal(
        code: 'CHIMNEY_SHAPE_NOT_SET',
        what: 'the shape of the section',
        why:
            'table (7-6) changes C_f by 2.86 times with the shape: at h/d = 25 '
            'a square section reads 2.00 and a smooth circular one 0.70, at the '
            'same height and the same diameter',
        clause: 'table (7-6)',
        page: '7-97',
        effect: 'C_f, and the force',
      ),
    );
  }
  if (i.shape == WindChimneyShape.squarePerpendicular ||
      i.shape == WindChimneyShape.squareDiagonal) {
    if (i.wind == null) {
      refusals.add(
        const WindRefusal(
          code: 'CHIMNEY_WIND_NOT_SET',
          what: 'the wind against a square section',
          why:
              'table (7-6) prints two rows for a square section, one with the '
              'wind square to a face and one along the diagonal, 2.00 against '
              '1.50 at h/d = 25',
          clause: 'table (7-6)',
          page: '7-97',
          effect: 'C_f',
        ),
      );
    }
  }
  if (i.diameterM == null || i.heightM == null) {
    refusals.add(
      const WindRefusal(
        code: 'CHIMNEY_DIMENSIONS_NOT_SET',
        what: 'the diameter and the height',
        why: 'both tables are read against h/d, and d also enters d sqrt(q)',
        clause: 'table (7-6)',
        page: '7-97',
        effect: 'C_f, C_e and the force',
      ),
    );
  }
  if (i.state == null) {
    refusals.add(
      const WindRefusal(
        code: 'CHIMNEY_STATE_NOT_SET',
        what: 'whether the chimney is working, closed, or a minaret',
        why:
            'the internal coefficient is +0.10 working and -0.80 closed, which '
            'is nine times the magnitude and the opposite sign; a minaret is '
            '+/- 0.30 and is computed both ways',
        clause: '7-6-6',
        page: '7-98',
        effect: 'the internal pressure and the net round the perimeter',
      ),
    );
  }
  if (i.shape == WindChimneyShape.circular && i.protrusionDepthM == null) {
    refusals.add(
      const WindRefusal(
        code: 'CHIMNEY_ROUGHNESS_NOT_SET',
        what: 'the depth of the projections, d-prime',
        why:
            'table (7-6) gives the circular column by the ratio d-prime over d '
            'at 0.00, 0.02 and 0.08, and the three are 71 percent apart at '
            'h/d = 25. A word like smooth or rough cannot reach them; the '
            'depth and the diameter can',
        clause: 'table (7-6)',
        page: '7-97',
        effect: 'C_f for a circular section',
      ),
    );
  }
  if (refusals.isNotEmpty) {
    return WindCaseResult(name: name, lines: lines, refusals: refusals);
  }

  final d = i.diameterM!;
  final h = i.heightM!;
  if (d <= 0 || h <= 0) {
    return WindCaseResult(
      name: name,
      lines: lines,
      refusals: const [
        WindRefusal(
          code: 'CHIMNEY_DIMENSIONS_ZERO',
          what: 'the diameter or the height',
          why: 'h/d and d sqrt(q) need both above zero',
          effect: 'every coefficient',
        ),
      ],
    );
  }
  final hd = h / d;

  // The three gates, in the order the tables are read.
  final hdGate = chimneyHdGate(hd);
  gates.add(hdGate);
  final dq = DSqrtQCheck.of(dM: d, qKnm2: qKnm2);
  final validity = dq.validityGate();
  gates.add(validity);
  final integrity = integrityGate();
  gates.add(integrity);

  final stopping = <WindGate>[
    for (final g in gates)
      if (g.stops) g,
  ];
  if (stopping.isNotEmpty) {
    for (final g in stopping) {
      refusals.add(
        WindRefusal(
          code: g.code,
          what: g.what,
          why: g.why,
          clause: g.clause,
          page: g.page,
          effect: g.effect,
        ),
      );
    }
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: refusals,
    );
  }

  final ratio = i.shape == WindChimneyShape.circular
      ? i.protrusionDepthM! / d
      : 0.0;
  final cf = chimneyCf(shape: i.shape!, hd: hd, roughnessRatio: ratio);
  if (cf == null) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: const [
        WindRefusal(
          code: 'CHIMNEY_OUT_OF_TABLE',
          what: 'h/d',
          why: 'the tables print 1, 7 and 25 and stop',
          clause: 'table (7-6)',
          page: '7-97',
          effect: 'C_f',
        ),
      ],
    );
  }

  final kReading = kAt(zM: h, exposure: exposure);
  if (kReading == null) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: 'K_ABOVE_TABLE',
          what: 'k at ${h.toStringAsFixed(2)} m',
          why: 'table (7-3) stops at 240 m',
          clause: '7-5-3',
          page: '7-88',
          effect: 'the force',
        ),
      ],
    );
  }
  final k = kReading.low;
  final area = d * h;
  final force = cf.low * k * qKnm2 * area;

  // The perimeter: the angle asked for, or the worst the table prints.
  final phi = i.phiDeg ?? 90.0;
  final ceReading = chimneyPerimeterCe(phiDeg: phi, hd: hd);
  final ci = i.state!;

  lines.add(WindLine('h/d', hd.toStringAsFixed(3), source: 'h over d'));
  if (i.shape == WindChimneyShape.circular) {
    lines.add(
      WindLine(
        "d'/d",
        ratio.toStringAsFixed(4),
        source:
            "d' = ${i.protrusionDepthM!.toStringAsFixed(3)} m over "
            'd = ${d.toStringAsFixed(3)} m',
      ),
    );
  }
  lines.add(WindLine('C_f', cf.text, source: cf.source));
  lines.add(
    WindLine(
      'd sqrt(q)',
      dq.product.toStringAsFixed(4),
      source:
          'against 1/6 = ${DSqrtQCheck.limit.toStringAsFixed(4)}, '
          '${dq.overLimit ? 'over the limit' : 'not over the limit'}',
    ),
  );
  lines.add(
    WindLine(
      'k at ${h.toStringAsFixed(2)} m',
      k.toStringAsFixed(3),
      source: kReading.source,
    ),
  );
  lines.add(
    WindLine(
      'A = d x h',
      '${area.toStringAsFixed(1)} m2',
      source: '${d.toStringAsFixed(2)} x ${h.toStringAsFixed(2)}',
    ),
  );
  lines.add(
    WindLine(
      'F = C_f k q A',
      '${force.toStringAsFixed(1)} kN',
      source: 'Eq. (7-3), p. 7-85',
    ),
  );
  if (ceReading != null) {
    lines.add(
      WindLine(
        'C_e at phi = ${phi.toStringAsFixed(0)} degrees',
        ceReading.text,
        source: ceReading.source,
      ),
    );
  }
  lines.add(
    WindLine(
      'C_i',
      ci.hasBothSigns
          ? '${ci.ciLow.toStringAsFixed(2)} and ${ci.ciHigh.toStringAsFixed(2)}'
          : ci.ciLow.toStringAsFixed(2),
      source: '7-6-6, p. 7-98: ${ci.label}',
      note: ci.hasBothSigns
          ? 'both signs are computed and the design takes the worse'
          : '',
    ),
  );
  if (ceReading != null) {
    for (final c in [ci.ciLow, if (ci.hasBothSigns) ci.ciHigh]) {
      final net = netOnSurface(ce: ceReading.low, ci: c, k: k, q: qKnm2);
      lines.add(
        WindLine(
          'net at phi = ${phi.toStringAsFixed(0)}, C_i = ${c.toStringAsFixed(2)}',
          '${net.toStringAsFixed(3)} kN/m2',
          source: 'Eq. (7-1), (7-2) and the sign rule of p. 7-84',
          note: net >= 0 ? 'into the surface' : 'away from the surface',
        ),
      );
    }
  }
  final notes = <String>[
    'The perimeter table gives C_e round the circumference, so one angle is '
        'one point on it. The worst the table prints is -2.60 at 90 degrees for '
        'h/d = 25, which is the hardest suction anywhere in the chapter.',
    if (i.phiDeg == null)
      'No angle was entered, so the page reads the worst printed angle, 90 '
          'degrees, and says so rather than averaging the circumference.',
    'A chimney designed closed and then used working changes C_i from -0.80 to '
        '+0.10: both states are designed if the chimney will ever work.',
  ];
  return WindCaseResult(
    name: name,
    lines: lines,
    gates: gates,
    cf: cf,
    forceKn: force,
    areaM2: area,
    notes: notes,
  );
}

// ---------------------------------------------------------------------------
// 7-6-7 and 7-6-8, pp. 7-99 and 7-100: a vaulted roof and a dome.
//
// One table, and the input that decides its sign. At a rise over span of 0.1
// the arch reads -0.90 above a building and +0.15 standing on the ground; at
// 0.2 and 0.3 it is still opposite in sign. An app that cannot tell the two
// apart flips the sign of the whole roof load, and a roof designed for suction
// where it takes pressure is a roof that lifts.
//
// Two rows print a range rather than a number, and the range is carried: the
// card shows both ends and the design is checked against the worse one.
// ---------------------------------------------------------------------------

class WindVaultInputs {
  const WindVaultInputs({
    required this.riseM,
    required this.spanM,
    required this.position,
  });

  final double? riseM;
  final double? spanM;
  final WindVaultPosition? position;
}

WindCaseResult vaultDesign({
  required double qKnm2,
  required WindExposure exposure,
  required WindVaultInputs i,
  required double heightM,
}) {
  const name = 'Vaulted roof, 7-6-7';
  final refusals = <WindRefusal>[];
  final lines = <WindLine>[];
  final gates = <WindGate>[];
  final notes = <String>[];

  if (i.position == null) {
    refusals.add(
      const WindRefusal(
        code: 'VAULT_POSITION_NOT_SET',
        what: 'whether the vault is above a building or standing on the ground',
        why:
            'column (a) of table (7-8) is -0.90 above a building and +0.15 on '
            'the ground at the same rise over span, and it stays opposite in '
            'sign up to 0.3. The two are not a small correction: they are '
            'suction and pressure on the same arch',
        clause: 'table (7-8)',
        page: '7-99',
        effect: 'C_e on the arch, and the sign of the roof load',
      ),
    );
  }
  if (i.riseM == null || i.spanM == null) {
    refusals.add(
      const WindRefusal(
        code: 'VAULT_DIMENSIONS_NOT_SET',
        what: 'the rise and the span',
        why: 'table (7-8) is read against the rise over the span',
        clause: 'table (7-8)',
        page: '7-99',
        effect: 'C_e',
      ),
    );
  }
  if (refusals.isNotEmpty) {
    return WindCaseResult(name: name, lines: lines, refusals: refusals);
  }
  final span = i.spanM!;
  if (span <= 0) {
    return WindCaseResult(
      name: name,
      lines: lines,
      refusals: const [
        WindRefusal(
          code: 'VAULT_SPAN_ZERO',
          what: 'the span',
          why: 'a span of zero has no rise over span',
          effect: 'C_e',
        ),
      ],
    );
  }
  final ratio = i.riseM! / span;
  final gate = vaultRatioGate(ratio);
  gates.add(gate);
  if (gate.stops) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: gate.code,
          what: gate.what,
          why: gate.why,
          clause: gate.clause,
          page: gate.page,
          effect: gate.effect,
        ),
      ],
    );
  }
  final kReading = kAt(zM: heightM, exposure: exposure);
  if (kReading == null) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: 'K_ABOVE_TABLE',
          what: 'k at ${heightM.toStringAsFixed(2)} m',
          why: 'table (7-3) stops at 240 m',
          clause: '7-5-3',
          page: '7-88',
          effect: 'the pressure on the roof',
        ),
      ],
    );
  }
  final k = kReading.low;
  final position = i.position!;
  final a = vaultCe(
    ratio: ratio,
    position: position,
    column: WindVaultColumn.a,
  );
  final b = vaultCe(
    ratio: ratio,
    position: position,
    column: WindVaultColumn.b,
  );
  final c = vaultCe(
    ratio: ratio,
    position: position,
    column: WindVaultColumn.c,
  );
  final other = vaultCe(
    ratio: ratio,
    position: position == WindVaultPosition.aboveBuilding
        ? WindVaultPosition.onGround
        : WindVaultPosition.aboveBuilding,
    column: WindVaultColumn.a,
  );

  lines.add(
    WindLine(
      'rise/span',
      ratio.toStringAsFixed(3),
      source: '${i.riseM} over $span',
    ),
  );
  for (final entry in {
    'C_e, column (a), the arch': a,
    'C_e, column (b)': b,
    'C_e, column (c)': c,
  }.entries) {
    final r = entry.value;
    if (r == null) continue;
    lines.add(
      WindLine(
        entry.key,
        r.text,
        source: r.source,
        note: r.isRange
            ? 'the page prints a range here, not a number: both ends are '
                  'carried and the design is checked against the worse end '
                  '(${r.worst.toStringAsFixed(2)})'
            : r.note,
      ),
    );
  }
  for (final entry in {
    'net, column (a)': a,
    'net, column (b)': b,
    'net, column (c)': c,
  }.entries) {
    final r = entry.value;
    if (r == null) continue;
    final net = r.worst * k * qKnm2;
    lines.add(
      WindLine(
        entry.key,
        '${net.toStringAsFixed(3)} kN/m2',
        source: 'C_e k q, the outside only; the inside is added by 7-1-3',
        note: net >= 0 ? 'pressure, into the surface' : 'suction, away from it',
      ),
    );
  }
  if (other != null && a != null && (other.low * a.low < 0)) {
    notes.add(
      'The same arch in the other position reads ${other.text} where this one '
      'reads ${a.text}: the sign of the roof load turns over with the position '
      'and not with the shape. At a rise over span of ${ratio.toStringAsFixed(2)} '
      'the two are opposite, and the position entered here is '
      '${position == WindVaultPosition.aboveBuilding ? 'above a building' : 'on the ground'}.',
    );
  }
  notes.add(
    'Column (c) is -0.50 on every printed row, and column (b) does not change '
    'with the position. Only column (a) turns over.',
  );
  return WindCaseResult(name: name, lines: lines, gates: gates, notes: notes);
}

/// Which part of a dome a surface is. The dome reads the same table as the
/// vault, and this decides which column.
class WindDomeInputs {
  const WindDomeInputs({
    required this.riseM,
    required this.spanM,
    required this.position,
    required this.zone,
  });

  final double? riseM;
  final double? spanM;
  final WindVaultPosition? position;
  final WindDomeZone? zone;
}

WindCaseResult domeDesign({
  required double qKnm2,
  required WindExposure exposure,
  required WindDomeInputs i,
  required double heightM,
}) {
  const name = 'Dome, 7-6-8';
  if (i.zone == null) {
    return const WindCaseResult(
      name: name,
      lines: [],
      refusals: [
        WindRefusal(
          code: 'DOME_ZONE_NOT_SET',
          what: 'which part of the dome the surface is',
          why:
              'the dome reads table (7-8) and its distribution rule sends the '
              'upper half and the lower side quarters to column (b), the lower '
              'front to (a) and the lower back to (c)',
          clause: '7-6-8',
          page: '7-100',
          effect: 'which column of the table is read',
        ),
      ],
    );
  }
  final column = domeColumn(i.zone!);
  final base = vaultDesign(
    qKnm2: qKnm2,
    exposure: exposure,
    i: WindVaultInputs(riseM: i.riseM, spanM: i.spanM, position: i.position),
    heightM: heightM,
  );
  if (base.blocked) {
    return WindCaseResult(
      name: name,
      lines: base.lines,
      refusals: base.refusals,
      gates: base.gates,
    );
  }
  final lines = <WindLine>[
    WindLine('column read', switch (column) {
      WindVaultColumn.a => '(a)',
      WindVaultColumn.b => '(b)',
      WindVaultColumn.c => '(c)',
    }, source: 'the distribution rule of 7-6-8, p. 7-100'),
    ...base.lines,
  ];
  return WindCaseResult(
    name: name,
    lines: lines,
    gates: base.gates,
    notes: [
      ...base.notes,
      'A dome is the same table as a vault with a rule for where each zone '
          'sits: the upper half and the lower side quarters read (b), the lower '
          'front (a) and the lower back (c).',
    ],
  );
}

// ---------------------------------------------------------------------------
// 7-6-9, p. 7-101: a canopy.
//
// The coefficient is printed with both signs, so the load is a suction and a
// pressure and the design takes the worse. The force acts normal to the
// surface, so it is resolved into a horizontal and a vertical component rather
// than applied as a pressure on the plan.
//
// Where the canopy stands is still an input: a canopy over a building and the
// same canopy on the ground are two different structures for the load path,
// and the page prints no position rule, so the app asks rather than assumes.
// ---------------------------------------------------------------------------

enum WindCanopyPosition { aboveBuilding, onGround }

class WindCanopyInputs {
  const WindCanopyInputs({
    required this.slopeDeg,
    required this.widthM,
    required this.depthM,
    required this.position,
  });

  final double? slopeDeg;

  /// The canopy's width across the wind.
  final double? widthM;

  /// The canopy's depth along the wind, d in the table.
  final double? depthM;

  final WindCanopyPosition? position;
}

WindCaseResult canopyDesign({
  required double qKnm2,
  required WindExposure exposure,
  required WindCanopyInputs i,
  required double heightM,
}) {
  const name = 'Canopy, 7-6-9';
  final refusals = <WindRefusal>[];
  final lines = <WindLine>[];
  final gates = <WindGate>[];

  if (i.position == null) {
    refusals.add(
      const WindRefusal(
        code: 'CANOPY_POSITION_NOT_SET',
        what: 'whether the canopy is over a building or on the ground',
        why:
            'table (7-9) prints the coefficient with both signs and no '
            'position rule, so the position is the engineer\'s answer and not '
            'the table\'s: a canopy over a roof and the same canopy on the '
            'ground are two different structures for the load path',
        clause: 'table (7-9)',
        page: '7-101',
        effect: 'the load path, and whether the surface below shelters it',
      ),
    );
  }
  if (i.slopeDeg == null || i.widthM == null || i.depthM == null) {
    refusals.add(
      const WindRefusal(
        code: 'CANOPY_DIMENSIONS_NOT_SET',
        what: 'the slope, the width and the depth',
        why:
            'the coefficient is read against the slope and the force on the '
            'surface area, resolved along the slope',
        clause: 'table (7-9)',
        page: '7-101',
        effect: 'C_f and the force',
      ),
    );
  }
  if (refusals.isNotEmpty) {
    return WindCaseResult(name: name, lines: lines, refusals: refusals);
  }
  final slope = i.slopeDeg!;
  final gate = canopySlopeGate(slope);
  gates.add(gate);
  if (gate.stops) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: gate.code,
          what: gate.what,
          why: gate.why,
          clause: gate.clause,
          page: gate.page,
          effect: gate.effect,
        ),
      ],
    );
  }
  final cf = canopyCf(slopeDeg: slope);
  final aOverD = canopyAOverD(slopeDeg: slope);
  final kReading = kAt(zM: heightM, exposure: exposure);
  if (cf == null || aOverD == null || kReading == null) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: kReading == null ? 'K_ABOVE_TABLE' : 'CANOPY_OUT_OF_TABLE',
          what: kReading == null
              ? 'k at ${heightM.toStringAsFixed(2)} m'
              : 'the canopy slope',
          why: kReading == null
              ? 'table (7-3) stops at 240 m'
              : 'table (7-9) stops at 30 degrees',
          effect: 'the force on the canopy',
        ),
      ],
    );
  }
  final k = kReading.low;
  final area = i.widthM! * i.depthM!;
  final rad = slope * math.pi / 180;
  final normal = cf.low * k * qKnm2 * area;
  final vertical = normal * math.cos(rad);
  final horizontal = normal * math.sin(rad);
  final aOverDValue = aOverD.low;

  lines.add(
    WindLine('slope', '${slope.toStringAsFixed(1)} degrees', source: ''),
  );
  lines.add(
    WindLine(
      'C_f',
      '${cf.text}, taken as suction and as pressure',
      source: cf.source,
      note:
          'the table prints the coefficient with both signs; both are '
          'computed and the design takes the worse',
    ),
  );
  lines.add(
    WindLine('a/d', aOverDValue.toStringAsFixed(2), source: aOverD.source),
  );
  lines.add(
    WindLine(
      'resultant position',
      '${(aOverDValue * i.depthM!).toStringAsFixed(2)} m from the edge',
      source: 'a/d x d, a quarter of the depth in from each edge',
    ),
  );
  lines.add(
    WindLine(
      'k at ${heightM.toStringAsFixed(2)} m',
      k.toStringAsFixed(3),
      source: kReading.source,
    ),
  );
  lines.add(
    WindLine('A', '${area.toStringAsFixed(1)} m2', source: 'width x depth'),
  );
  lines.add(
    WindLine(
      'F normal to the surface',
      '${normal.toStringAsFixed(1)} kN',
      source: 'C_f k q A, Eq. (7-3)',
    ),
  );
  lines.add(
    WindLine(
      'components',
      '${vertical.toStringAsFixed(1)} kN vertical, '
          '${horizontal.toStringAsFixed(1)} kN horizontal',
      source: 'F cos(slope) and F sin(slope)',
      note:
          'the force is normal to the surface, so it is resolved before it '
          'is applied to anything',
    ),
  );
  return WindCaseResult(
    name: name,
    lines: lines,
    gates: gates,
    cf: cf,
    forceKn: normal,
    areaM2: area,
    notes: [
      'Clause 7-6-9 says to take the forces together or each on its own in '
          'the direction that matters most: both signs are computed here, and the '
          'worse governs.',
    ],
  );
}

// ---------------------------------------------------------------------------
// 7-6-10, pp. 7-102 and 7-103: a lattice tower.
//
// The reference area is the area of the members, not the outline the tower
// encloses. A tower designed on its outline carries several times the load it
// has, and the mistake is invisible because the coefficient is right.
// ---------------------------------------------------------------------------

class WindTowerInputs {
  const WindTowerInputs({
    required this.e,
    required this.shape,
    required this.memberAreaM2,
    required this.heightM,
    this.enclosedAreaM2,
    this.alongDiagonal = false,
  });

  /// The solidity ratio: the member area over the area the tower encloses.
  final double? e;

  final WindTowerShape? shape;

  /// The area of the members, which is the reference area of the table.
  final double? memberAreaM2;

  final double? heightM;

  /// The area the tower encloses, when it is known. It is here to be compared
  /// with the member area, never to be used as the reference area.
  final double? enclosedAreaM2;

  /// A square tower also reads the diagonal direction, with the factor
  /// min(1 + 0.75 e, 1.20).
  final bool alongDiagonal;
}

WindCaseResult towerDesign({
  required double qKnm2,
  required WindExposure exposure,
  required WindTowerInputs i,
}) {
  const name = 'Lattice tower, 7-6-10';
  final refusals = <WindRefusal>[];
  final lines = <WindLine>[];
  final gates = <WindGate>[];

  if (i.shape == null) {
    refusals.add(
      const WindRefusal(
        code: 'TOWER_SHAPE_NOT_SET',
        what: 'the shape of the tower and its members',
        why:
            'table (7-10) prints four columns: square or triangular, flat '
            'members or rounded, and at e = 0 they read 4.00, 2.40, 3.60 and '
            '2.00',
        clause: 'table (7-10)',
        page: '7-102',
        effect: 'C_f',
      ),
    );
  }
  if (i.e == null) {
    refusals.add(
      const WindRefusal(
        code: 'TOWER_E_NOT_SET',
        what: 'the solidity ratio e',
        why:
            'table (7-10) is read against e, the member area over the '
            'enclosed area',
        clause: 'table (7-10)',
        page: '7-102',
        effect: 'C_f',
      ),
    );
  }
  if (i.memberAreaM2 == null || i.heightM == null) {
    refusals.add(
      const WindRefusal(
        code: 'TOWER_AREA_NOT_SET',
        what: 'the area of the members and the height',
        why:
            'the reference area of this table is the area of the members, not '
            'the area the tower encloses. The force is C_f k q A on that area',
        clause: '7-6-10',
        page: '7-102',
        effect: 'the force on the tower',
      ),
    );
  }
  if (refusals.isNotEmpty) {
    return WindCaseResult(name: name, lines: lines, refusals: refusals);
  }
  final enclosed = i.enclosedAreaM2;
  if (enclosed != null &&
      (enclosed - i.memberAreaM2!).abs() <= 0.01 * enclosed) {
    return WindCaseResult(
      name: name,
      lines: lines,
      refusals: const [
        WindRefusal(
          code: 'TOWER_AREA_IS_ENCLOSED',
          what: 'the reference area',
          why:
              'the member area entered equals the enclosed area, so the '
              'outline is about to be used as the reference. Table (7-10) is '
              'read on the area of the members, and the outline is several '
              'times that',
          clause: '7-6-10',
          page: '7-102',
          effect: 'the force on the tower',
        ),
      ],
    );
  }
  final e = i.e!;
  final eGate = towerEGate(e);
  gates.add(eGate);
  final integrity = integrityGate();
  gates.add(integrity);
  final stopping = [
    for (final g in gates)
      if (g.stops) g,
  ];
  if (stopping.isNotEmpty) {
    for (final g in stopping) {
      refusals.add(
        WindRefusal(
          code: g.code,
          what: g.what,
          why: g.why,
          clause: g.clause,
          page: g.page,
          effect: g.effect,
        ),
      );
    }
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: refusals,
    );
  }
  final cf = towerCf(shape: i.shape!, e: e);
  final kReading = kAt(zM: i.heightM!, exposure: exposure);
  if (cf == null || kReading == null) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: kReading == null ? 'K_ABOVE_TABLE' : 'TOWER_OUT_OF_TABLE',
          what: kReading == null ? 'k at the tower height' : 'e',
          why: kReading == null
              ? 'table (7-3) stops at 240 m'
              : 'table (7-10) prints e at 0.0 to 1.0 in steps of 0.1 and reads '
                    'a row, not a curve',
          effect: 'C_f',
        ),
      ],
    );
  }
  final k = kReading.low;
  final diagonal =
      (i.shape == WindTowerShape.squareFlat ||
          i.shape == WindTowerShape.squareRounded) &&
      i.alongDiagonal;
  final factor = diagonal ? towerDiagonalFactor(e) : 1.0;
  final cfValue = cf.low * factor;
  final area = i.memberAreaM2!;
  final force = cfValue * k * qKnm2 * area;

  lines.add(WindLine('e', e.toStringAsFixed(3), source: 'the solidity ratio'));
  lines.add(WindLine('C_f', cf.text, source: cf.source));
  if (diagonal) {
    lines.add(
      WindLine(
        'diagonal factor',
        factor.toStringAsFixed(3),
        source: 'min(1 + 0.75 e, 1.20), 7-6-10',
        note:
            'a square tower also reads the diagonal direction, and the factor '
            'is capped at 1.20',
      ),
    );
  }
  lines.add(
    WindLine(
      'C_f used',
      cfValue.toStringAsFixed(3),
      source: diagonal
          ? 'C_f x the diagonal factor'
          : 'C_f, the wind square to a face',
    ),
  );
  lines.add(WindLine('k', k.toStringAsFixed(3), source: kReading.source));
  lines.add(
    WindLine(
      'A, the members',
      '${area.toStringAsFixed(1)} m2',
      source: 'the area of the members, not the enclosed area',
    ),
  );
  lines.add(
    WindLine(
      'F = C_f k q A',
      '${force.toStringAsFixed(1)} kN',
      source: 'Eq. (7-3), p. 7-85',
    ),
  );
  return WindCaseResult(
    name: name,
    lines: lines,
    gates: gates,
    cf: cf,
    forceKn: force,
    areaM2: area,
    notes: [
      'A lattice tower always takes C_s = 1.00: annex 7-A case 2, whatever its '
          'height.',
    ],
  );
}

// ---------------------------------------------------------------------------
// 7-6-11, p. 7-103: a lattice frame.
//
// The same d*sqrt(q) as the chimney and the opposite job: here it selects a
// column and the design carries on with lower values. The rows jump from
// e = 0.50 to 0.70, and a ratio between them is refused rather than invented.
// ---------------------------------------------------------------------------

class WindFrameInputs {
  const WindFrameInputs({
    required this.e,
    required this.shape,
    required this.depthM,
    required this.memberAreaM2,
    required this.heightM,
  });

  final double? e;
  final WindFrameShape? shape;

  /// The depth the wind sees, d in the condition.
  final double? depthM;

  final double? memberAreaM2;
  final double? heightM;
}

WindCaseResult frameDesign({
  required double qKnm2,
  required WindExposure exposure,
  required WindFrameInputs i,
}) {
  const name = 'Lattice frame, 7-6-11';
  final refusals = <WindRefusal>[];
  final lines = <WindLine>[];
  final gates = <WindGate>[];

  if (i.e == null || i.shape == null) {
    refusals.add(
      const WindRefusal(
        code: 'FRAME_INPUTS_NOT_SET',
        what: 'the solidity ratio and the shape',
        why:
            'table (7-11) prints a flat column and two circular ones, and the '
            'circular pair is chosen by d sqrt(q)',
        clause: 'table (7-11)',
        page: '7-103',
        effect: 'C_f',
      ),
    );
  }
  if (i.depthM == null || i.memberAreaM2 == null || i.heightM == null) {
    refusals.add(
      const WindRefusal(
        code: 'FRAME_DIMENSIONS_NOT_SET',
        what: 'the depth, the member area and the height',
        why:
            'the depth enters d sqrt(q), the member area is the reference '
            'area, and the height sets k',
        clause: '7-6-11',
        page: '7-103',
        effect: 'C_f and the force',
      ),
    );
  }
  if (refusals.isNotEmpty) {
    return WindCaseResult(name: name, lines: lines, refusals: refusals);
  }
  final e = i.e!;
  final eGate = frameEGate(e);
  gates.add(eGate);
  final integrity = integrityGate();
  gates.add(integrity);
  final dq = DSqrtQCheck.of(dM: i.depthM!, qKnm2: qKnm2);
  final selector = dq.columnSelector();
  gates.add(selector);

  final stopping = [
    for (final g in gates)
      if (g.stops) g,
  ];
  if (stopping.isNotEmpty) {
    for (final g in stopping) {
      refusals.add(
        WindRefusal(
          code: g.code,
          what: g.what,
          why: g.why,
          clause: g.clause,
          page: g.page,
          effect: g.effect,
        ),
      );
    }
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: refusals,
    );
  }

  final cf = frameCf(shape: i.shape!, e: e, dSqrtQOverLimit: dq.overLimit);
  final kReading = kAt(zM: i.heightM!, exposure: exposure);
  if (cf == null || kReading == null) {
    return WindCaseResult(
      name: name,
      lines: lines,
      gates: gates,
      refusals: [
        WindRefusal(
          code: kReading == null ? 'K_ABOVE_TABLE' : 'FRAME_OUT_OF_TABLE',
          what: kReading == null ? 'k at the frame height' : 'e',
          why: kReading == null
              ? 'table (7-3) stops at 240 m'
              : 'table (7-11) prints no row at e = 0.60',
          effect: 'C_f',
        ),
      ],
    );
  }
  final k = kReading.low;
  final area = i.memberAreaM2!;
  final force = cf.low * k * qKnm2 * area;

  lines.add(WindLine('e', e.toStringAsFixed(3), source: 'the solidity ratio'));
  lines.add(
    WindLine(
      'd sqrt(q)',
      dq.product.toStringAsFixed(4),
      source:
          'against 1/6, which selects the column and does not stop the '
          'work',
    ),
  );
  lines.add(WindLine('C_f', cf.text, source: cf.source));
  lines.add(WindLine('k', k.toStringAsFixed(3), source: kReading.source));
  lines.add(
    WindLine(
      'A, the members',
      '${area.toStringAsFixed(1)} m2',
      source: 'the reference area',
    ),
  );
  lines.add(
    WindLine(
      'F = C_f k q A',
      '${force.toStringAsFixed(1)} kN',
      source: 'Eq. (7-3), p. 7-85',
    ),
  );
  return WindCaseResult(
    name: name,
    lines: lines,
    gates: gates,
    cf: cf,
    forceKn: force,
    areaM2: area,
    notes: [
      dq.overLimit
          ? 'd sqrt(q) is over 1/6, so the upper circular column was read.'
          : 'd sqrt(q) is not over 1/6, so the lower circular column was read: '
                'its values are up to 33 percent under the upper one. The work '
                'continues, which is what table (7-11) asks for and the '
                'chimney table does not.',
    ],
  );
}
