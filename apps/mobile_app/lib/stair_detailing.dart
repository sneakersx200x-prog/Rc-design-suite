// The steel a stair flight is actually built with, and the checks that say it
// can be built.
//
// He asked for the cranks: «حديد السلم فيه مقصات و ليه طريقه تسليح». A stair's
// main bars are not a straight bar cut to the inclined length. They lie in the
// bottom landing, bend up the slope at the kink, run the flight, and bend flat
// again into the top landing: two cranks per bar, and the bar's cut length is
// the three legs plus the two bends.
//
// Two rules govern the cranks and neither is a stair clause, because the 2025
// print has none:
//
//   Anchorage — a tension bar develops its force over Ld, Eq [4-66] on printed
//   4-50 with the minimum of item ج on 4-51, which development_length.dart
//   already computes for the beams, the slabs and the footings. The stair uses
//   the same function, not a copy of it.
//
//   Bend — the bar is bent, not kinked: the internal bend diameter is 4φ and
//   the bend must fit inside the waist with the cover kept. That is detailing
//   practice; the app prints it as practice.
//
// The hogging steel over a support is at the TOP of the slab, because the
// moment over a support is negative. The workbook's own row, which reads a
// third of the midspan steel "over the supports", is a continuation rule for
// the bottom bars and is kept here under its own name; the steel that resists
// the support moment is a separate mark, at the top, and the two are never
// added into one number.

import 'dart:math' as math;

import 'beam_engine.dart';
import 'development_length.dart';
import 'stair_engine.dart';
import 'stair_space.dart';
import 'l10n.dart';

/// One bar mark: what is cut, how many, and where it sits.
class StairBarMark {
  const StairBarMark({
    required this.mark,
    required this.role,
    required this.diameterMm,
    required this.spacingMm,
    required this.count,
    required this.cutLengthMm,
    required this.shape,
    required this.position,
    required this.areaPerMetre,
    required this.source,
    this.lengthBreakdown,
  });

  final String mark;

  /// What the bar does, in the words a bar schedule uses.
  final String role;

  final double diameterMm, spacingMm;
  final int count;
  final double cutLengthMm;

  /// `crank`, `straight` or `distribution`.
  final String shape;

  /// `bottom` or `top`: which face of the slab the bar sits against.
  final String position;

  /// mm² per metre of width, from the diameter and the spacing.
  final double areaPerMetre;

  /// The rule that put this bar here.
  final String source;

  /// How the cut length adds up, for the marks whose shape has more than one
  /// leg: `639 + 2722 + 639 + 2 x 6.3`. A single number in the schedule is a
  /// number to trust; the legs beside it are a number to check.
  final String? lengthBreakdown;

  double get massKg =>
      count * cutLengthMm / 1000 * diameterMm * diameterMm / 162.2;
}

/// One flight, designed: the geometry the space gave it, and the slab design
/// that geometry asks for.
class StairFlight {
  const StairFlight({
    required this.index,
    required this.risers,
    required this.spanMm,
    required this.design,
    required this.isWorst,
    required this.thicknessMm,
    this.thicknessRaisedFromMm,
  });

  /// 1 is the bottom flight.
  final int index;
  final int risers;
  final double spanMm;
  final StairResult design;

  /// The waist this flight is designed with: his number, or the minimum this
  /// flight needs when the mode is auto.
  final double thicknessMm;

  /// The number he entered, when auto mode replaced it with the minimum.
  /// Null when the thickness is his own - and a raise is never silent: the
  /// screen prints both numbers and says the minimum made the choice.
  final double? thicknessRaisedFromMm;

  /// True for the flight the steel is designed on: the longer of the two, or
  /// the only one.
  final bool isWorst;

  /// What the flight puts on the beam at each end: half its factored load over
  /// its span, per metre of beam. The load path is flight, then beam, then
  /// landing; this is the number that crosses from the flight to the beam.
  double get reactionKnm => design.factoredKnm2 * spanMm / 1000 / 2;

  /// The thickness this flight needs. A flight with a longer span needs more,
  /// and a dog-leg's two flights are often not the same.
  double get minimumThicknessMm => design.minThicknessMm;
}

/// The tag every number on the stair screen carries.
///
/// Two values, no third: a number either rests on a clause that was read at its
/// printed page, or it is arithmetic whose clause was not read. "Practice" is
/// not a third tag - it is an ARITHMETIC ONLY number whose source says
/// `practice`, so a reader can always tell which of the two he is looking at.
enum StairTag {
  codeVerified('CODE-VERIFIED'),
  arithmeticOnly('ARITHMETIC ONLY');

  const StairTag(this.label);
  final String label;
}

/// A check with a verdict and the numbers behind it.
class StairCheck {
  const StairCheck({
    required this.name,
    required this.passes,
    required this.detail,
    required this.source,
    this.unverified = false,
    this.tag = StairTag.arithmeticOnly,
    this.value = '',
    this.limit = '',
    this.atMost = false,
    this.qualitative = false,
    this.notApplicable = false,
  });

  final String name;

  /// The two numbers the check compared, formatted by the rule that made it.
  /// The verification tab prints them in its two cells, so a verdict is always
  /// a comparison a reader can reproduce. Empty where the comparison is not
  /// between two numbers - then [qualitative] is set and both cells hold the
  /// things compared in words instead of one of them being blank.
  final String value, limit;

  /// True where the comparison is a ceiling: the value must not exceed the
  /// limit. A spacing, a cover, a projection.
  final bool atMost;

  /// True where the two cells hold words rather than a single number under one
  /// rule - a band, or a condition on a stated input.
  final bool qualitative;

  /// True where the check does not apply to this stair at all, so the tab says
  /// so instead of a pass nobody compared anything for.
  final bool notApplicable;

  /// CODE-VERIFIED only when the rule behind the number was read at its printed
  /// page; everything else is ARITHMETIC ONLY. The default is the weaker tag on
  /// purpose: a check added without thinking about it must not claim the code.
  final StairTag tag;
  final bool passes;

  /// True when the number behind the check rests on something the app has not
  /// read. The check then reads REVIEW whatever the arithmetic says: a value
  /// from an unconfirmed clause is not a pass.
  final bool unverified;

  /// What was compared, both numbers in it.
  final String detail;

  /// The rule, with its clause or its word "practice".
  final String source;
}

/// The crank geometry of one main bar, in millimetres.
class StairCrank {
  const StairCrank({
    required this.angleDeg,
    required this.bendRadiusMm,
    required this.bendProjectionMm,
    required this.depthNeededMm,
    required this.depthAvailableMm,
  });

  /// The slope the bar turns through.
  final double angleDeg;

  /// The internal radius of the bend: half the 4φ bend diameter.
  final double bendRadiusMm;

  /// How far the bend runs along the bar from the kink: r tan(θ/2).
  final double bendProjectionMm;

  /// Cover plus the bar plus the two radii: what the waist has to be for the
  /// crank to fit inside the concrete.
  final double depthNeededMm;

  /// The waist, measured perpendicular to the slope.
  final double depthAvailableMm;

  bool get fits => depthAvailableMm + 1e-9 >= depthNeededMm;
}

/// The beam at the landing level, designed by the app's beam engine.
///
/// The load path the reference describes is flight, then beam, then landing: the
/// flight frames into a beam at the floor level, and the beam carries it to the
/// walls. The beam is not a guess here: its span is the stair width, its load is
/// the heaviest flight reaction plus its own weight, and its steel comes from the
/// same designBeam the beams screen uses.
class StairLandingBeam {
  const StairLandingBeam({
    required this.spanMm,
    required this.widthMm,
    required this.depthMm,
    required this.loadKnm,
    required this.momentKnm,
    required this.shearKn,
    required this.asMm2,
    required this.stirrupSpacingMm,
    required this.passes,
  });

  final double spanMm, widthMm, depthMm;
  final double loadKnm, momentKnm, shearKn;
  final double asMm2, stirrupSpacingMm;
  final bool passes;

  String get section =>
      '${widthMm.round()} x ${depthMm.round()} mm, span '
      '${(spanMm / 1000).toStringAsFixed(2)} m';
}

/// Everything the detailing screen and the drawings read.
class StairDetail {
  const StairDetail({
    required this.space,
    required this.restraint,
    required this.flights,
    required this.marks,
    required this.checks,
    required this.crank,
    required this.ldMm,
    required this.ldHookedMm,
    required this.bearingMm,
    required this.supportMm,
    required this.supportWidthMm,
    required this.hookAngleDeg,
    required this.availableMm,
    required this.totalMassKg,
    required this.landingMm,
    required this.notes,
    required this.waistMm,
    required this.designThicknessMm,
    this.type = StairType.waistSlab,
    this.toothNoseMm,
    this.toothRiserMm,
    required this.coverMm,
    required this.barDiaMm,
    required this.clearanceMm,
    required this.landingBeamDesign,
    this.refusal,
  });

  final StairSpaceResult space;

  /// How the flight is held. The drawings read it: a cantilever's steel is at
  /// the top face and its support is one end, and a section drawn as if it were
  /// a simply supported slab is a section for a different stair.
  final StairRestraint restraint;

  final List<StairFlight> flights;
  final List<StairBarMark> marks;
  final List<StairCheck> checks;
  final StairCrank crank;
  final double ldMm;

  /// The anchorage the landing's bottom bars actually get, and the numbers the
  /// check judges it by.
  ///
  /// These are fields, not a calculation the drawing repeats: a check that
  /// works a number out in one place and a section that works it out in another
  /// is two numbers on the same bar. The shop drawing's `DETAIL A` prints these
  /// values, so it prints the number the check passed on.
  final double ldHookedMm;
  final double bearingMm;

  /// The beam depth a cantilever's top bars are anchored into, when the model
  /// gives it. Zero when it does not.
  final double supportMm;

  /// The width of the support the landing sits on, from the project. Null when
  /// the project has not said, and then the anchorage check fails rather than
  /// judging a support nobody measured.
  final double? supportWidthMm;
  final double hookAngleDeg;

  /// Bearing plus the support: what the bar has to develop its force in.
  final double availableMm;

  final double totalMassKg;

  /// The landing length the bars are anchored into.
  final double landingMm;

  /// The waist the flight was designed with, and the cover and bar it was
  /// detailed with: the drawings read these rather than guessing them back out
  /// of an effective depth.
  final double waistMm, coverMm, barDiaMm;

  /// What kind of section the flight is: a waist slab, or a saw-tooth whose
  /// soffit falls to t2 at every riser. The drawings read it: a saw-tooth's
  /// soffit is stepped, and a section drawn as one straight plate is a section
  /// for a different stair.
  final StairType type;

  /// The saw-tooth's two thicknesses, and the average the section was designed
  /// on. Null for a waist slab.
  final double? toothNoseMm, toothRiserMm;

  /// The thickness the section was designed on: the waist, or t_av.
  final double designThicknessMm;

  /// The least clear height between a flight and the flight stacked over it,
  /// from the soffit above to the nosing line below. The building code asks
  /// 2.10 m, and for a three-flight stair this is the number that decides
  /// whether the third flight can sit over the first at all.
  final double clearanceMm;

  /// The beam the landing edge sits on, designed from the flights' own
  /// reactions.
  final StairLandingBeam? landingBeamDesign;

  /// The sentences the screen prints under the table, each with its source.
  final List<String> notes;

  /// Why there is no detail, when the space refused the stair.
  ///
  /// A stair that does not fit has no flights, so there is nothing to detail and
  /// nothing to index. It used to be detailed anyway and threw on the first
  /// flight; now the refusal travels as this sentence, which names the limit
  /// that refused it, and every list below is empty rather than absent.
  final String? refusal;

  /// Whether the stair was refused, so the caller can print the refusal instead
  /// of a schedule that is not there.
  bool get refused => refusal != null;

  /// A stair the space refused, carried as a detail that says so.
  factory StairDetail.refused({
    required StairSpaceResult space,
    required StairRestraint restraint,
    String? why,
  }) => StairDetail(
    space: space,
    restraint: restraint,
    flights: const [],
    marks: const [],
    checks: const [],
    crank: const StairCrank(
      angleDeg: 0,
      bendRadiusMm: 0,
      bendProjectionMm: 0,
      depthNeededMm: 0,
      depthAvailableMm: 0,
    ),
    ldMm: 0,
    ldHookedMm: 0,
    bearingMm: 0,
    supportMm: 0,
    supportWidthMm: null,
    hookAngleDeg: 0,
    availableMm: 0,
    totalMassKg: 0,
    landingMm: 0,
    notes: const [],
    waistMm: 0,
    designThicknessMm: 0,
    coverMm: 0,
    barDiaMm: 0,
    clearanceMm: 0,
    landingBeamDesign: null,
    refusal:
        why ??
        trf('This stair is not detailed: the space refused it. {0}', [
          space.verdict,
        ]),
  );

  bool get passes => checks.every((c) => c.passes);

  /// The heaviest reaction any flight puts on the landing beam, per metre of
  /// beam. The beam at the landing level is designed for this, not for a guess.
  double get beamLoadKnm =>
      flights.isEmpty ? 0 : flights.map((f) => f.reactionKnm).reduce(math.max);
}

/// Thrown when a stair the engine can design has no detailing written for it.
class StairDetailUnsupported implements Exception {
  const StairDetailUnsupported(this.message);
  final String message;
  @override
  String toString() => message;
}

class StairDetailer {
  const StairDetailer._();

  /// Designs each flight of the stair the space gave, then details the steel of
  /// the worst one.
  static StairDetail detail({
    required StairSpaceInput spaceInput,
    required StairInput base,
    required StairSpaceResult space,
  }) {
    // A stair the space refused has no flights: detailing it means indexing an
    // empty list, which threw a RangeError at whoever called. A refusal is not a
    // crash, it is an answer, and it carries the limit that refused it.
    if (!space.fits) {
      return StairDetail.refused(space: space, restraint: base.restraint);
    }
    // A grade or a cover the project does not hold is a refusal, not a default:
    // the flight's steel area is As ∝ 1/fy over a concrete of fcu, so a stair
    // designed on 25 MPa and a 20 mm cover that nobody entered is a stair for
    // another building, and it prints a number that looks certain.
    if (base.missing.isNotEmpty) {
      return StairDetail.refused(
        space: space,
        restraint: base.restraint,
        why: trf(
          'This stair is not detailed: {0} is not entered. The grade is the '
          'project\'s and the cover is the cover module\'s, so the stair waits '
          'for them rather than designing on a number of its own.',
          // The names come from the engines that hold them, in English: a
          // slot is not translated after the fact, so each name goes through
          // the dictionary before it is joined, and the join is the reader's.
          [base.missing.map(tr).join(isArabic ? ' و ' : ' and ')],
        ),
      );
    }
    // A saw-tooth is not a different section. In Egyptian practice it is the
    // inclined stair slab itself: a straight soffit parallel to the nosing line,
    // with the steps cast on top of it. What differs is the weight - counted per
    // step, with no fill, which the engine already does - and the drawing, which
    // draws the steps over the soffit exactly as this one does. So it is
    // detailed with the same marks as the waist slab, and the marks are not
    // duplicated for it.
    //
    // The one thing still refused is the cantilever landing detail, which is a
    // different question and has no clause in what we hold.
    // A cantilever flight carries its steel over the support, not under
    // midspan, so it is detailed on its own path: top bars over the support,
    // top distribution, a nominal bottom mesh, and the top bar turned down at
    // the free end. The design is the same engine (ts = Lc/10, M = w Lc^2 / 2).
    if (base.restraint == StairRestraint.cantilever) {
      return _cantilever(spaceInput: spaceInput, base: base, space: space);
    }
    // The bars are counted across the stair the space gave, not across the
    // default 1.20 m: a schedule that counts bars on a width the drawing does
    // not show is a schedule the site cannot order from.
    return _detail(
      spaceInput: spaceInput,
      base: base.copyWith(flightWidthM: space.widthMm / 1000),
      space: space,
    );
  }

  /// The steel a cantilever flight is built with.
  ///
  /// A cantilever has no sagging zone: the moment is at the support and it is
  /// negative, so every main bar is at the TOP face and every one of them is
  /// anchored into the beam the flight hangs from. There is no clause for a
  /// stair of any kind in ECP 2025; the section is designed under the slab
  /// clause the app uses for the flight (6-2-1-1-1 to 6-2-1-3) with the
  /// cantilever's own moment, and the detailing is practice, printed as
  /// practice.
  static StairDetail _cantilever({
    required StairSpaceInput spaceInput,
    required StairInput base,
    required StairSpaceResult space,
  }) {
    final flights = _designFlights(spaceInput, base, space);
    final worst = flights.reduce((a, b) => a.spanMm >= b.spanMm ? a : b);
    final d = worst.design;
    final theta = math.atan2(space.riserMm, space.treadMm);
    final width = space.widthMm;

    final ld = developmentLengthMm(
      phiMm: base.barMm,
      fy: base.fy!,
      fcu: base.fcu!,
      surface: BarSurface.deformed,
      end: BarEnd.straight,
      position: BarPosition.other,
    );
    // The top bar ends in a 90 degree bend into the beam: a hooked bar develops
    // in 0.75 Ld, table 4-7, the same factor the landing bars use.
    final ldHooked = developmentLengthMm(
      phiMm: base.barMm,
      fy: base.fy!,
      fcu: base.fcu!,
      surface: BarSurface.deformed,
      end: BarEnd.hookU,
      position: BarPosition.other,
    );
    final bendRadius = bendDiameterFor(phiMm: base.barMm, fy: base.fy!) / 2;
    final inclined = space.flightRunMm / math.cos(theta);
    // The free end: the top bar turns down 90 degrees into the edge, which is
    // engineering practice with no clause behind it.
    final waist = worst.thicknessMm;
    // The projection itself, read off the flight the space gave: the drawing,
    // the rule and the row all use this one number.
    final cantileverSpan = worst.spanMm;
    final freeEndDrop = waist - base.coverMm;
    final supportMm = base.cantileverSupportMm;
    final available = supportMm ?? 0.0;

    var asMain = _areaFor(base.barMm, d.spacingMm);
    final mainCount = (width / d.spacingMm).ceil() + 1;
    final marks = <StairBarMark>[];
    marks.add(
      StairBarMark(
        mark: 'C1',
        role: 'main top over the support, turned down at the free end',
        diameterMm: base.barMm,
        spacingMm: d.spacingMm,
        count: mainCount,
        cutLengthMm: inclined + ldHooked + freeEndDrop,
        shape: 'one crank',
        position: 'top',
        areaPerMetre: asMain,
        source:
            'As from the cantilever moment w L^2/2 on the slab clauses, '
            '6-2-1-1-1 to 6-2-1-3; anchorage into the beam Ld with a 90 deg '
            'bend, 0.75 Ld, Eq 4-66 (4-50) and table 4-7; the down-turn at the '
            'free end is engineering practice — no clause',
        lengthBreakdown:
            '${inclined.round()} + ${ldHooked.round()} + '
            '${freeEndDrop.round()}',
      ),
    );
    var asDist = d.distribution;
    var distDia = 8.0;
    var spacingDist = _spacingFor(distDia, asDist, capMm: 200);
    marks.add(
      StairBarMark(
        mark: 'C2',
        role: 'top distribution, across the flight',
        diameterMm: distDia,
        spacingMm: spacingDist,
        count: (inclined / spacingDist).ceil() + 1,
        cutLengthMm: width,
        shape: 'distribution',
        position: 'top',
        areaPerMetre: _areaFor(distDia, spacingDist),
        source:
            'a fifth of the main steel and four bars a metre, 6-2-1-3 item 7',
      ),
    );
    marks.add(
      StairBarMark(
        mark: 'C3',
        role: 'nominal bottom mesh, no sagging moment in a cantilever',
        diameterMm: distDia,
        spacingMm: 200,
        count: (width / 200).ceil() + 1,
        cutLengthMm: inclined,
        shape: 'straight',
        position: 'bottom',
        areaPerMetre: _areaFor(distDia, 200),
        source:
            'minimum steel, 6-2-1-3 item 6: the section needs it even where '
            'the moment does not',
      ),
    );
    final nosingLength =
        space.treadMm + space.riserMm - 2 * base.coverMm + 2 * 50;
    marks.add(
      StairBarMark(
        mark: 'N1',
        role: 'nosing bar, one per step, practice — no clause',
        diameterMm: 8,
        spacingMm: space.treadMm,
        count: space.goingsPerFlightList.fold<int>(0, (a, b) => a + b),
        cutLengthMm: nosingLength,
        shape: 'nosing',
        position: 'nosing',
        areaPerMetre: 0,
        source: tr(
          'practice — no clause: a bar at the nosing to hold the arris',
        ),
      ),
    );

    final checks = <StairCheck>[
      StairCheck(
        name: 'Main steel at the top against required',
        passes: asMain + 1e-6 >= d.asRequired,
        value: '${asMain.toStringAsFixed(0)} mm²/m',
        limit: '${d.asRequired.toStringAsFixed(0)} mm²/m',
        detail:
            '${asMain.toStringAsFixed(0)} mm2/m provided, '
            '${d.asRequired.toStringAsFixed(0)} mm2/m required for w L^2/2',
        source: tr('6-2-1-1-1 to 6-2-1-3, on the cantilever moment'),
      ),
      StairCheck(
        name: 'Main bar spacing',
        passes: d.spacingMm <= 200 + 1e-6,
        value: '${d.spacingMm.toStringAsFixed(0)} mm',
        limit: '200 mm',
        atMost: true,
        detail: '${d.spacingMm.toStringAsFixed(0)} mm c/c against 200 mm',
        source: tr('6-2-1-3 item 4'),
      ),
      StairCheck(
        name: 'Top bars anchored into the beam',
        passes: supportMm != null && available + 1e-6 >= ldHooked,
        unverified: supportMm == null,
        value: supportMm == null ? '' : '${available.toStringAsFixed(0)} mm',
        limit: '${ldHooked.toStringAsFixed(0)} mm',
        detail: supportMm == null
            ? 'the depth of the beam the flight hangs from is not known, so the '
                  'anchorage cannot be checked. What is the depth of that beam? '
                  '${ldHooked.toStringAsFixed(0)} mm of anchorage is needed with '
                  'the 90 deg bend'
            : '${available.toStringAsFixed(0)} mm of beam available against '
                  '${ldHooked.toStringAsFixed(0)} mm needed with a 90 deg bend '
                  '(${ld.toStringAsFixed(0)} straight)',
        source: tr('Eq 4-66 (4-50); the bend factor 0.75 is table 4-7'),
      ),
      StairCheck(
        name: 'Down-turn at the free end fits the waist',
        passes: base.coverMm + base.barMm + 2 * bendRadius <= waist,
        value:
            '${(base.coverMm + base.barMm + 2 * bendRadius).toStringAsFixed(0)} mm',
        limit: '${waist.toStringAsFixed(0)} mm',
        atMost: true,
        detail:
            '${(base.coverMm + base.barMm + 2 * bendRadius).toStringAsFixed(0)}'
            ' mm needed for cover, bar and the 90 deg bend, '
            '${waist.toStringAsFixed(0)} mm waist',
        source:
            'printed 4-52: D = 6 phi for a high-grade bar up to 25 mm, '
            '4 phi at a 240 grade, 8 phi from 25 mm',
      ),
      // The same practice rule read backwards: Lc / 10 for the waist is the
      // same statement as Lc = 10 t for how far a waist can reach. Printing
      // only the first half says what thickness this stair needs and never what
      // projection a thickness allows, which is the question asked when the
      // waist is chosen first. A cantilever over this length is outside the
      // rule and the row says so with both numbers.
      StairCheck(
        name: 'Longest projection this waist allows',
        passes: cantileverSpan + 1e-6 <= 10 * waist,
        value: '${(cantileverSpan / 1000).toStringAsFixed(2)} m',
        limit: '${(10 * waist / 1000).toStringAsFixed(2)} m',
        atMost: true,
        detail:
            'Lc ${(cantileverSpan / 1000).toStringAsFixed(2)} m against '
            '${(10 * waist / 1000).toStringAsFixed(2)} m = 10 × '
            '${waist.toStringAsFixed(0)} mm. '
            '${cantileverSpan + 1e-6 <= 10 * waist ? 'inside the rule' : 'over it'}'
            '${cantileverSpan + 1e-6 <= 10 * waist ? '' : ': a '
                      '${(cantileverSpan / 1000).toStringAsFixed(2)} m projection '
                      'needs a ${(cantileverSpan / 10).toStringAsFixed(0)} mm waist'}',
        source: tr(
          'reference p.27, S2 Cantilever: practice, not a code clause',
        ),
      ),
      StairCheck(
        name: 'Waist from the cantilever span',
        passes: waist + 1e-6 >= d.minThicknessMm,
        value: '${waist.toStringAsFixed(0)} mm',
        limit: '${d.minThicknessMm.toStringAsFixed(0)} mm',
        detail:
            '${waist.toStringAsFixed(0)} mm against '
            '${d.minThicknessMm.toStringAsFixed(0)} mm = Lc / 10',
        source: tr(
          'reference p.27, S2 Cantilever: practice, not a code clause',
        ),
      ),
    ];

    return StairDetail(
      space: space,
      restraint: base.restraint,
      flights: flights,
      marks: marks,
      checks: checks,
      supportWidthMm: null,
      crank: StairCrank(
        angleDeg: space.slopeDeg,
        bendRadiusMm: bendRadius,
        bendProjectionMm: bendRadius * math.tan(math.pi / 4),
        depthNeededMm: base.coverMm + base.barMm + 2 * bendRadius,
        depthAvailableMm: waist,
      ),
      ldMm: ld,
      ldHookedMm: ldHooked,
      bearingMm: 0,
      supportMm: supportMm ?? 0,
      hookAngleDeg: 90,
      availableMm: available,
      totalMassKg: marks.fold<double>(0, (a, m) => a + m.massKg),
      landingMm: 0,
      waistMm: worst.thicknessMm,
      designThicknessMm: base.designThicknessMm,
      coverMm: base.coverMm,
      barDiaMm: base.barMm,
      clearanceMm: stackedClearance(flights, base, space),
      landingBeamDesign: null,
      notes: [
        'A cantilever flight is designed on w L^2/2 at its support and '
            'Lc/10 for its waist (reference p.27: practice, not a clause), and '
            'detailed by practice: the section is the slab clause, the '
            'anchorage is Eq 4-66, and the down-turn at the free end has no '
            'clause behind it.',
        'Every main bar is at the TOP face and anchored into the beam the '
            'flight hangs from: '
            '${ldHooked.toStringAsFixed(0)} mm with a 90 deg bend against '
            '${supportMm == null ? 'an unknown beam depth' : '${available.toStringAsFixed(0)} mm of beam'}.',
        'WARNING: The reference notes allow riser 180 mm and going 260 mm '
            '(p. 3), and a flight width of 1200 mm (p. 4). Both are outside '
            'BC 119/2008, so a stair built to those notes alone is not '
            'compliant. The checks above stop it.',
      ],
    );
  }

  static StairDetail _detail({
    required StairSpaceInput spaceInput,
    required StairInput base,
    required StairSpaceResult space,
  }) {
    final flights = _designFlights(spaceInput, base, space);
    final worst = flights.reduce((a, b) => a.spanMm >= b.spanMm ? a : b);
    final d = worst.design;
    // A saw-tooth is not a waist slab with another weight rule: its soffit falls
    // to t2 at every riser, so its section is t_av and its main steel is counted
    // per step. Everything the two have in common - the geometry limits, the
    // landing, the beam at the landing level, the anchorage, the drop - is
    // computed once below and read by both.
    final saw = base.isSawTooth;
    final designT = base.designThicknessMm;

    // Ld for the main bar in tension, from the app's one development-length
    // module: deformed bar, straight end, no 300 mm of concrete under it. The
    // safety factors behind it are read now: gamma_c 1.50 and gamma_s 1.15,
    // ECP p.3-5, Eq 3-15-a/b. Eq 3-16 raises gamma_s under near-axial
    // compression, which a stair flight never is: every bar here is in tension.
    final ld = developmentLengthMm(
      phiMm: base.barMm,
      fy: base.fy!,
      fcu: base.fcu!,
      surface: BarSurface.deformed,
      end: BarEnd.straight,
      position: BarPosition.other,
    );

    // The bar is bent to 4φ internally, which is detailing practice for a bar
    // up to 16 mm.
    final bendRadius = bendDiameterFor(phiMm: base.barMm, fy: base.fy!) / 2;
    final theta = math.atan2(space.riserMm, space.treadMm);
    final bendProjection = bendRadius * math.tan(theta / 2);
    final depthNeeded = base.coverMm + base.barMm + 2 * bendRadius;
    final crank = StairCrank(
      angleDeg: space.slopeDeg,
      bendRadiusMm: bendRadius,
      bendProjectionMm: bendProjection,
      depthNeededMm: depthNeeded,
      depthAvailableMm: designT,
    );

    // The landing the bars run into: at least four goings by art. 100, and the
    // half landing of a dog-leg when there is one.
    final landing = space.layout == StairLayout.dogLeg
        ? space.midLandingMm
        : math.max(
            StairRules.landingTreadsMin.value * space.treadMm,
            space.widthMm,
          );

    final marks = <StairBarMark>[];
    final checks = <StairCheck>[];
    final clearance = stackedClearance(flights, base, space);
    // The landing beam: the stair width is its span, the heaviest flight
    // reaction its load, and the beam engine designs it the same way it designs
    // a floor beam.
    StairLandingBeam? landingBeamDesign;
    if (base.landingBeam) {
      final span = space.widthMm / 1000;
      const own = 0.25 * 0.40 * 24;
      final wu = flights.map((f) => f.reactionKnm).reduce(math.max) + 1.4 * own;
      final mu = wu * span * span / 8;
      final q = wu * span / 2;
      final depth = math.max(300.0, (span * 1000 / 10 / 50).ceil() * 50.0);
      final r = designBeam(
        width: 250,
        depth: depth,
        fcu: base.fcu!,
        fy: base.fy!,
        cover: 25,
        bottomBar: 16,
        topBar: 16,
        stirrup: 8,
        muPos: mu,
        muNegLeft: 0,
        muNegRight: 0,
        qSupport: q,
        clearSpanM: span,
      );
      landingBeamDesign = StairLandingBeam(
        spanMm: space.widthMm,
        widthMm: 250,
        depthMm: depth,
        loadKnm: wu,
        momentKnm: mu,
        shearKn: q,
        asMm2: r.asPos,
        stirrupSpacingMm: r.sSupport ?? 0,
        passes: r.sectionOk && r.flexureOk,
      );
    }

    // A dog-leg has two flights and a half landing; a straight flight is one
    // flight and no intermediate landing.
    final flightCount = math.max(1, space.flights);
    // One half landing between each pair of flights.
    final landings = space.layout == StairLayout.dogLeg
        ? math.max(0, space.flights - 1)
        : 0;

    // ---- S1: the main bottom bars, cranked ---------------------------------
    // The area the bar and the spacing actually give, not the area the design
    // asked for: a schedule that prints the required number as the provided one
    // is how a flight gets drawn with less steel than it was designed with.
    var asMain = _areaFor(base.barMm, d.spacingMm);
    var spacingMain = d.spacingMm;
    final flightWidth = base.flightWidthM * 1000;
    // Bars at no more than the design spacing across the whole width: a
    // floor() here leaves the last gap wider than the spacing the design asked
    // for, which is under-provided steel that still passes every check.
    final mainCount = (flightWidth / spacingMain).ceil() + 1;
    final inclined = space.flightRunMm / math.cos(theta);
    final legBottom = math.min(ld, landing);
    // The top leg is HORIZONTAL, in the landing. A bar that carried on up the
    // slope past the soffit kink would leave the concrete: at 29.3 degrees and
    // Ld = 639 mm it rises 313 mm, and the landing is 150 thick, so it is out
    // through the top face after 253 mm. The kink it must not bend at is the
    // one at the top FACE, which is concave; the soffit kink is convex from
    // inside the concrete and the bar turns there, pushing its thrust into the
    // concrete.
    final legTop = math.min(ld, landing);
    // One bend, at the bottom kink, and that is all: the bottom kink is convex
    // and its bend closes towards the cover, so the thrust the bend develops
    // pushes into the concrete. The top kink is concave - the flight meets the
    // upper landing - and a bend there throws the thrust outward, away from the
    // corner, which straightens the bar and spalls the cover off. The bars run
    // straight through a concave kink, each side passing the corner by Ld.
    // Where the bar really turns, and why it is not the face.
    //
    // The bar is held at cover + phi/2 from BOTH soffits: the landing's, which
    // is horizontal, and the flight's, which is parallel to the slope. Those two
    // centre-lines meet (t - (c + phi/2)) (1/cos - 1) / tan inside the flight's
    // own soffit kink, and that kink sits t (1/cos - 1) / tan inside the face.
    // On this stair the bar turns 32.5 mm inside the face and the concrete kink
    // is 39.3 mm inside it, so the bar turns 6.8 mm BEFORE the kink with the
    // cover kept on both faces. Turning it at the face - which is what a leg
    // measured from the support face assumes - leaves 7.7 mm of cover, 1.7 mm
    // clear on a 12 mm bar, so the legs run to the turns.
    final turnInset =
        (d.thicknessMm - (base.coverMm + base.barMm / 2)) *
        (1 / math.cos(theta) - 1) /
        math.tan(theta);
    final legBottomToTurn = legBottom + turnInset;
    final legTopToTurn = legTop + turnInset;
    final inclinedBetweenTurns = inclined - 2 * turnInset / math.cos(theta);
    // Two turns, so two deductions: the bar turns at the bottom soffit kink and
    // again at the top one, and is never bent at the concave top-face kink. The
    // gross allowance is the two tangents the cut no longer runs; the arc is
    // what it runs instead.
    final bendAllowance = 2 * (2 * bendProjection - bendRadius * theta);
    // The printed line is what a man checks, so the line is what the cut is:
    // every term is printed to 0.1 mm and the cut length is the sum of the
    // printed terms, not a second computation that happens to be nearby. The
    // old line read '630 + 2722 + 630 + 2 x 9.4 = 4001.1' and those terms add
    // to 4000.8 - a total wearing the parts' name, on the one line built to be
    // added up.
    final printedLegs = <double>[
      for (final v in [legBottomToTurn, inclinedBetweenTurns, legTopToTurn])
        double.parse(v.toStringAsFixed(1)),
    ];
    final printedBend = double.parse(bendAllowance.toStringAsFixed(2));
    final s1Length =
        printedLegs[0] + printedLegs[1] + printedLegs[2] - printedBend;
    marks.add(
      StairBarMark(
        mark: 'S1',
        role:
            'main bottom, cranked up at the bottom kink, horizontal in the '
            'top landing',
        diameterMm: base.barMm,
        spacingMm: spacingMain,
        count: mainCount * flightCount,
        cutLengthMm: s1Length,
        shape: 'two cranks',
        position: 'bottom',
        areaPerMetre: asMain,
        source:
            'As from the one-way slab design, 6-2-1-1-1 to 6-2-1-3; '
            'anchorage Ld measured HORIZONTALLY from the support face in the '
            'landing, Eq 4-66 (4-50); the bar turns at the soffit kink and is '
            'never bent at the concave top-face kink, detailing practice',
        lengthBreakdown:
            '${printedLegs[0].toStringAsFixed(1)} + '
            '${printedLegs[1].toStringAsFixed(1)} + '
            '${printedLegs[2].toStringAsFixed(1)} '
            '- bend ${printedBend.toStringAsFixed(2)} = '
            '${s1Length.toStringAsFixed(1)}',
      ),
    );

    // ---- S1A: the upper landing's bottom bars, straight into the flight ----
    // The other half of the same rule. At a concave kink the two bars cross
    // rather than bend: the flight's bars run into the landing (S1) and the
    // landing's bars run into the flight (S1A), and each passes the corner by
    // Ld, so the two lengths overlap and the corner is tied without a bend.
    marks.add(
      StairBarMark(
        mark: 'S1A',
        role: 'upper landing bottom, straight into the flight',
        diameterMm: base.barMm,
        spacingMm: spacingMain,
        count: mainCount * flightCount,
        cutLengthMm: legTop + math.min(ld, landing),
        shape: 'straight',
        position: 'bottom',
        areaPerMetre: asMain,
        source:
            'the landing side of the concave kink; Ld past the corner, '
            'Eq 4-66 (4-50); detailing practice',
      ),
    );

    // ---- S2: hogging over each support, at the top -------------------------
    // The flight is restrained by the landing at each end, so the moment there
    // is negative and the steel is at the top face.
    //
    // The quantity is engineering judgement, not a clause. No clause gives a
    // support moment for a stair flight. A flight built into its landings is
    // partially restrained: the elastic support moment runs from zero, for a
    // true pin, to two thirds of the sagging moment, for full fixity. Steel is
    // very nearly proportional to moment at these ratios, so a third of the
    // sagging steel is what partial restraint at the low end of that range asks
    // for. It is also the quantity the workbook carries at the support, which
    // keeps the drawing in step with the sheet he checks it against. It is
    // printed as engineering judgement, and it is at the top face because that
    // is where the moment is.
    var asTop = math.max(asMain / 3, d.asMinPerMetreMm2);
    var spacingTop = _spacingFor(base.barMm, asTop, capMm: 200);
    final topCount = (flightWidth / spacingTop).ceil() + 1;
    // L/4 into the flight and L/4 into the landing, from the support face.
    final topLength = space.flightRunMm / 4 + landing / 4 + 2 * bendProjection;
    marks.add(
      StairBarMark(
        mark: 'S2',
        role: 'top over the support, both ends',
        diameterMm: base.barMm,
        spacingMm: spacingTop,
        count: topCount * 2 * flightCount,
        cutLengthMm: topLength,
        shape: 'straight',
        position: 'top',
        areaPerMetre: _areaFor(base.barMm, spacingTop),
        source:
            'As/3 at the top face: engineering judgement for partial restraint '
            '(0 to 2/3 of the sagging moment), not a clause; L/4 each side, '
            'practice',
      ),
    );

    // ---- S3: distribution bars --------------------------------------------
    var asDist = d.distribution;
    var distDia = 8.0;
    var spacingDist = _spacingFor(distDia, asDist, capMm: 200);
    final distCount = (space.flightRunMm / spacingDist).ceil() + 1;
    marks.add(
      StairBarMark(
        mark: 'S3',
        role: 'distribution, across the flight',
        diameterMm: distDia,
        spacingMm: spacingDist,
        count: distCount * flightCount,
        cutLengthMm: flightWidth,
        shape: 'distribution',
        position: 'bottom',
        areaPerMetre: _areaFor(distDia, spacingDist),
        source:
            'a fifth of the main steel and four bars a metre, 6-2-1-3 item 7',
      ),
    );

    // ---- S4: the landing's own bars ---------------------------------------
    // The landing spans across the stair between the walls, so it is designed
    // as a one-way slab on its own span with the same load. No stair clause
    // covers it; the slab clauses do, and that is what is used.
    final landingSpan = space.widthMm;
    final landingDesign = StairEngine.run(
      base.copyWith(
        goingsPerFlight: math.max(1, (landingSpan / space.treadMm).round()),
        centrelineMm: landingSpan + base.bearingMm,
        thicknessMm: math.max(base.thicknessMm, 120),
      ),
    );
    final spacingLanding = _spacingFor(
      base.barMm,
      landingDesign.asProvided,
      capMm: 200,
    );
    final landingBars = (landing / spacingLanding).ceil() + 1;
    marks.add(
      StairBarMark(
        mark: 'S4',
        role: 'landing bottom, both ways',
        diameterMm: base.barMm,
        spacingMm: spacingLanding,
        count: landingBars * 2 * landings,
        cutLengthMm: landing + 2 * base.bearingMm,
        shape: 'straight',
        position: 'bottom',
        areaPerMetre: _areaFor(base.barMm, spacingLanding),
        source: tr(
          'one-way slab design on the landing span, 6-2-1-1-1 to 6-2-1-3',
        ),
      ),
    );

    // A saw-tooth's steel, in the five marks the reference details it with
    // (pp.184, 187). It replaces the waist slab's set rather than being added
    // to it: two bars per step are not the waist slab's spacing, and a schedule
    // that carries both sets is a schedule a bender cuts twice.
    var sawChecks = <StairCheck>[];
    if (saw) {
      final steel = _sawToothSteel(
        base: base,
        space: space,
        design: d,
        ldMm: ld,
        bendProjectionMm: bendProjection,
        landingMm: landing,
        landingDesign: landingDesign,
        flightCount: flightCount,
      );
      marks
        ..clear()
        ..addAll(steel.marks);
      asMain = steel.asMain;
      spacingMain = steel.spacingMain;
      asTop = steel.asTop;
      spacingTop = steel.spacingTop;
      asDist = steel.asDist;
      distDia = steel.distDia;
      spacingDist = steel.spacingDist;
      sawChecks = steel.checks;
    }

    // ---- The checks --------------------------------------------------------
    // ---- S5: the landing's own top steel over the flight edge --------------
    // The landing spans across the stair, so its edge where the flight frames
    // into it is a support, and the moment there is negative too: without top
    // steel along that edge the flight's end moment cracks the landing's top
    // face. Same judgement as S2, on the landing's own steel.
    final asLandingTop = math.max(
      landingDesign.asProvided / 3,
      landingDesign.asMinPerMetreMm2,
    );
    final spacingLandingTop = _spacingFor(base.barMm, asLandingTop, capMm: 200);
    final landingTopBars = (landing / spacingLandingTop).ceil() + 1;
    marks.add(
      StairBarMark(
        mark: saw ? 'T6' : 'S5',
        role: 'landing top over the flight edge',
        diameterMm: base.barMm,
        spacingMm: spacingLandingTop,
        count: landingTopBars * landings,
        cutLengthMm: landing / 4 + 2 * bendProjection,
        shape: 'straight',
        position: 'top',
        areaPerMetre: _areaFor(base.barMm, spacingLandingTop),
        source:
            'As/3 at the top over the flight edge: engineering judgement for '
            'partial restraint, not a clause',
      ),
    );

    // A saw-tooth has no nosing bar: its nosing is the concrete tooth itself,
    // and the reference adds no secondary longitudinal steel to it (p.184). The
    // landing's top steel over the flight edge is still needed, so it is
    // carried in the saw-tooth's own schedule as T6.
    // ---- N1: the nosing bar, practice and nothing else ---------------------
    // A waist-slab stair's riser is concrete carried on the waist; no clause
    // asks for steel in it. What practice does is a small bar at each nosing to
    // hold the arris against chipping, and it is marked here as practice in its
    // own row, with its own words, because a sheet that reads like a code
    // requirement when it is not one is a sheet that misleads.
    final nosingDia = 8.0;
    final nosingLength =
        space.treadMm + space.riserMm - 2 * base.coverMm + 2 * 50;
    if (!saw)
      marks.add(
        StairBarMark(
          mark: 'N1',
          role: 'nosing bar, one per step, practice — no clause',
          diameterMm: nosingDia,
          spacingMm: space.treadMm,
          count: space.goingsPerFlightList.fold<int>(0, (a, b) => a + b),
          cutLengthMm: nosingLength,
          shape: 'nosing',
          position: 'nosing',
          areaPerMetre: 0,
          source: tr(
            'practice — no clause: a bar at the nosing to hold the arris',
          ),
        ),
      );

    // The geometry limits, one check per rule, each printing the rule's own
    // source. Grouped into one line, three limits from two different places
    // read as one clause from one place, and that is how a practice number ends
    // up looking like a regulation.
    void limit(
      String name,
      StairRule rule,
      double value,
      bool passes,
      String comparison,
    ) {
      final secondary = rule.source == StairRuleSource.code
          ? ' (secondary copy: the 119/2008 text held here came from two web '
                'sources, not the official gazette)'
          : '';
      checks.add(
        StairCheck(
          name: name,
          passes: passes,
          value: '${value.toStringAsFixed(0)} ${rule.unit}',
          limit: '${rule.value.round()} ${rule.unit}',
          atMost: comparison == 'not more than',
          detail:
              '${value.toStringAsFixed(0)} ${rule.unit} $comparison '
              '${rule.value.round()} ${rule.unit}',
          source: '${rule.citation}$secondary',
        ),
      );
    }

    limit(
      'Riser, maximum',
      StairRules.riserMax,
      space.riserMm,
      space.riserMm <= StairRules.riserMax.value + 0.5,
      'not more than',
    );
    limit(
      'Going, minimum',
      StairRules.treadMin,
      space.treadMm,
      space.treadMm >= StairRules.treadMin.value - 0.5,
      'not less than',
    );
    checks.add(
      StairCheck(
        name: 'Comfort relation 2R + T',
        passes:
            space.comfortMm >= StairRules.comfortMin.value - 0.5 &&
            space.comfortMm <= StairRules.comfortMax.value + 0.5,
        // A band, not one limit: both cells hold the comparison in words so a
        // reader sees the two bounds the value has to sit between.
        value: '${space.comfortMm.toStringAsFixed(0)} mm',
        limit:
            '${StairRules.comfortMin.value.round()}-'
            '${StairRules.comfortMax.value.round()} mm',
        qualitative: true,
        detail:
            '${space.comfortMm.toStringAsFixed(0)} mm inside '
            '${StairRules.comfortMin.value.round()} to '
            '${StairRules.comfortMax.value.round()} mm',
        source: StairRules.comfortMin.citation,
      ),
    );
    limit(
      'Risers in one flight',
      StairRules.risersPerFlightMax,
      space.risersPerFlight.isEmpty
          ? space.totalRisers.toDouble()
          : space.risersPerFlight.reduce(math.max).toDouble(),
      space.risersPerFlight.isEmpty ||
          space.risersPerFlight.every(
            (r) => r <= StairRules.risersPerFlightMax.value + 0.5,
          ),
      'not more than',
    );
    // The two practice bounds, printed as practice in their own rows: a riser
    // so shallow it is a trip edge, a going so wide it is a stride.
    limit(
      'Riser, minimum',
      StairRules.riserMin,
      space.riserMm,
      space.riserMm >= StairRules.riserMin.value - 0.5,
      'not less than',
    );
    limit(
      'Going, maximum',
      StairRules.treadMax,
      space.treadMm,
      space.treadMm <= StairRules.treadMax.value + 0.5,
      'not more than',
    );

    checks.addAll(sawChecks);
    if (!saw) {
      checks.add(
        StairCheck(
          name: 'Main steel provided against required',
          passes: asMain + 1e-6 >= d.asRequired,
          value: '${asMain.toStringAsFixed(0)} mm²/m',
          limit: '${d.asRequired.toStringAsFixed(0)} mm²/m',
          detail:
              '${asMain.toStringAsFixed(0)} mm2/m provided, '
              '${d.asRequired.toStringAsFixed(0)} mm2/m required',
          source: tr('6-2-1-1-1 to 6-2-1-3'),
        ),
      );
      checks.add(
        StairCheck(
          name: 'Main bar spacing',
          passes: spacingMain <= 200 + 1e-6,
          value: '${spacingMain.toStringAsFixed(0)} mm',
          limit: '200 mm',
          atMost: true,
          detail: '${spacingMain.toStringAsFixed(0)} mm c/c against 200 mm',
          source: tr('6-2-1-3 item 4'),
        ),
      );
      checks.add(
        StairCheck(
          name: 'Hogging steel provided against required',
          passes: _areaFor(base.barMm, spacingTop) + 1e-6 >= asTop,
          value: '${_areaFor(base.barMm, spacingTop).toStringAsFixed(0)} mm²/m',
          limit: '${asTop.toStringAsFixed(0)} mm²/m',
          detail:
              '${_areaFor(base.barMm, spacingTop).toStringAsFixed(0)} mm2/m '
              'provided, ${asTop.toStringAsFixed(0)} mm2/m required at the top',
          source: tr('6-2-1-3 item 5, placed at the top face'),
        ),
      );
      checks.add(
        StairCheck(
          name: 'Distribution steel',
          passes: _areaFor(distDia, spacingDist) + 1e-6 >= asDist,
          value: '${_areaFor(distDia, spacingDist).toStringAsFixed(0)} mm²/m',
          limit: '${asDist.toStringAsFixed(0)} mm²/m',
          detail:
              '${_areaFor(distDia, spacingDist).toStringAsFixed(0)} mm2/m '
              'provided, ${asDist.toStringAsFixed(0)} mm2/m required',
          source: tr('6-2-1-3 item 7'),
        ),
      );
    }

    checks.add(
      StairCheck(
        name: 'Clear height between stacked flights',
        passes: clearance + 1e-6 >= StairRules.headroomMin.value,
        value: '${clearance.toStringAsFixed(0)} mm',
        limit: '${StairRules.headroomMin.value.round()} mm',
        detail:
            '${clearance.toStringAsFixed(0)} mm of clear height against the '
            '${StairRules.headroomMin.value.round()} mm the building code asks',
        source: StairRules.buildingCode,
      ),
    );
    checks.add(
      StairCheck(
        name: 'Landing top steel over the flight edge',
        passes: _areaFor(base.barMm, spacingLandingTop) + 1e-6 >= asLandingTop,
        value:
            '${_areaFor(base.barMm, spacingLandingTop).toStringAsFixed(0)} mm²/m',
        limit: '${asLandingTop.toStringAsFixed(0)} mm²/m',
        detail:
            '${_areaFor(base.barMm, spacingLandingTop).toStringAsFixed(0)} mm2/m '
            'provided, ${asLandingTop.toStringAsFixed(0)} mm2/m required at the '
            'top of the landing edge',
        source:
            'engineering judgement: the landing edge is a support, so the '
            'moment there is negative',
      ),
    );
    // The landing's bars reach the beam or the wall that carries it: Ld is
    // developed from the support face, so the bearing plus the support's own
    // width is the length the check judges, and a bar that cannot develop there
    // needs a hook or a wider support.
    //
    // That width is the project's, never this module's. It used to be
    // `const supportWidth = 350.0` right here: a number no table asked for and
    // no model gave. At bearing 200 it made the available anchorage 550 mm
    // instead of the 450 a 250 mm beam gives, which is the whole difference
    // between the pass this printed and the failure that is really there. An
    // unstated width now fails the check and says which number is missing.
    const hookAngleDeg = 90.0;
    final ldHooked = developmentLengthMm(
      phiMm: base.barMm,
      fy: base.fy!,
      fcu: base.fcu!,
      surface: BarSurface.deformed,
      end: BarEnd.hookU,
      position: BarPosition.other,
    );
    final supportWidth = base.supportWidthMm;
    final availableIntoSupport = supportWidth == null
        ? null
        : base.bearingMm + supportWidth;
    final fix = supportWidth == null
        ? null
        : _smallestFix(
            bearing: base.bearingMm,
            support: supportWidth,
            ldMm: ld,
            ldHookedMm: ldHooked,
          );
    checks.add(
      StairCheck(
        name: 'Landing bars anchored into their support',
        passes:
            availableIntoSupport != null &&
            availableIntoSupport + 1e-6 >= ldHooked,
        // No support width is no comparison: the row says so as NOT COMPUTED
        // rather than as a failure the reader would go and "fix" in the stair.
        unverified: availableIntoSupport == null,
        value: availableIntoSupport == null
            ? ''
            : '${availableIntoSupport.toStringAsFixed(0)} mm',
        limit: '${ldHooked.toStringAsFixed(0)} mm',
        detail: availableIntoSupport == null
            ? 'the width of the support the landing sits on is not stated. '
                  'Ld runs from the support face: '
                  '${ld.toStringAsFixed(0)} mm straight, '
                  '${ldHooked.toStringAsFixed(0)} mm with a '
                  '${hookAngleDeg.toStringAsFixed(0)} deg hook, measured from '
                  'the bearing (${base.bearingMm.toStringAsFixed(0)} mm) into '
                  'the beam or wall. Enter that width in the project and the '
                  'check judges it.'
            : availableIntoSupport + 1e-6 >= ldHooked
            ? '${availableIntoSupport.toStringAsFixed(0)} mm available '
                  '(bearing ${base.bearingMm.toStringAsFixed(0)} plus the '
                  'support ${supportWidth!.toStringAsFixed(0)}), '
                  '${ldHooked.toStringAsFixed(0)} mm needed with a '
                  '${hookAngleDeg.toStringAsFixed(0)} deg hook '
                  '(${ld.toStringAsFixed(0)} straight)'
            : '${availableIntoSupport.toStringAsFixed(0)} mm available against '
                  '${ldHooked.toStringAsFixed(0)} mm with a '
                  '${hookAngleDeg.toStringAsFixed(0)} deg hook '
                  '(${ld.toStringAsFixed(0)} straight): short by '
                  '${(ldHooked - availableIntoSupport).toStringAsFixed(0)} mm. '
                  'The least that passes: $fix',
        source:
            'Eq 4-66 (4-50): Ld is developed from the support face. '
            'gamma_s 1.15 · gamma_c 1.50 - ECP p.3-5, Eq 3-15',
        tag: StairTag.codeVerified,
      ),
    );
    if (landingBeamDesign != null) {
      checks.add(
        StairCheck(
          name: 'Landing beam carries the flights',
          passes: landingBeamDesign.passes,
          value:
              'M ${landingBeamDesign.momentKnm.toStringAsFixed(1)} kN·m، '
              'V ${landingBeamDesign.shearKn.toStringAsFixed(1)} kN',
          limit: landingBeamDesign.section,
          qualitative: true,
          detail: landingBeamDesign.passes
              ? '${landingBeamDesign.section}, moment '
                    '${landingBeamDesign.momentKnm.toStringAsFixed(1)} kN.m and '
                    'shear ${landingBeamDesign.shearKn.toStringAsFixed(1)} kN '
                    'inside the section'
              : 'the section cannot carry what the flights put on it: moment '
                    '${landingBeamDesign.momentKnm.toStringAsFixed(1)} kN.m, '
                    'shear ${landingBeamDesign.shearKn.toStringAsFixed(1)} kN at '
                    '${landingBeamDesign.section}. Deepen the beam or shorten the '
                    'stair width it spans',
          source: tr('the beam engine: designBeam, ECP 203 ch.4'),
        ),
      );
    }
    // The landing's support is a question, not a fact the app can derive. Until
    // it is answered the check asks it; once it is answered the check judges
    // the answer.
    final support =
        base.landingSupport == LandingSupport.notStated && base.landingBeam
        ? LandingSupport.beam
        : base.landingSupport;
    // The beam at the landing level is not optional and it is not this app's
    // judgement: the reference lists it first among the four things a stair's
    // beam system carries, and says why - it must carry the stair's load even
    // where the flat slab beside it needs no beam of its own (reference pp.200,
    // 202). So an unstated support is a failure with a name, not an amber
    // "cannot tell": a stair landing on the slab alone is a stair whose edge is
    // carried by nothing.
    checks.add(
      StairCheck(
        name: 'Beam at the landing level',
        passes:
            support == LandingSupport.beam || support == LandingSupport.wall,
        // A condition on a stated input, not a number: both cells hold the
        // thing stated and the thing the reference asks for.
        value: switch (support) {
          LandingSupport.notStated => 'مفيش ركيزة معلنة',
          LandingSupport.beam => 'كمرة',
          LandingSupport.wall => 'حيطة',
          LandingSupport.slabOnly => 'البلاطة لوحدها',
        },
        limit: 'كمرة أو حيطة',
        qualitative: true,
        detail: switch (support) {
          LandingSupport.notStated =>
            'no support at the landing level is stated. It has to be a beam or '
                'a wall, even where the flat slab at that level carries no stair '
                'load. Say which one it is.',
          LandingSupport.beam =>
            'a beam at the landing level: the landing edge is carried, and the '
                'flat slab at that level gets its beam even where it carries no '
                'stair load',
          LandingSupport.wall =>
            'a wall at the landing level: the landing edge is carried on the '
                'wall, and no beam is needed there',
          LandingSupport.slabOnly =>
            'the slab alone: a landing slab cannot carry a flight, and the '
                'reference requires the beam at floor level even where the slab '
                'beside it carries nothing from the stair',
        },
        source:
            'Reference pp.200, 202: a beam at floor level carries the stair even '
            'where the flat slab beside it needs none. Practice - ECP 2025 has '
            'no stair chapter',
      ),
    );
    checks.add(
      StairCheck(
        name: 'Anchorage into the landing',
        passes: landing + 1e-6 >= ld,
        value: '${landing.toStringAsFixed(0)} mm',
        limit: '${ld.toStringAsFixed(0)} mm',
        detail:
            '${landing.toStringAsFixed(0)} mm of landing available, '
            '${ld.toStringAsFixed(0)} mm of Ld needed',
        source:
            'Eq 4-66 (4-50), minimum item ج (4-51). gamma_s 1.15 · gamma_c 1.50 '
            '- ECP p.3-5, Eq 3-15',
        tag: StairTag.codeVerified,
      ),
    );
    checks.add(
      StairCheck(
        name: 'Crank fits inside the waist',
        passes: crank.fits,
        value: '${depthNeeded.toStringAsFixed(0)} mm',
        limit: '${designT.toStringAsFixed(0)} mm',
        atMost: true,
        detail:
            '${depthNeeded.toStringAsFixed(0)} mm needed with cover, bar and '
            'bend, ${designT.toStringAsFixed(0)} mm '
            '${saw ? 'section' : 'waist'}',
        source:
            'printed 4-52: D = 6 phi for a high-grade bar up to 25 mm, '
            '4 phi at a 240 grade, 8 phi from 25 mm',
      ),
    );

    // The drop: the bottom landing sits below the floor level and the main bars
    // turn down into it, so their anchorage there is VERTICAL and measured from
    // the face of the beam at the drop - the same rule the landing uses
    // horizontally.
    //
    // No drop entered is not a zero to divide by: it is the ordinary stair, and
    // the row says so in words so nobody reads a silent zero as a measurement.
    final drop = base.dropMm;
    if (drop == null || drop <= 0) {
      checks.add(
        StairCheck(
          name: 'Drop at the bottom landing',
          passes: true,
          // Nothing to compare: the stair starts at floor level. Not a pass -
          // no comparison was made - so the tab says NOT APPLICABLE.
          notApplicable: true,
          detail:
              'no drop is entered: the first flight starts at floor level. If '
              'it starts below, enter the depth and this row checks the vertical '
              'anchorage into it.',
          source: 'the project: the drop is an architectural dimension',
        ),
      );
    } else {
      // The bar turns down 90 degrees, so it develops in 0.75 Ld (table 4-7 on
      // printed 4-52), and the floor of item ج (40 phi or 300, printed 4-51)
      // still applies.
      final verticalMm = drop - base.coverMm;
      final fits = verticalMm + 1e-6 >= ldHooked;
      // The least change that passes, in the same model the check judges: the
      // drop that just covers the hooked length, and the largest standard bar
      // that develops in what is there.
      final dropNeeded = ldHooked + base.coverMm;
      final barFits = base.barMm * verticalMm / ldHooked;
      final smallerBar = [
        20.0,
        16.0,
        12.0,
        10.0,
        8.0,
      ].where((d) => d < base.barMm && d <= barFits).fold<double>(0, math.max);
      checks.add(
        StairCheck(
          name: 'Anchorage in the drop',
          passes: fits,
          value: '${verticalMm.toStringAsFixed(0)} mm',
          limit: '${ldHooked.toStringAsFixed(0)} mm',
          detail: fits
              ? '${verticalMm.toStringAsFixed(0)} mm of vertical anchorage in '
                    'the ${drop.toStringAsFixed(0)} mm drop (less the cover), '
                    '${ldHooked.toStringAsFixed(0)} mm needed with a 90 deg '
                    'bend (${ld.toStringAsFixed(0)} straight)'
              : '${verticalMm.toStringAsFixed(0)} mm of vertical anchorage in '
                    'the ${drop.toStringAsFixed(0)} mm drop against '
                    '${ldHooked.toStringAsFixed(0)} mm with a 90 deg bend '
                    '(${ld.toStringAsFixed(0)} straight): short by '
                    '${(ldHooked - verticalMm).toStringAsFixed(0)} mm. What '
                    'passes: a drop of ${dropNeeded.toStringAsFixed(0)} mm, or a '
                    'bar of ${smallerBar > 0 ? '${smallerBar.toStringAsFixed(0)} mm' : 'no standard size'}, '
                    'which develops in what is there.',
          source:
              'Eq 4-66 (4-50) with the 90 deg factor of table 4-7 (4-52), '
              'measured from the face of the beam at the drop; the minimum of '
              'item ج (4-51) still applies',
          tag: StairTag.codeVerified,
        ),
      );
    }

    final total = marks.fold<double>(0, (s, m) => s + m.massKg);

    return StairDetail(
      space: space,
      restraint: base.restraint,
      flights: flights,
      marks: marks,
      checks: checks,
      crank: crank,
      ldMm: ld,
      ldHookedMm: ldHooked,
      bearingMm: base.bearingMm,
      supportMm: 0,
      supportWidthMm: supportWidth,
      hookAngleDeg: hookAngleDeg,
      availableMm: availableIntoSupport ?? 0,
      totalMassKg: total,
      landingMm: landing,
      waistMm: designT,
      designThicknessMm: base.designThicknessMm,
      type: base.type,
      toothNoseMm: base.toothNoseMm,
      toothRiserMm: base.toothRiserMm,
      coverMm: base.coverMm,
      barDiaMm: base.barMm,
      clearanceMm: clearance,
      landingBeamDesign: landingBeamDesign,
      notes: [
        'The 2025 print has no stair clause. The flight is designed as a '
            'one-way solid slab under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3, and the '
            'drawing says so where a reader will look for a clause.',
        'The main bar is cranked at the bottom kink: '
            '${space.slopeDeg.toStringAsFixed(1)} degrees, a 4 phi bend, with '
            'Ld = ${ld.toStringAsFixed(0)} mm into the bottom landing. At the '
            'top the bar turns at the SOFFIT kink and runs horizontal in the '
            'landing, with Ld = ${ld.toStringAsFixed(0)} mm measured '
            'HORIZONTALLY from the support face: carried on up the slope it '
            'would rise ${(ld * math.sin(theta)).round()} mm against a '
            '${base.thicknessMm.round()} mm landing and leave the concrete. '
            'The kink it is never bent at is the one at the top face, which is '
            'concave: a bend there throws its thrust away from the corner and '
            'spalls the cover, so S1A, the landing bar, crosses it straight. '
            'The cranks are practice, the anchorage is Eq 4-66.',
        'The landing bottom bars are anchored into their support with a '
            '${hookAngleDeg.toStringAsFixed(0)} deg hook: '
            '${ldHooked.toStringAsFixed(0)} mm of anchorage needed against '
            '${availableIntoSupport == null ? 'a support width the project has not stated' : '${availableIntoSupport.toStringAsFixed(0)} mm available (bearing ${base.bearingMm.toStringAsFixed(0)} plus a ${supportWidth!.toStringAsFixed(0)} mm support)'}. '
            'Without the hook the same bar needs ${ld.toStringAsFixed(0)} mm. '
            'Ld is developed from the support face, Eq 4-66 (4-50); the hook '
            'factor 0.75 is table 4-7.',
        'WARNING: The reference notes allow riser 180 mm and going 260 mm '
            '(p. 3), and a flight width of 1200 mm (p. 4). Both are outside '
            'BC 119/2008, so a stair built to those notes alone is not '
            'compliant. The checks above stop it. A 1200 mm flight passes up '
            'to four units on the floor and fails above that, where the code '
            'asks more than 1200.',
        'The steel over each support is at the top face, because the moment '
            'there is negative: S2. The workbook row that reads a third of the '
            'midspan steel over the support is the bottom bars continuing past '
            'the support, and S1 already carries them over both supports and '
            'anchors them Ld into each landing, so that row is satisfied by S1 '
            'and is not a second mark.',
      ],
    );
  }

  /// The least clear height between two flights that share a column.
  ///
  /// Flights alternate columns, so flight 1 and flight 3 are stacked. The
  /// soffit of the upper one, one waist below its own nosing line, against the
  /// nosing line of the lower one: that difference is what a head passes
  /// through, and the building code asks 2.10 m. With two flights nothing is
  /// stacked and the number is the storey's own headroom.
  static double stackedClearance(
    List<StairFlight> flights,
    StairInput base,
    StairSpaceResult space,
  ) {
    if (flights.length < 3) return space.headroomMm;
    final lower = flights[0];
    final upper = flights[2];
    final drop =
        base.thicknessMm / math.cos(upper.design.thetaDeg * math.pi / 180);
    final riser = space.riserMm;
    // Flight 3 starts one storey above flight 1, which is the whole rise.
    final startOfThird = space.riseMm - upper.risers * riser;
    var least = double.infinity;
    const steps = 40;
    for (var k = 0; k <= steps; k++) {
      final x = math.min(lower.spanMm, upper.spanMm) * k / steps;
      final lowerTop = x / lower.spanMm * (lower.risers * riser);
      final upperBottom =
          startOfThird + x / upper.spanMm * (upper.risers * riser);
      least = math.min(least, upperBottom - drop - lowerTop);
    }
    return least;
  }

  /// The steel a saw-tooth flight is built with, in its own five marks.
  ///
  /// The saw-tooth is not a waist slab with another weight rule. Its soffit
  /// falls to t2 at every riser, so its section is t_av = (t1 + t2) / 2, its
  /// main steel is counted per step rather than per metre, and every riser gets
  /// a pair of hangers holding the tooth. ECP 203-2025 has no stair clause at
  /// all: the areas come from the slab clauses the app designs the flight with,
  /// the counts and the 5 phi 8/m distribution come from the reference (pp.184,
  /// 187), and each row below says which of the two it is.
  static ({
    List<StairBarMark> marks,
    double asMain,
    double spacingMain,
    double asTop,
    double spacingTop,
    double asDist,
    double distDia,
    double spacingDist,
    List<StairCheck> checks,
  })
  _sawToothSteel({
    required StairInput base,
    required StairSpaceResult space,
    required StairResult design,
    required double ldMm,
    required double bendProjectionMm,
    required double landingMm,
    required StairResult landingDesign,
    required int flightCount,
  }) {
    final marks = <StairBarMark>[];
    final checks = <StairCheck>[];
    final designT = base.designThicknessMm;
    final goingM = space.treadMm / 1000;
    final barArea = math.pi * base.barMm * base.barMm / 4;
    final flightWidth = base.flightWidthM * 1000;
    final theta = math.atan2(space.riserMm, space.treadMm);
    final inclined = space.flightRunMm / math.cos(theta);
    final leg = math.min(ldMm, landingMm);

    // ---- T1: the main bars, two per step ---------------------------------
    // The reference counts two bars for every step, spread over the going, so
    // the spacing is half a going. The area that gives is compared against the
    // per-step area the engine computed for the same moment - one strip of one
    // going wide - so the count and the design judge the same strip.
    final asMain = 2 * barArea / goingM;
    final spacingMain = space.treadMm / 2;
    final mainCount = (flightWidth / spacingMain).ceil() + 1;
    // The same rule as S1, on the same bar shape: the legs run to the turns
    // the bar actually makes, not to the support face, and both bend
    // allowances come off the sum. A leg measured from the face puts the
    // inclined run above the landing soffit, which is a bar nobody can build.
    //
    // The bend radius is recovered from the projection the caller computed
    // from it, so the two cannot drift apart, and the printed line is the
    // evidence: every term is printed and the cut is the sum of the printed
    // terms, not a second computation that happens to be nearby.
    final bendRadius = bendProjectionMm / math.tan(theta / 2);
    final turnInset =
        (designT - (base.coverMm + base.barMm / 2)) *
        (1 / math.cos(theta) - 1) /
        math.tan(theta);
    final legToTurn = leg + turnInset;
    final inclinedBetweenTurns = inclined - 2 * turnInset / math.cos(theta);
    final bendAllowance = 2 * (2 * bendProjectionMm - bendRadius * theta);
    final t1PrintedLegs = <double>[
      for (final v in [legToTurn, inclinedBetweenTurns, legToTurn])
        double.parse(v.toStringAsFixed(1)),
    ];
    final t1PrintedBend = double.parse(bendAllowance.toStringAsFixed(2));
    final t1Length =
        t1PrintedLegs[0] + t1PrintedLegs[1] + t1PrintedLegs[2] - t1PrintedBend;
    marks.add(
      StairBarMark(
        mark: 'T1',
        role: 'main bars, two per step, along the slope, into both landings',
        diameterMm: base.barMm,
        spacingMm: spacingMain,
        count: mainCount * flightCount,
        cutLengthMm: t1Length,
        shape: 'two cranks',
        position: 'bottom',
        areaPerMetre: asMain,
        source:
            'two bars per step, reference p.184; the area is the per-step '
            'moment of 6-2-1-1-1 to 6-2-1-3; Ld Eq 4-66 (4-50)',
        lengthBreakdown:
            '${t1PrintedLegs[0].toStringAsFixed(1)} + '
            '${t1PrintedLegs[1].toStringAsFixed(1)} + '
            '${t1PrintedLegs[2].toStringAsFixed(1)} '
            '- bend ${t1PrintedBend.toStringAsFixed(2)} = '
            '${t1Length.toStringAsFixed(1)}',
      ),
    );

    // ---- T2: top steel over each support ---------------------------------
    final asTop = math.max(asMain / 3, design.asMinPerMetreMm2);
    final spacingTop = _spacingFor(base.barMm, asTop, capMm: 200);
    final topCount = (flightWidth / spacingTop).ceil() + 1;
    final topLength =
        space.flightRunMm / 4 + landingMm / 4 + 2 * bendProjectionMm;
    marks.add(
      StairBarMark(
        mark: 'T2',
        role: 'top over the support, both ends',
        diameterMm: base.barMm,
        spacingMm: spacingTop,
        count: topCount * 2 * flightCount,
        cutLengthMm: topLength,
        shape: 'straight',
        position: 'top',
        areaPerMetre: _areaFor(base.barMm, spacingTop),
        source:
            'As/3 at the top face: engineering judgement for partial restraint, '
            'not a clause; L/4 each side, practice',
      ),
    );

    // ---- T3: distribution, across the flight ------------------------------
    // 5 phi 8 a metre is the reference's rule and it is a practice number: the
    // code's minimum for the section is 0.0015 b t_av, which passes it once t_av
    // is over 168 mm. Both are printed and the greater is used.
    final fivePhiEight = 5 * math.pi * 8 * 8 / 4;
    final codeMin = 0.0015 * 1000 * designT;
    final asDist = math.max(fivePhiEight, codeMin);
    const distDia = 8.0;
    final spacingDist = _spacingFor(distDia, asDist, capMm: 200);
    final distCount = (space.flightRunMm / spacingDist).ceil() + 1;
    marks.add(
      StairBarMark(
        mark: 'T3',
        role: 'distribution, across the flight',
        diameterMm: distDia,
        spacingMm: spacingDist,
        count: distCount * flightCount,
        cutLengthMm: flightWidth,
        shape: 'distribution',
        position: 'bottom',
        areaPerMetre: _areaFor(distDia, spacingDist),
        source:
            '5 phi 8 per metre, reference p.184 (practice); the greater of it '
            'and 0.0015 b t, 6-2-1-2-3',
      ),
    );

    // ---- T4: the hangers, two at every riser ------------------------------
    // The tooth hangs from the bar over it: without a hanger the riser face is
    // held by nothing but the concrete's own bond.
    const hangerDia = 10.0;
    final hangerArea = 2 * math.pi * hangerDia * hangerDia / 4;
    final hangerLength = designT - 2 * base.coverMm;
    marks.add(
      StairBarMark(
        mark: 'T4',
        role: 'hanger at each riser, two per step',
        diameterMm: hangerDia,
        spacingMm: space.treadMm,
        count: 2 * space.risersTotal,
        cutLengthMm: hangerLength,
        shape: 'hanger',
        position: 'bottom',
        areaPerMetre: hangerArea / goingM,
        source: tr('2 phi 10 per step, reference p.187 (practice)'),
      ),
    );

    // ---- T5: the landing's own bars ---------------------------------------
    final spacingLanding = _spacingFor(
      base.barMm,
      landingDesign.asProvided,
      capMm: 200,
    );
    final landingBars = (landingMm / spacingLanding).ceil() + 1;
    marks.add(
      StairBarMark(
        mark: 'T5',
        role: 'landing bottom, both ways',
        diameterMm: base.barMm,
        spacingMm: spacingLanding,
        count: landingBars * 2 * flightCount,
        cutLengthMm: landingMm + 2 * base.bearingMm,
        shape: 'straight',
        position: 'bottom',
        areaPerMetre: _areaFor(base.barMm, spacingLanding),
        source: tr(
          'one-way slab design on the landing span, 6-2-1-1-1 to 6-2-1-3',
        ),
      ),
    );

    // ---- the checks that only a saw-tooth has -----------------------------
    checks.add(
      StairCheck(
        name: 'Main steel per step',
        passes: 2 * barArea + 1e-6 >= design.asPerStepMm2,
        detail:
            '2 x ${base.barMm.round()} = ${(2 * barArea).toStringAsFixed(0)} '
            'mm2 for one step, ${design.asPerStepMm2.toStringAsFixed(0)} mm2 '
            'required for a step '
            '${space.treadMm.round()} mm wide',
        source:
            'two bars per step, reference p.184; the per-step moment is the '
            'engine\'s, 6-2-1-1-1 to 6-2-1-3',
      ),
    );
    checks.add(
      StairCheck(
        name: 'Distribution steel, saw-tooth',
        passes: _areaFor(distDia, spacingDist) + 1e-6 >= asDist,
        detail:
            '${_areaFor(distDia, spacingDist).toStringAsFixed(0)} mm2/m '
            'provided against the greater of '
            '${fivePhiEight.toStringAsFixed(0)} mm2/m (5 phi 8/m, reference '
            'p.184) and ${codeMin.toStringAsFixed(0)} mm2/m (0.0015 b t_av at '
            't_av ${designT.toStringAsFixed(0)} mm)',
        source: '0.0015 b t, 6-2-1-2-3; 5 phi 8/m is the reference\'s practice',
        tag: StairTag.codeVerified,
      ),
    );
    checks.add(
      StairCheck(
        name: 'Hangers at the risers',
        passes: hangerArea + 1e-6 >= 0.10 * design.asPerStepMm2,
        detail:
            '2 phi ${hangerDia.round()} = ${hangerArea.toStringAsFixed(0)} '
            'mm2 against ${(0.10 * design.asPerStepMm2).toStringAsFixed(0)} mm2 '
            '(a tenth of the step\'s main steel)',
        source: tr('2 phi 10 per step, reference p.187 (practice)'),
      ),
    );
    final hangerBend = bendDiameterFor(phiMm: hangerDia, fy: base.fy!);
    final hangerDepth = base.coverMm + hangerDia + hangerBend;
    checks.add(
      StairCheck(
        name: 'Hanger bend fits inside the tooth',
        passes: hangerDepth + 1e-6 <= designT,
        detail:
            '${hangerDepth.toStringAsFixed(0)} mm needed with cover, bar and a '
            '${hangerBend.toStringAsFixed(0)} mm bend, t_av '
            '${designT.toStringAsFixed(0)} mm',
        source: 'printed 4-52: D = 6 phi for a high-grade bar up to 25 mm',
      ),
    );
    checks.add(
      StairCheck(
        name: 'The tooth is thickest at the riser',
        passes: (base.toothRiserMm ?? 0) + 1e-6 >= (base.toothNoseMm ?? 0),
        detail:
            't1 ${(base.toothNoseMm ?? 0).toStringAsFixed(0)} mm at the nose, '
            't2 ${(base.toothRiserMm ?? 0).toStringAsFixed(0)} mm at the riser; '
            'the soffit falls to the riser and returns to the nose, so t2 is '
            'the deeper of the two',
        source: tr('the geometry of a saw-tooth soffit'),
      ),
    );

    return (
      marks: marks,
      asMain: asMain,
      spacingMain: spacingMain,
      asTop: asTop,
      spacingTop: spacingTop,
      asDist: asDist,
      distDia: distDia,
      spacingDist: spacingDist,
      checks: checks,
    );
  }

  static List<StairFlight> _designFlights(
    StairSpaceInput spaceInput,
    StairInput base,
    StairSpaceResult space,
  ) {
    // A cantilever is ONE flight: it is fixed at the floor and free at its other
    // end, so there is no landing to turn on and nothing to split it into. Its
    // length is the whole storey's run, and its waist follows from that length
    // (Lc/10), which is why a full-storey cantilever comes out thick: that is
    // the number the practice rule gives, printed rather than hidden by
    // splitting the flight in two.
    if (base.restraint == StairRestraint.cantilever) {
      final risers = math.max(2, space.totalRisers);
      final span = (risers - 1) * space.treadMm;
      var thickness = base.designThicknessMm;
      StairResult designFor(double t) => StairEngine.run(
        base.copyWith(
          goingMm: space.treadMm,
          riserMm: space.riserMm,
          goingsPerFlight: risers - 1,
          centrelineMm: span,
          thicknessMm: t,
        ),
      );
      var design = designFor(thickness);
      final entered = thickness;
      if (base.type != StairType.sawTooth &&
          base.thicknessMode == StairThicknessMode.auto &&
          design.minThicknessMm > thickness) {
        thickness = design.minThicknessMm.ceilToDouble();
        design = designFor(thickness);
      }
      return [
        StairFlight(
          index: 1,
          risers: risers,
          spanMm: span,
          design: design,
          isWorst: true,
          thicknessMm: thickness,
          thicknessRaisedFromMm: thickness > entered ? entered : null,
        ),
      ];
    }
    final spans = <double>[];
    if (space.layout == StairLayout.straight) {
      spans.add(space.flightRunMm);
    } else {
      for (final n in space.risersPerFlight) {
        spans.add((n - 1) * space.treadMm);
      }
    }
    // A stair that does not fit its opening has no flights in the space
    // result, but it still has risers and a going, and the screen has to be
    // able to show why it does not fit. One flight of the risers it needs is
    // the design that refusal is about; without this the screen throws instead
    // of printing the refusal.
    if (spans.isEmpty) {
      spans.add((math.max(1, space.totalRisers - 1)) * space.treadMm);
    }
    final worstSpan = spans.reduce(math.max);
    // One flight governs, even when two spans are equal: a badge on both says
    // nothing about which one the marks were cut for.
    var worstTaken = false;

    final out = <StairFlight>[];
    for (var k = 0; k < spans.length; k++) {
      final span = spans[k];
      final risers =
          space.layout == StairLayout.straight || space.risersPerFlight.isEmpty
          ? space.totalRisers
          : space.risersPerFlight[k];
      var thickness = base.designThicknessMm;
      StairResult designFor(double t) => StairEngine.run(
        base.copyWith(
          goingMm: space.treadMm,
          riserMm: space.riserMm,
          goingsPerFlight: math.max(1, risers - 1),
          centrelineMm: span + base.bearingMm,
          thicknessMm: t,
        ),
      );
      var design = designFor(thickness);
      final entered = thickness;
      // Auto: the flight gets the thickness it needs, never less than his. One
      // re-run is enough, because the minimum comes from the span, not from t.
      // Manual: nothing is replaced, and a waist under the minimum comes back
      // failing from the engine with the number it needs.
      if (base.type != StairType.sawTooth &&
          base.thicknessMode == StairThicknessMode.auto &&
          design.minThicknessMm > thickness) {
        thickness = design.minThicknessMm.ceilToDouble();
        design = designFor(thickness);
      }
      final governs = !worstTaken && (span - worstSpan).abs() < 1e-6;
      if (governs) worstTaken = true;
      out.add(
        StairFlight(
          index: k + 1,
          risers: risers,
          spanMm: span,
          design: design,
          isWorst: governs,
          thicknessMm: thickness,
          thicknessRaisedFromMm: thickness > entered ? entered : null,
        ),
      );
    }
    return out;
  }

  /// The spacing that gives at least [asRequired] mm²/m with [diaMm] bars,
  /// rounded down to 5 mm so the steel never comes out short, and capped.
  static double _spacingFor(
    double diaMm,
    double asRequired, {
    double capMm = 200,
  }) {
    if (asRequired <= 0) return capMm;
    final area = math.pi * diaMm * diaMm / 4;
    final exact = 1000 * area / asRequired;
    final stepped = (exact / 5).floor() * 5.0;
    return math.min(capMm, math.max(50.0, stepped));
  }

  /// The least change that develops [ldMm] from the bearing, in one model.
  ///
  /// The check and this answer have to judge the same rule, or the message
  /// tells an engineer to build something the check still fails. The old
  /// version added 8 phi to the available length and judged it against the
  /// straight Ld, while the check compared the plain bearing-plus-support
  /// against 0.75 Ld: two rules, one message. A 90 degree hook develops a
  /// tension bar in 0.75 Ld (table 4-7), so 0.75 Ld is the length to cover
  /// and nothing is added to the concrete.
  static String _smallestFix({
    required double bearing,
    required double support,
    required double ldMm,
    required double ldHookedMm,
  }) {
    // The support width that just covers the hooked length, rounded up to the
    // next 10 mm so the answer is a dimension a shutter can be set to.
    final withHook = (math.max(0, ldHookedMm - bearing) / 10).ceil() * 10.0;
    final plain = (math.max(0, ldMm - bearing) / 10).ceil() * 10.0;
    final short = ldHookedMm - (bearing + support);
    final hookSpare = bearing + withHook - ldHookedMm;
    return 'a ${withHook.round()} mm support with a 90 deg hook '
        '(${(bearing + withHook).round()} mm, ${hookSpare.round()} mm spare), '
        'the support growing ${(withHook - support).round()} mm. The hook on '
        'the ${support.round()} mm support leaves it ${short.round()} mm short, '
        'and with no hook the support would have to be ${plain.round()} mm.';
  }

  static double _areaFor(double diaMm, double spacingMm) =>
      1000 * (math.pi * diaMm * diaMm / 4) / spacingMm;
}
