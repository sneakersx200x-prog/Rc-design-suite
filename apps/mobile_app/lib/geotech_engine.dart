// Geotechnical inputs, the foundation the soil recommends, and the pile types
// with their capacity arithmetic.
//
// What the code covers, and what it does not. The Egyptian concrete code
// ECP 203-2025 carries the structural design of foundations - footing moments,
// punching, minimum steel - but it carries no geotechnical clauses: allowable
// bearing capacity, settlement, and the skin friction or end bearing of a pile
// live in the geotechnical code ECP 202, which this project does not have.
// Nothing in this file is presented as a clause of 203. Every soil number is an
// input taken from the borehole report, and every coefficient the report does
// not give is labelled أصل هندسي - an engineering basis the user can see and
// change - never a code value.
//
// So the recommendation below is a decision procedure over the inputs, with its
// reasons printed: which soil is under the founding level, how much load the
// ground will take, where the water is, and whether the footings fit. It is a
// recommendation with a reason per rule, and the user can overrule it.

import 'dart:convert';
import 'dart:math' as math;

import 'l10n.dart';

/// The soil classes a report names. No parameter ranges hang off a class: the
/// report's own numbers are the inputs, and nothing here guesses a φ or a cu
/// from a name.
/// Who gave the allowable bearing pressure. The number is only as good as its
/// source, and the source is printed beside it: a value read off a borehole
/// report, a value the engineer typed, or an assumption the app is standing on.
/// The one place a pair of sentences is chosen for the language on screen.
///
/// A twin that has not been written yet falls back to the Arabic. An empty row
/// reads as "there is nothing to say", which is a different and worse claim
/// than "this one is not translated yet", and it is the failure mode this
/// helper exists to make impossible.
String inLang({required bool arabic, required String ar, String? en}) =>
    arabic ? ar : (en ?? ar);

enum QAllSource { report, user, assumed }

extension QAllSourceText on QAllSource {
  String get labelAr => switch (this) {
    QAllSource.report => tr('from the soil report'),
    QAllSource.user => tr('entered by the engineer'),
    QAllSource.assumed => tr('an assumption, not from the report'),
  };

  String get labelEn => switch (this) {
    QAllSource.report => 'from the soil report',
    QAllSource.user => 'entered by the engineer',
    QAllSource.assumed => 'an assumption, not from the report',
  };
}

enum SoilKind { gravel, sand, siltySand, clay, siltyClay, rock, fill }

extension SoilKindText on SoilKind {
  String get labelAr => switch (this) {
    SoilKind.gravel => tr('gravel'),
    SoilKind.sand => tr('sand'),
    SoilKind.siltySand => tr('silty sand'),
    SoilKind.clay => tr('clay'),
    SoilKind.siltyClay => tr('silty clay'),
    SoilKind.rock => tr('rock'),
    SoilKind.fill => tr('fill'),
  };

  /// The name the printed sheet uses, which is English only.
  String get labelEn => switch (this) {
    SoilKind.gravel => 'gravel',
    SoilKind.sand => 'sand',
    SoilKind.siltySand => 'silty sand',
    SoilKind.clay => 'clay',
    SoilKind.siltyClay => 'silty clay',
    SoilKind.rock => 'rock',
    SoilKind.fill => 'fill',
  };

  /// Cohesive soils take an undrained strength; the rest take a friction angle.
  bool get cohesive => this == SoilKind.clay || this == SoilKind.siltyClay;
}

class SoilLayer {
  const SoilLayer({
    required this.fromM,
    required this.toM,
    required this.kind,
    this.sptN = 0,
    this.cuKpa = 0,
    this.phiDeg = 0,
    this.gammaKnm3 = 0,
    this.qAllKpa = 0,
    this.qAllSource = QAllSource.user,
    this.description = '',
  });

  final double fromM, toM;
  final SoilKind kind;

  /// Standard penetration blow count, as the report gives it.
  final int sptN;

  /// Undrained shear strength, kPa. Cohesive layers only.
  final double cuKpa;

  /// Angle of internal friction, degrees. Granular layers only.
  final double phiDeg;

  /// Bulk unit weight, kN/m3.
  final double gammaKnm3;

  /// The allowable bearing pressure the report gives for this layer, kPa. Zero
  /// where the report gives none for the layer, and then the layer cannot
  /// govern the design pressure.
  final double qAllKpa;

  /// Who gave [qAllKpa]. The screen prints it beside the number; nothing here
  /// upgrades a typed value to a report value.
  final QAllSource qAllSource;
  final String description;

  double get thicknessM => toM - fromM;
}

class Borehole {
  const Borehole({
    required this.id,
    required this.xM,
    required this.yM,
    required this.gwtDepthM,
    required this.layers,
    this.groundLevelM = 0,
    this.isSample = false,
  });

  /// True where this hole is the screen's sample profile, not the site.
  ///
  /// A sample that computes is a site that is not his: the recommendation, the
  /// founding pressure and the pile capacity all run off these layers, so a
  /// sample hole that is designed from prints a plausible design for ground
  /// nobody surveyed. Nothing designs while any hole here is a sample; the
  /// flag clears the moment he edits a layer of it.
  final bool isSample;

  final String id;
  final double xM, yM;

  /// Depth to the water table below ground level, m. Zero means the water is at
  /// the surface.
  final double gwtDepthM;
  final List<SoilLayer> layers;

  /// The level of the ground surface, in metres, as the report gives it.
  /// Depths are measured down from here, so a layer's level is this minus
  /// its depth. Zero means the report's levels are not entered yet, and the
  /// screen says so rather than printing 0.00 as a level.
  final double groundLevelM;

  bool get hasLevel => groundLevelM != 0;

  /// The level of a depth below this hole's ground surface.
  double levelOf(double depthM) => groundLevelM - depthM;

  double get bottomM => layers.isEmpty
      ? 0
      : layers.map((l) => l.toM).reduce((a, b) => a > b ? a : b);

  SoilLayer? layerAt(double depthM) {
    for (final l in layers) {
      if (depthM >= l.fromM && depthM < l.toM) return l;
    }
    return null;
  }
}

/// What the design should actually use as the allowable bearing pressure, and
/// where it came from.
///
/// A single flat pressure for the whole site is wrong wherever a weaker layer
/// sits under one corner: the footing is designed on the weakest ground it
/// bears on, not on the average. This reads the layer each borehole has at the
/// founding level and takes the lowest pressure among them, naming the borehole
/// and the layer it came from. Where no layer carries a pressure, the flat input
/// is used and the answer says so rather than pretending a layer decided it.
class BearingAtFounding {
  const BearingAtFounding({
    required this.qAllKpa,
    required this.source,
    required this.boreholeId,
    required this.layer,
    required this.layerFromM,
    required this.layerToM,
    required this.fromLayers,
    required this.note,
    this.noteEn,
    this.qAllSource = QAllSource.user,
  });

  /// The same note in the language the sheet is being read in.
  final String? noteEn;

  String noteIn({required bool arabic}) =>
      inLang(arabic: arabic, ar: note, en: noteEn);

  final double qAllKpa;

  /// 'layer' where a layer decided it, 'flat' where the flat input was used.
  final String source;
  final String boreholeId;
  final SoilKind? layer;
  final double layerFromM, layerToM;
  final bool fromLayers;

  /// Who gave the pressure the design is using, carried through so the footing
  /// screen can print it.
  final QAllSource qAllSource;
  final String note;
}

BearingAtFounding bearingAtFounding(
  List<Borehole> boreholes,
  double foundingDepthM, {
  double flatQAllKpa = 0,
}) {
  var best = double.infinity;
  String bestHole = '';
  SoilKind? bestKind;
  var bestFrom = 0.0;
  var bestTo = 0.0;
  var bestSource = QAllSource.user;

  for (final b in boreholes) {
    final l = b.layerAt(foundingDepthM);
    if (l == null) continue;
    if (l.qAllKpa <= 0) continue;
    if (l.qAllKpa < best) {
      best = l.qAllKpa;
      bestHole = b.id;
      bestKind = l.kind;
      bestFrom = l.fromM;
      bestTo = l.toM;
      bestSource = l.qAllSource;
    }
  }

  if (best.isFinite) {
    return BearingAtFounding(
      qAllKpa: best,
      source: 'layer',
      boreholeId: bestHole,
      layer: bestKind,
      layerFromM: bestFrom,
      layerToM: bestTo,
      fromLayers: true,
      qAllSource: bestSource,
      note:
          'الحاكم: ${bestKind?.labelAr ?? ''} في الجسة $bestHole من '
          '${bestFrom.toStringAsFixed(1)} لـ ${bestTo.toStringAsFixed(1)} م، '
          'q_all = ${best.toStringAsFixed(0)} kPa (${bestSource.labelAr})',
      noteEn:
          'Governing: ${bestKind?.labelEn ?? ''} in borehole $bestHole from '
          '${bestFrom.toStringAsFixed(1)} to ${bestTo.toStringAsFixed(1)} m, '
          'q_all = ${best.toStringAsFixed(0)} kPa (${bestSource.labelEn})',
    );
  }

  return BearingAtFounding(
    qAllKpa: flatQAllKpa,
    source: 'flat',
    boreholeId: '',
    layer: null,
    layerFromM: 0,
    layerToM: 0,
    fromLayers: false,
    qAllSource: QAllSource.user,
    note: flatQAllKpa > 0
        ? 'مفيش q_all لكل طبقة في الجسات، فالتصميم على ${flatQAllKpa.toStringAsFixed(0)} kPa '
              'المُدخلة كرقم واحد — وده مش بيشوف طبقة ضعيفة تحت'
        : 'مفيش q_all لكل طبقة ولا رقم واحد مُدخل، فمفيش ضغط تصميم',
    noteEn: flatQAllKpa > 0
        ? 'No layer carries its own q_all, so the design uses the one number '
              'entered, ${flatQAllKpa.toStringAsFixed(0)} kPa - and that does not '
              'see a weak layer underneath'
        : 'No layer carries its own q_all and no single number is entered, so '
              'there is no design pressure',
  );
}

/// What came back from the project's borehole text, and whether anything went
/// wrong reading it.
///
/// The three states are different and must not be collapsed into one empty list:
/// no boreholes entered yet is a choice, boreholes that failed to parse are lost
/// data, and boreholes that parsed are the site. A design that falls back to a
/// flat pressure because the text would not parse has to say which of the three
/// it is in.
class BoreholesRead {
  const BoreholesRead({required this.holes, this.error = '', this.errorEn});

  final List<Borehole> holes;

  /// The same failure in the language the screen is being read in.
  final String? errorEn;

  String errorIn({required bool arabic}) =>
      inLang(arabic: arabic, ar: error, en: errorEn);

  /// Empty where the read succeeded. Otherwise the failure, in the reader's own
  /// words, so the screen can show it rather than a bare empty list.
  final String error;

  bool get failed => error.isNotEmpty;
  bool get none => !failed && holes.isEmpty;
  bool get hasHoles => !failed && holes.isNotEmpty;
}

/// The boreholes as the project keeps them: a bare list, or the screen's object
/// with the list inside it.
BoreholesRead readBoreholes(String raw) {
  if (raw.trim().isEmpty) return const BoreholesRead(holes: []);
  try {
    final decoded = jsonDecode(raw);
    final list = decoded is Map
        ? (decoded['holes'] as List? ?? const [])
        : decoded as List;
    final out = <Borehole>[];
    for (final h in list) {
      final hm = h as Map<String, dynamic>;
      final layers = <SoilLayer>[];
      for (final l in (hm['layers'] as List? ?? const [])) {
        final lm = l as Map<String, dynamic>;
        layers.add(
          SoilLayer(
            fromM: (lm['from'] as num).toDouble(),
            toM: (lm['to'] as num).toDouble(),
            kind:
                SoilKind.values[(lm['kind'] as num).toInt().clamp(
                  0,
                  SoilKind.values.length - 1,
                )],
            sptN: (lm['spt'] as num?)?.toInt() ?? 0,
            cuKpa: (lm['cu'] as num?)?.toDouble() ?? 0,
            phiDeg: (lm['phi'] as num?)?.toDouble() ?? 0,
            gammaKnm3: (lm['gamma'] as num?)?.toDouble() ?? 0,
            qAllKpa: (lm['qAll'] as num?)?.toDouble() ?? 0,
          ),
        );
      }
      final layerError = _layerOrderError(hm['id'] as String? ?? 'BH', layers);
      if (layerError != null) {
        return BoreholesRead(
          holes: const [],
          error: layerError.ar,
          errorEn: layerError.en,
        );
      }
      out.add(
        Borehole(
          id: hm['id'] as String? ?? 'BH',
          xM: (hm['x'] as num?)?.toDouble() ?? 0,
          yM: (hm['y'] as num?)?.toDouble() ?? 0,
          gwtDepthM: (hm['gwt'] as num?)?.toDouble() ?? 0,
          groundLevelM: (hm['groundLevel'] as num?)?.toDouble() ?? 0,
          isSample: hm['isSample'] == true,
          layers: layers,
        ),
      );
    }
    return BoreholesRead(holes: out);
  } catch (e) {
    return BoreholesRead(holes: const [], error: '$e');
  }
}

/// طبقات الجسة لازم تتقري من فوق لتحت، من منسوب 0، من غير فجوة ولا تراكب.
///
/// التكرار مسموح: رملة فوق طفلة ورملة تحتها حقيقة جيولوجية، والترتيب هو اللي
/// بيفرّق بينهم. اللي مش مسموح إن رقمين يتساوا أو الطبقة تبدأ من غير ما اللي
/// فوقها تخلص. لو ده حصل، الأرقام بتتشال من الفحص بالكامل بدل ما المحرك
/// ياخد طبقة غلط ويطلع تصميم شكله صح.
({String ar, String en})? _layerOrderError(
  String holeId,
  List<SoilLayer> layers,
) {
  if (layers.isEmpty) return null;
  final sorted = [...layers]..sort((a, b) => a.fromM.compareTo(b.fromM));
  if (sorted.first.fromM != 0) {
    return (
      ar:
          'الجسة $holeId: الطبقة الأولى بتبدأ من '
          '${sorted.first.fromM.toStringAsFixed(2)} م مش من منسوب 0. '
          'اكتب الطبقات من سطح الأرض لتحت، من غير فجوة في الأول.',
      en:
          'Borehole $holeId: the first layer starts at '
          '${sorted.first.fromM.toStringAsFixed(2)} m, not at level 0. Write the '
          'layers from the ground surface down, with no gap at the top.',
    );
  }
  for (var i = 1; i < sorted.length; i++) {
    final prev = sorted[i - 1];
    final cur = sorted[i];
    if (cur.fromM < prev.toM) {
      return (
        ar:
            'الجسة $holeId: الطبقة ${i + 1} بتبدأ من '
            '${cur.fromM.toStringAsFixed(2)} م واللي قبلها بتخلص عند '
            '${prev.toM.toStringAsFixed(2)} م، يعني في تراكب. '
            'عدّل الحدين لحد ما يتقابلوا.',
        en:
            'Borehole $holeId: layer ${i + 1} starts at '
            '${cur.fromM.toStringAsFixed(2)} m and the one above ends at '
            '${prev.toM.toStringAsFixed(2)} m, so they overlap. Change the two '
            'bounds until they meet.',
      );
    }
    if (cur.fromM > prev.toM) {
      return (
        ar:
            'الجسة $holeId: في فجوة من '
            '${prev.toM.toStringAsFixed(2)} لـ ${cur.fromM.toStringAsFixed(2)} م. '
            'كل طبقة لازم تبدأ من عند نهاية اللي فوقها.',
        en:
            'Borehole $holeId: there is a gap from '
            '${prev.toM.toStringAsFixed(2)} to ${cur.fromM.toStringAsFixed(2)} m. '
            'Every layer has to start where the one above ends.',
      );
    }
  }
  return null;
}

/// Where two boreholes disagree about the ground at the same level.
///
/// Not an error and not a refusal: two holes a few metres apart can honestly
/// log different boundaries, and the engineer is the one who decides which one
/// governs. But a design that reads one hole never shows him the disagreement,
/// so the sheet says it plainly, with no tolerance number invented for it: the
/// kind each hole has at the other's boundary depth, named.
List<String> layerDisagreementNotes(List<Borehole> holes) =>
    layerDisagreementNotesIn(holes, arabic: true);

List<String> layerDisagreementNotesIn(
  List<Borehole> holes, {
  required bool arabic,
}) {
  if (holes.length < 2) return const [];
  final seen = <String>{};
  final notes = <String>[];
  final notesEn = <String>[];
  for (final a in holes) {
    for (final layer in a.layers) {
      final d = layer.toM;
      if (d <= 0) continue;
      for (final b in holes) {
        if (identical(a, b)) continue;
        final there = b.layerAt(d - 0.01);
        if (there == null) continue;
        if (there.kind == layer.kind) continue;
        final pair = [a.id, b.id]..sort();
        final key = '${pair.join('|')}@${d.toStringAsFixed(2)}';
        if (!seen.add(key)) continue;
        notes.add(
          'الجسة ${a.id} عند ${d.toStringAsFixed(2)} م: ${layer.kind.labelAr}، '
          'والجسة ${b.id} عند نفس المنسوب: ${there.kind.labelAr} — '
          'الجستان مش متفقين، راجع أنهي واحدة تحكم قبل ما تعتمد.',
        );
        notesEn.add(
          'Borehole ${a.id} at ${d.toStringAsFixed(2)} m: ${layer.kind.labelEn}, '
          'and borehole ${b.id} at the same level: ${there.kind.labelEn} - the '
          'two holes disagree, check which one governs before it is used.',
        );
      }
    }
  }
  return arabic ? notes : notesEn;
}

/// A sanity note on a bearing pressure the engineer typed, not a design check.
///
/// The figures are returned apart from the explanation so the screen can paint
/// the numbers in the fault colour and the sentence in grey, the way the
/// seismic box does.
///
/// The allowable pressure under a cohesive layer cannot be an order of
/// magnitude above what the layer can carry before it fails: undrained
/// capacity runs at 5-6 times cu, so ten times cu is past every reading of it.
/// The sheet does not compute bearing capacity (code 202 is not in hand), so
/// this only says the two numbers on the sheet disagree - the engineer decides
/// which one is wrong.
({String figures, String explanation, String explanationEn})? qAllSanityNote(
  SoilLayer layer,
) {
  if (layer.qAllKpa <= 0 || layer.cuKpa <= 0) return null;
  final ratio = layer.qAllKpa / layer.cuKpa;
  if (ratio <= 10) return null;
  final q = layer.qAllKpa.toStringAsFixed(0);
  final cu = layer.cuKpa.toStringAsFixed(0);
  return (
    figures: 'q_all = $q kPa ÷ cu = $cu kPa = ${ratio.toStringAsFixed(0)}',
    explanation:
        'قدرة الانهيار للتربة المتماسكة في حدود 5–6 أضعاف cu، '
        'فالرقم ده مش معقول. راجع الرقم أو الوحدة.',
    explanationEn:
        'The bearing capacity of cohesive soil is typically 5-6 times cu, so this '
        'number is not plausible. Check the number or the unit.',
  );
}

/// The holes alone, for callers that do not need to tell the three states
/// apart. Anything that designs from the result should use [readBoreholes].
List<Borehole> decodeBoreholes(String raw) => readBoreholes(raw).holes;

enum FoundationKind { isolated, combined, raft, piles }

extension FoundationKindText on FoundationKind {
  /// The English name, for the sheet.
  String get labelEn => switch (this) {
    FoundationKind.isolated => 'isolated footings',
    FoundationKind.combined => 'combined footings',
    FoundationKind.raft => 'raft',
    FoundationKind.piles => 'piles',
  };

  String get labelAr => switch (this) {
    FoundationKind.isolated => tr('separate footings'),
    FoundationKind.combined => tr('combined footing'),
    FoundationKind.raft => tr('raft'),
    FoundationKind.piles => tr('piles'),
  };
}

/// One line of the reasoning. [source] is where the number or the rule comes
/// from: a borehole report input, an engineering rule, or a clause - and there
/// is no clause for any of this in 203.
class FoundationReason {
  const FoundationReason(this.text, this.source, {this.textEn, this.sourceEn});

  final String text;
  final String source;

  /// The same reason in the language the sheet is being read in. Null where
  /// the English has not been written yet, and then the Arabic is shown
  /// rather than an empty row - a missing translation must not read as a
  /// missing reason.
  final String? textEn;
  final String? sourceEn;

  String textIn({required bool arabic}) =>
      inLang(arabic: arabic, ar: text, en: textEn);

  String sourceIn({required bool arabic}) =>
      inLang(arabic: arabic, ar: source, en: sourceEn);
}

class FoundationInputs {
  const FoundationInputs({
    required this.boreholes,
    required this.foundingDepthM,
    required this.allowableBearingKpa,
    this.totalServiceLoadKN = 0,
    this.planAreaM2 = 0,
    this.columnSpacingM = 0,
    this.columnCount = 0,
    this.influenceDepthM = 2.0,
  });

  final List<Borehole> boreholes;

  /// The founding level the user is designing to, below ground, m.
  final double foundingDepthM;

  /// From the borehole report or the plate load test. Never computed here.
  final double allowableBearingKpa;

  /// Sum of service column loads, kN. Optional: without it the area check is
  /// skipped rather than guessed.
  final double totalServiceLoadKN;

  /// The building footprint, m2. Optional, same rule.
  final double planAreaM2;

  /// Centre distance between the closest two columns, m. Optional.
  final double columnSpacingM;

  /// How many columns the load is spread over. Optional: without it the
  /// combined-footing check is skipped rather than guessed.
  final int columnCount;

  /// How far below the founding level the soil still matters for this check, m.
  final double influenceDepthM;
}

class FoundationRecommendation {
  const FoundationRecommendation({
    required this.kind,
    required this.reasons,
    required this.rejected,
    required this.gwtDepthM,
    required this.bearingLayer,
    required this.requiredAreaM2,
    required this.areaFraction,
    this.columnLoadNote = '',
  });

  final FoundationKind kind;
  final List<FoundationReason> reasons;

  /// One line per foundation that was considered and not chosen, with why.
  final List<FoundationReason> rejected;
  final double gwtDepthM;
  final SoilLayer? bearingLayer;

  /// Total footing area the load needs at the allowable pressure, m2. Zero when
  /// the load or the pressure is missing.
  final double requiredAreaM2;

  /// That area as a fraction of the footprint. Zero when either is missing.
  final double areaFraction;
  final String columnLoadNote;

  /// True where the recommendation is standing on no borehole at all. The
  /// screen prints this as an assumption rather than letting a design look
  /// like it came from a report.
  bool get onAssumption => bearingLayer == null;

  String get assumptionLine => assumptionLineIn(arabic: true);

  /// The same sentence in the language the sheet is being read in.
  String get assumptionLineEn => assumptionLineIn(arabic: false);

  /// A recommendation only exists where there are boreholes, so the sentence
  /// this returns is the one about a level that reads no layer - not the one
  /// about having no boreholes at all. It used to say "no boreholes are
  /// entered" while the screen listed the boreholes beside it, which is a
  /// sentence about a different situation than the one on the page.
  String assumptionLineIn({required bool arabic}) => arabic
      ? 'فيه جسات على المشروع، بس منسوب التأسيس واقع تحت آخر طبقة مسجّلة، '
            'فمفيش طبقة استناد مقروءة عند المنسوب ده. التوصية مبنية على افتراض، '
            'ومش صالحة للاعتماد قبل ما تتحقق طبقة الاستناد من تقرير الجسات.'
      : 'Boreholes are on the project, but the founding level lies below the '
            'last recorded layer, so the level falls in no recorded layer. '
            'The recommendation stands on an assumption and is not valid for '
            'approval until the bearing layer is verified against the soil '
            'report.';

  /// The three facts that make this recommendation honest, once each.
  ///
  /// They are held as facts, not as sentences, so the Arabic and the English
  /// below are twins of the same three things rather than one being a
  /// translation of the other: a translation lags and drifts, and the sentence
  /// that tells a man his capacity is not a code clause is the last one that
  /// may drift.
  static const String factNoGeotechClauseAr = 'الكود ٢٠٣ مالوش بنود جيوتقنية';
  static const String factNoGeotechClauseEn =
      'this print of the code has no geotechnical clauses';
  static const String factIsCode202Ar = 'الكود ٢٠٢ هو اللي فيه، ومش متوفر';
  static const String factIsCode202En =
      'they live in code 202, which is not held';
  static const String factIsPracticeAr = 'التوصية أصل هندسي معلن، مش بند كود';
  static const String factIsPracticeEn =
      'the recommendation is a stated engineering basis, not a code clause';

  String get caveat => foundationCaveatIn(arabic: true);

  /// The same three facts, in the language the sheet is printed in.
  String get caveatEn => foundationCaveatIn(arabic: false);

  /// The caveat in the language the report is printed in.
  String caveatIn({required bool arabic}) => foundationCaveatIn(arabic: arabic);
}

/// The language the printed sheet is in, as one value.
///
/// The report has no language setting of its own yet - that is its own item -
/// so this is the single place the sheet's language is decided. When the
/// setting lands it changes this line and nothing else: both surfaces already
/// ask [foundationCaveatIn] for their sentence.
const bool kSheetIsArabic = false;

/// The recommendation's caveat in the language asked for, built from the three
/// facts the recommendation owns. One owner, two sentences: neither is a
/// translation of the other, and a fact changed on one side is a test failure.
String foundationCaveatIn({required bool arabic}) => arabic
    ? '${FoundationRecommendation.factNoGeotechClauseAr}: قدرة التحمل والهبوط '
          'واحتكاك الخوازيق في ${FoundationRecommendation.factIsCode202Ar}. '
          'كل أرقام التربة هنا مدخلات من تقرير الجسات، '
          'و${FoundationRecommendation.factIsPracticeAr} — وقابلة للتغيير منك.'
    : 'Allowable bearing, settlement and pile friction: '
          '${FoundationRecommendation.factNoGeotechClauseEn} — '
          '${FoundationRecommendation.factIsCode202En}. Every soil number here '
          'is an input from the borehole report, and '
          '${FoundationRecommendation.factIsPracticeEn}, open to your change.';

/// True where any soil on the sheet is the app's sample rather than the site.
bool soilIsSample(List<Borehole> holes) => holes.any((b) => b.isSample);

/// The one sentence a sample soil earns. It names what is wrong and what makes
/// it right, because the screen it appears on is the first one he opens.
const String kSampleSoilRefusalAr =
    'التربة اللي على الشاشة عيّنة، مش موقعك — مفيش تصميم عليها. '
    // Every Latin token inside the Arabic sentence carries its own isolate,
    // or the closing bracket of the list lands on the wrong side of the
    // line: an unisolated run is laid out left to right, and the bracket
    // after it goes with the run instead of with the sentence.
    'الطبقات لسه عيّنة لحد ما تعدّل بيانات طبقة '
    '(النوع، من/إلى، \u2066SPT\u2069، \u2066cu\u2069 أو \u2066φ\u2069، \u2066q_all\u2069) '
    'أو تضيف جستك؛ منسوب الأرض ومنسوب المياه لوحدهم مش بيخلّوا التربة بتاعتك، '
    'لأنهم مش بيقولوا حاجة عن مقاومتها.';

/// The sample sentence in the language the screen is being read in.
const String kSampleSoilRefusalEn =
    'The soil on this screen is a sample, not your site, so nothing is '
    'designed on it. The layers stay a sample until you change a layer\'s '
    'data (kind, from/to, SPT, cu or φ, q_all) or add your own borehole. The '
    'ground level and the water level alone do not make the soil yours: they '
    'say nothing about its strength.';

/// The one sentence an empty sheet earns, for the same reason as the sample's:
/// a type on no ground is a type on somebody else's ground.
const String kNoSoilRefusalAr =
    'مفيش جسات على المشروع — مفيش توصية ومفيش تصميم. ضيف جسة واكتب طبقاتها من '
    'تقرير الجسات، وساعتها بس يبدأ التصميم.';

const String kNoSoilRefusalEn =
    'No boreholes are entered on the project: no recommendation and no design. '
    'Add one and '
    'write its layers from the soil report, and only then does the design '
    'start.';

/// The sentence a sheet earns when the level reads no layer at all: below the
/// last recorded layer, or inside a gap between two. It is not a refusal about
/// the soil and not a recommendation on an assumption - it is the app saying
/// it will not answer from missing data.
String noLayerAtFoundingRefusal({
  required bool arabic,
  required double foundingDepthM,
  required double layersEndM,
  bool inGap = false,
}) => inGap
    ? (arabic
          ? 'مفيش طبقة مسجّلة عند منسوب التأسيس '
                '${foundingDepthM.toStringAsFixed(2)} م — المنسوب واقع في فجوة بين '
                'الطبقات المسجّلة. التوصية التلقائية مش هتطلع على غياب بيانات: '
                'كمّل الفجوة أو صحّح المنسوب.'
          : 'No layer is recorded at the founding level of '
                '${foundingDepthM.toStringAsFixed(2)} m - the level falls in a gap '
                'between the recorded layers. The automatic recommendation is '
                'withheld rather than drawn from missing data: fill the gap, or '
                'correct the level.')
    : (arabic
          ? 'مفيش طبقة مسجّلة عند منسوب التأسيس '
                '${foundingDepthM.toStringAsFixed(2)} م — الطبقات بتنتهي عند '
                '${layersEndM.toStringAsFixed(2)} م. التوصية التلقائية مش هتطلع على '
                'غياب بيانات: مدّد الطبقات لمنسوب التأسيس أو صحّح المنسوب.'
          : 'No layer is recorded at the founding level of '
                '${foundingDepthM.toStringAsFixed(2)} m - the layers end at '
                '${layersEndM.toStringAsFixed(2)} m. The automatic recommendation '
                'is withheld rather than drawn from missing data: extend the '
                'layers to the founding level, or correct the level.');

/// The sentence a sheet earns when the soil is his but the level is not: the
/// bearing layer is *read off the founding level*, so without one there is no
/// layer to name, and 2 m used to stand in for it and pick one anyway.
const String kNoFoundingRefusalAr =
    'منسوب التأسيس مش مدخل — التوصية متوقفة عليه، لأن طبقة الاستناد هي اللي عند '
    'المنسوب ده. اكتب عمق التأسيس من رسومات المشروع أو من قرار المهندس، وساعتها '
    'بس تطلع التوصية.';

const String kNoFoundingRefusalEn =
    'The founding level is not entered, and the recommendation waits on it: '
    'the bearing layer is the one at that level. Write the founding depth from '
    'the project\'s drawings or from the engineer\'s decision, and only then '
    'does the recommendation appear.';

/// The rules, in order, first match wins. Each rule states its own basis so the
/// screen can print it beside the result.
///
/// Null where there is no soil at all, and null where the soil is the sample: a
/// recommendation is a judgement about a site, and there is no site yet. It
/// used to answer with a type on an assumption in both cases, and an assumption
/// and a site look the same at the point of use - the screen refused above it,
/// but the engine is the source, and the next reader would have found a ready
/// recommendation standing on ground nobody entered.
FoundationRecommendation? recommendFoundation(FoundationInputs i) {
  if (i.boreholes.isEmpty) return null;
  if (soilIsSample(i.boreholes)) return null;
  // No founding level, no layer to read: the whole verdict is read off this
  // depth, so a default here is a verdict about another foundation.
  if (i.foundingDepthM <= 0) return null;
  final reasons = <FoundationReason>[];
  final rejected = <FoundationReason>[];
  final gwt = i.boreholes.isEmpty
      ? 0.0
      : i.boreholes.map((b) => b.gwtDepthM).reduce((a, b) => a < b ? a : b);

  // The layer each borehole has at the founding level, and the worst of them.
  final bearingLayers = <SoilLayer>[];
  for (final b in i.boreholes) {
    final l = b.layerAt(i.foundingDepthM);
    if (l != null) bearingLayers.add(l);
  }
  final bearing = bearingLayers.isEmpty ? null : bearingLayers.first;
  // No layer at the founding depth is no soil at the founding depth, and the
  // absence of a record is not a record of good ground. A level below the last
  // layer, or a gap between two, used to fall through to "there is no weak
  // layer under the founding level" and come back as an isolated footing: a
  // sufficiency verdict on ground nobody described, printed beside a capacity.
  // The automatic recommendation is withheld instead. The screen and the sheet
  // name the missing layer; nothing designs on the gap.
  if (bearing == null) return null;

  // Any weak soil inside the influence depth below the founding level: soft
  // clay, loose sand, or fill.
  var weakBelow = false;
  var weakText = '';
  var weakTextEn = '';
  for (final b in i.boreholes) {
    for (final l in b.layers) {
      if (l.fromM >= i.foundingDepthM + i.influenceDepthM) continue;
      if (l.toM <= i.foundingDepthM) continue;
      final softClay = l.kind.cohesive && l.cuKpa > 0 && l.cuKpa < 25;
      final looseSand = !l.kind.cohesive && l.sptN > 0 && l.sptN < 5;
      final isFill = l.kind == SoilKind.fill;
      if (softClay || looseSand || isFill) {
        weakBelow = true;
        weakText = softClay
            ? 'طفلة لينة cu ${l.cuKpa.toStringAsFixed(0)} kPa في الجسة ${b.id} عند '
                  '${l.fromM.toStringAsFixed(1)}–${l.toM.toStringAsFixed(1)} م'
            : looseSand
            ? 'تربة سائبة SPT ${l.sptN} في الجسة ${b.id} عند '
                  '${l.fromM.toStringAsFixed(1)}–${l.toM.toStringAsFixed(1)} م'
            : 'ردم في الجسة ${b.id} عند ${l.fromM.toStringAsFixed(1)}–'
                  '${l.toM.toStringAsFixed(1)} م';
        weakTextEn = softClay
            ? 'soft clay cu ${l.cuKpa.toStringAsFixed(0)} kPa in borehole '
                  '${b.id} at ${l.fromM.toStringAsFixed(1)}-${l.toM.toStringAsFixed(1)} m'
            : looseSand
            ? 'loose soil SPT ${l.sptN} in borehole ${b.id} at '
                  '${l.fromM.toStringAsFixed(1)}-${l.toM.toStringAsFixed(1)} m'
            : 'fill in borehole ${b.id} at ${l.fromM.toStringAsFixed(1)}-'
                  '${l.toM.toStringAsFixed(1)} m';
        break;
      }
    }
    if (weakBelow) break;
  }

  // [bearing] is not null past the guard above.
  final rockAtFounding = bearing.kind == SoilKind.rock;

  final requiredArea = i.allowableBearingKpa > 0 && i.totalServiceLoadKN > 0
      ? i.totalServiceLoadKN / i.allowableBearingKpa
      : 0.0;
  final areaFraction = requiredArea > 0 && i.planAreaM2 > 0
      ? requiredArea / i.planAreaM2
      : 0.0;

  FoundationKind kind;
  if (rockAtFounding) {
    kind = FoundationKind.isolated;
    reasons.add(
      FoundationReason(
        'الصخر عند منسوب التأسيس ${i.foundingDepthM.toStringAsFixed(1)} م — قدرة تحمل عالية '
            'وهبوط صغير، فالقواعد المنفصلة كافية',
        'مدخل من تقرير الجسات',
        textEn:
            'Rock at the founding level, ${i.foundingDepthM.toStringAsFixed(1)} m - '
            'high bearing capacity and small settlement, so isolated footings '
            'are adequate',
        sourceEn: 'Input from the soil report',
      ),
    );
  } else if (i.allowableBearingKpa > 0 && i.allowableBearingKpa < 100) {
    kind = FoundationKind.piles;
    reasons.add(
      FoundationReason(
        'قدرة التحمل المسموحة ${i.allowableBearingKpa.toStringAsFixed(0)} kPa أقل من ١٠٠ kPa — '
            'الطبقة السطحية مش شايلة المنشأ، والخوازيق بتنقل الحمل لطبقة أعمق',
        'أصل هندسي: حد ١٠٠ kPa للتحول للخوازيق',
        textEn:
            'Allowable bearing pressure ${i.allowableBearingKpa.toStringAsFixed(0)} kPa '
            'is below 100 kPa - the surface layer cannot carry the structure, and '
            'piles take the load down to a deeper layer',
        sourceEn: 'Engineering basis: the 100 kPa line for going to piles',
      ),
    );
  } else if (weakBelow) {
    kind = FoundationKind.piles;
    reasons.add(
      FoundationReason(
        'طبقة ضعيفة تحت منسوب التأسيس: $weakText — الهبوط هو اللي بيحكم مش الإجهاد',
        'مدخل من تقرير الجسات',
        textEn:
            'A weak layer under the founding level: $weakTextEn - settlement '
            'governs, not stress',
        sourceEn: 'Input from the soil report',
      ),
    );
  } else if (areaFraction > 0.5) {
    kind = FoundationKind.raft;
    reasons.add(
      FoundationReason(
        'المساحة المطلوبة ${requiredArea.toStringAsFixed(0)} م² = '
            '${(areaFraction * 100).toStringAsFixed(0)}٪ من مسقط المنشأ — القواعد هتتلامس، واللبشة '
            'توزّع الحمل على المساحة كلها',
        'أصل هندسي: حد ٥٠٪ من المسقط',
        textEn:
            'The required area, ${requiredArea.toStringAsFixed(0)} m2, is '
            '${(areaFraction * 100).toStringAsFixed(0)}% of the footprint - the '
            'footings would touch, and the raft spreads the load over the whole '
            'area',
        sourceEn: 'Engineering basis: the 50% of footprint line',
      ),
    );
  } else if (i.columnSpacingM > 0 && requiredArea > 0 && i.columnCount > 0) {
    // A square footing per column at this pressure, against the column spacing:
    // when two footings would come within half a metre, they are poured as one.
    final perFootingSide = math.sqrt(requiredArea / i.columnCount);
    if (perFootingSide > 0 && i.columnSpacingM - perFootingSide < 0.5) {
      kind = FoundationKind.combined;
      reasons.add(
        FoundationReason(
          'ضلع القاعدة ${perFootingSide.toStringAsFixed(2)} م مقابل بحر '
              '${i.columnSpacingM.toStringAsFixed(2)} م — القاعدتين هيقربوا من بعض أقل من ٠٫٥ م، '
              'فتتصبوا مشتركة',
          'أصل هندسي: حد ٠٫٥ م بين قاعدتين',
          textEn:
              'The footing side, ${perFootingSide.toStringAsFixed(2)} m, against a '
              'bay of ${i.columnSpacingM.toStringAsFixed(2)} m - the two footings '
              'would come within 0.5 m of each other, so they are poured '
              'together',
          sourceEn: 'Engineering basis: the 0.5 m between two footings',
        ),
      );
    } else {
      kind = FoundationKind.isolated;
      reasons.add(
        FoundationReason(
          'قدرة التحمل ${i.allowableBearingKpa.toStringAsFixed(0)} kPa والمساحة المطلوبة '
              '${requiredArea.toStringAsFixed(0)} م² (${(areaFraction * 100).toStringAsFixed(0)}٪ من '
              'المسقط) — القواعد المنفصلة شايلة ومفيش تلامس',
          'أصل هندسي: حد ٥٠٪ من المسقط',
          textEn:
              'Allowable bearing pressure ${i.allowableBearingKpa.toStringAsFixed(0)} kPa '
              'and a '
              'required area of ${requiredArea.toStringAsFixed(0)} m2 '
              '(${(areaFraction * 100).toStringAsFixed(0)}% of the footprint) - '
              'isolated footings carry it and no two of them touch',
          sourceEn: 'Engineering basis: the 50% of footprint line',
        ),
      );
    }
  } else {
    kind = FoundationKind.isolated;
    reasons.add(
      FoundationReason(
        i.allowableBearingKpa > 0
            ? 'قدرة التحمل ${i.allowableBearingKpa.toStringAsFixed(0)} kPa كافية لقواعد منفصلة، '
                  'ومفيش طبقة ضعيفة تحت منسوب التأسيس'
            : 'قدرة التحمل مش مُدخلة، فالتوصية مبنية على نوع التربة بس — دخّل القدرة من تقرير '
                  'الجسات وارجع للنتيجة',
        'أصل هندسي',
        textEn: i.allowableBearingKpa > 0
            ? 'Bearing ${i.allowableBearingKpa.toStringAsFixed(0)} kPa is enough '
                  'for isolated footings, and there is no weak layer under the '
                  'founding level'
            : 'The bearing capacity is not entered, so the recommendation rests '
                  'on the soil kind alone - enter the capacity from the soil '
                  'report and come back to the result',
        sourceEn: 'Engineering basis',
      ),
    );
  }

  // Water: it never decides the type on its own, but it changes the excavation
  // and it is part of why a raft or piles is preferred on a wet site.
  if (gwt <= i.foundingDepthM + 0.5) {
    reasons.add(
      FoundationReason(
        'منسوب المياه الجوفية ${gwt.toStringAsFixed(1)} م عند أو فوق منسوب التأسيس '
            '${i.foundingDepthM.toStringAsFixed(1)} م — الحفر هيحتاج نزح، وده بيرجّح ${kind.labelAr} '
            'في التكلفة',
        'مدخل من تقرير الجسات',
        textEn:
            'Groundwater at ${gwt.toStringAsFixed(1)} m, at or above the founding '
            'level of ${i.foundingDepthM.toStringAsFixed(1)} m - the excavation '
            'will need dewatering, which makes ${kind.labelEn} the cheaper choice',
        sourceEn: 'Input from the soil report',
      ),
    );
  }

  // Why not the others, so the recommendation is a choice and not an assertion.
  for (final other in FoundationKind.values) {
    if (other == kind) continue;
    rejected.add(
      FoundationReason(
        _whyNot(other, kind, i, areaFraction, weakBelow, gwt).$1,
        'أصل هندسي',
        textEn: _whyNot(other, kind, i, areaFraction, weakBelow, gwt).$2,
        sourceEn: 'Engineering basis',
      ),
    );
  }

  return FoundationRecommendation(
    kind: kind,
    reasons: reasons,
    rejected: rejected,
    gwtDepthM: gwt,
    bearingLayer: bearing,
    requiredAreaM2: requiredArea,
    areaFraction: areaFraction,
  );
}

/// Why a foundation type was left out: the Arabic and the English of one
/// sentence, returned together so neither can drift from the other.
(String, String) _whyNot(
  FoundationKind other,
  FoundationKind chosen,
  FoundationInputs i,
  double areaFraction,
  bool weakBelow,
  double gwt,
) => switch (other) {
  FoundationKind.isolated =>
    areaFraction > 0.5
        ? (
            'منفصلة: المساحة المطلوبة بتاخد ${(areaFraction * 100).toStringAsFixed(0)}٪ من المسقط، '
                'فالقواعد هتتلامس',
            'Isolated: the required area takes '
                '${(areaFraction * 100).toStringAsFixed(0)}% of the footprint, so '
                'the footings would touch',
          )
        : weakBelow
        ? (
            'منفصلة: الطبقة الضعيفة تحت منسوب التأسيس بتخلي الهبوط هو اللي يحكم',
            'Isolated: the weak layer under the founding level makes settlement '
                'the governing check',
          )
        : (
            'منفصلة: مقبولة كبديل لو التربة عند التأسيس أقوى من اللي في التقرير',
            'Isolated: acceptable instead, if the soil at the founding level is '
                'stronger than the report says',
          ),
  FoundationKind.combined =>
    i.columnSpacingM > 0
        ? (
            'مشتركة: بتحل تلامس قاعدتين، ومفيش تلامس محسوب على بحر '
                '${i.columnSpacingM.toStringAsFixed(2)} م',
            'Combined: it settles two footings touching, and no contact is '
                'computed over a bay of ${i.columnSpacingM.toStringAsFixed(2)} m',
          )
        : (
            'مشتركة: محتاجة بحر الأعمدة المُدخل عشان تتحسب',
            'Combined: it needs the column bay entered before it can be computed',
          ),
  FoundationKind.raft =>
    areaFraction > 0
        ? (
            'لبشة: المساحة المطلوبة ${(areaFraction * 100).toStringAsFixed(0)}٪ من المسقط، '
                'أقل من حد اللبشة (٥٠٪)',
            'Raft: the required area is '
                '${(areaFraction * 100).toStringAsFixed(0)}% of the footprint, '
                'under the raft line (50%)',
          )
        : (
            'لبشة: محتاجة الحمل الكلي ومسقط المنشأ عشان تتحسب',
            'Raft: it needs the total load and the footprint before it can be '
                'computed',
          ),
  FoundationKind.piles =>
    gwt > 0 && i.allowableBearingKpa >= 100
        ? (
            'خوازيق: القدرة عند التأسيس ${i.allowableBearingKpa.toStringAsFixed(0)} kPa '
                'والمياه عند ${gwt.toStringAsFixed(1)} م — مش محتاجة خوازيق، وهي أغلى',
            'Piles: the capacity at the founding level is '
                '${i.allowableBearingKpa.toStringAsFixed(0)} kPa with water at '
                '${gwt.toStringAsFixed(1)} m - no piles needed, and they cost more',
          )
        : (
            'خوازيق: أغلى حل، ومفيش سبب في المدخلات يفرضها',
            'Piles: the most expensive answer, and nothing in the inputs asks '
                'for it',
          ),
};

// ---------------------------------------------------------------------------
// Piles. The types are the ones Egyptian practice builds and the ones a pile
// schedule names. ECP 203 does not name them: the type is construction, and its
// capacity arithmetic is geotechnical.
// ---------------------------------------------------------------------------

enum PileType {
  boredCastInSitu,
  drivenPrecast,
  underReamed,
  franki,
  microPile,
  cfa,
}

class PileTypeInfo {
  const PileTypeInfo({
    required this.type,
    required this.labelAr,
    required this.labelEn,
    required this.shaftMinMm,
    required this.shaftMaxMm,
    required this.alpha,
    required this.k,
    required this.bulb,
    required this.casing,
    required this.construction,
    required this.useAr,
    this.constructionEn,
    this.useEn,
  });

  final PileType type;
  final String labelAr;
  final String labelEn;

  /// The construction sentence and the use sentence, in both languages. The
  /// English is a twin, not a translation of the Arabic done at draw time.
  final String? constructionEn;
  final String? useEn;

  String constructionIn({required bool arabic}) =>
      inLang(arabic: arabic, ar: construction, en: constructionEn);

  String useIn({required bool arabic}) =>
      inLang(arabic: arabic, ar: useAr, en: useEn);

  /// The shaft range this type is built in, mm. Practical range, not a code
  /// limit.
  final double shaftMinMm, shaftMaxMm;

  /// Skin friction coefficient in clay, fs = alpha * cu. Engineering default,
  /// editable, replaced by the report's own value where it gives one.
  final double alpha;

  /// Lateral earth pressure coefficient in sand, fs = K * sigma'v * tan(delta).
  /// Engineering default, editable.
  final double k;

  /// True where the type forms an enlarged base at the toe.
  final bool bulb;

  /// True where the shaft is cased or formed by a driven tube.
  final bool casing;
  final String construction;
  final String useAr;
}

/// What the copy of the code holds about piles: shear and punching at the cap,
/// the pile reaction in shear, and the 5-diameter stirrup rule with a 2 m
/// minimum for seismic work. It holds no pile type, no capacity, no spacing and
/// no minimum pile reinforcement. Every number below is therefore practice, not
/// clause, and carries this label.
/// The toe pressure above which the pile is marked for review. It is a
/// practice check, not a code limit: the 203 print gives no cap for end
/// bearing in sand, so nothing here may silently reduce the number. The
/// value only decides whether the screen says «راجع الارتكاز».
const double kPileBaseReviewKpa = 10000;

const String kPileBasis =
    'الكود ٢٠٣ مفيهوش بند خوازيق: مفيش أنواع ولا سعة '
    'ولا مسافات ولا حد أدنى لتسليح الخازوق. اللي فيه بس قص وثقب الهامة، ورد فعل الخازوق في '
    'القص، وزيادة الكانات ٥Ø بحد أدنى ٢ م زلزالياً';

const String kPileBasisEn =
    'Code 203 has no pile clause: no types, no capacity, no spacing and no '
    'minimum pile reinforcement. What it does carry is shear and the punching of '
    'the cap, the pile reaction in shear, and the 5Ø stirrup increase with a 2 m '
    'minimum under seismic.';

/// Said where the tip lands outside every layer. The screen turns it into a
/// full sentence and the report prints it on its own, so it is named once.
const String kNoBearingLayerAr = 'مفيش طبقة عند القاعدة';
const String kNoBearingLayerEn = 'no layer at the pile tip';

String kNoBearingLayerIn({required bool arabic}) =>
    inLang(arabic: arabic, ar: kNoBearingLayerAr, en: kNoBearingLayerEn);

const Map<PileType, PileTypeInfo> pileTypes = {
  PileType.boredCastInSitu: PileTypeInfo(
    type: PileType.boredCastInSitu,
    labelAr: 'مصبوبة في المكان',
    labelEn: 'bored cast in situ',
    shaftMinMm: 400,
    shaftMaxMm: 1500,
    alpha: 0.45,
    k: 0.70,
    bulb: false,
    casing: false,
    construction:
        'حفر بالبريمة أو البكت ثم صب الخرسانة في الحفرة، وقد تُبطَّن مؤقتاً',
    constructionEn:
        'Drilled or augered, then concreted in the hole, with temporary casing '
        'where the ground needs it',
    useAr:
        'الأكثر شيوعاً في مصر؛ مناسبة للتربة الطينية والرملية وللأقطار الكبيرة',
    useEn:
        'The commonest pile in Egypt; suits clay, sand and the larger '
        'diameters',
  ),
  PileType.drivenPrecast: PileTypeInfo(
    type: PileType.drivenPrecast,
    labelAr: 'مدقوقة سابقة الصب',
    labelEn: 'driven precast',
    shaftMinMm: 250,
    shaftMaxMm: 600,
    alpha: 0.70,
    k: 1.00,
    bulb: false,
    casing: false,
    construction: 'خازوق خرساني سابق الصب يُدق بمطرقة، والتربة بتتضغط حواليه',
    constructionEn:
        'A precast concrete pile driven by hammer; the ground is compacted '
        'around it',
    useAr: 'تربة رملية أو متوسطة مفككة؛ بتزود الاحتكاك الجانبي بسبب الضغط',
    useEn:
        'Loose to medium sand; driving raises the skin friction by compacting '
        'the ground',
  ),
  PileType.underReamed: PileTypeInfo(
    type: PileType.underReamed,
    labelAr: 'مصبوبة بقاعدة موسّعة',
    labelEn: 'under-reamed',
    shaftMinMm: 300,
    shaftMaxMm: 600,
    alpha: 0.50,
    k: 0.75,
    bulb: true,
    casing: false,
    construction: 'حفر ثم توسيع القاعدة تحت الساق، وقد تتعدد القواعد على الطول',
    constructionEn:
        'Drilled, then the base is reamed out under the shaft; a shaft can carry '
        'more than one bulb',
    useAr: 'تربة طينية متماسكة؛ القاعدة الموسّعة بترفع الارتكاز بدون قطر كبير',
    useEn:
        'Stiff clay; the bulb raises the end bearing without a large diameter',
  ),
  PileType.franki: PileTypeInfo(
    type: PileType.franki,
    labelAr: 'فرانكي',
    labelEn: 'franki',
    shaftMinMm: 400,
    shaftMaxMm: 800,
    alpha: 0.60,
    k: 0.90,
    bulb: true,
    casing: true,
    construction: 'أنبوب مدقوق بقاعدة حصى مدكوكة، ثم صب مع سحب الأنبوب',
    constructionEn:
        'A driven tube with a compacted gravel plug, concreted as the tube is '
        'withdrawn',
    useAr: 'قاعدة موسّعة بترفع الارتكاز في التربة الطينية المتماسكة',
    useEn: 'A widened base raises the end bearing in stiff clay',
  ),
  PileType.microPile: PileTypeInfo(
    type: PileType.microPile,
    labelAr: 'ميكرو',
    labelEn: 'micro pile',
    shaftMinMm: 100,
    shaftMaxMm: 300,
    alpha: 0.55,
    k: 0.60,
    bulb: false,
    casing: true,
    construction: 'قطر صغير بغلاف أو حديد تسليح كامل الطول وحقن أسمنتي',
    constructionEn:
        'A small diameter with casing or full-length reinforcement, and a cement '
        'grout',
    useAr: 'مساحات ضيقة، تدعيم أساسات قائمة، وأحمال مركزة صغيرة',
    useEn:
        'Tight spaces, underpinning existing foundations, and small concentrated '
        'loads',
  ),
  PileType.cfa: PileTypeInfo(
    type: PileType.cfa,
    labelAr: 'بريمة مستمرة',
    labelEn: 'continuous flight auger',
    shaftMinMm: 400,
    shaftMaxMm: 1000,
    alpha: 0.50,
    k: 0.75,
    bulb: false,
    casing: false,
    construction: 'بريمة مستمرة تصب الخرسانة أثناء السحب، بدون تبطين مؤقت',
    constructionEn:
        'A continuous auger concretes as it is withdrawn, with no temporary '
        'casing',
    useAr: 'سرعة تنفيذ وبدون اهتزاز؛ مناسبة للتربة الرملية والطينية اللينة',
    useEn: 'Fast and vibration-free; suits sand and soft clay',
  ),
};

class PileInputs {
  const PileInputs({
    required this.type,
    required this.diameterMm,
    required this.lengthM,
    required this.layers,
    required this.gwtDepthM,
    this.deltaRatio = 0.75,
    this.nq = 30,
    this.qbCapKpa = 0,
    this.safetyFactor = 2.5,
    this.alphaOverride = 0,
    this.kOverride = 0,
  });

  final PileType type;
  final double diameterMm;
  final double lengthM;

  /// The layers the pile passes through, with their own depths.
  final List<SoilLayer> layers;
  final double gwtDepthM;

  /// delta = deltaRatio * phi for the sand skin friction. Engineering default.
  final double deltaRatio;

  /// Bearing capacity factor at the toe in sand. Engineering default.
  final double nq;

  /// A cap on the toe pressure, kPa. Zero means no cap is applied.
  final double qbCapKpa;
  final double safetyFactor;

  /// Where the report gives its own alpha or K, they replace the type default.
  final double alphaOverride;
  final double kOverride;
}

class PileLayerShare {
  const PileLayerShare({
    required this.fromM,
    required this.toM,
    required this.kind,
    required this.unitSkinKpa,
    required this.areaM2,
    required this.capacityKN,
  });

  final double fromM, toM;
  final SoilKind kind;
  final double unitSkinKpa;
  final double areaM2;
  final double capacityKN;
}

class PileCapacityResult {
  const PileCapacityResult({
    required this.info,
    required this.diameterMm,
    required this.lengthM,
    required this.baseAreaM2,
    required this.perimeterM,
    required this.baseUnitKpa,
    required this.baseKN,
    required this.skinKN,
    required this.ultimateKN,
    required this.allowableKN,
    required this.safetyFactor,
    required this.layers,
    required this.notes,
    this.notesEn = const [],
    this.review = false,
  });

  /// The same notes in the language the sheet is being read in. The two lists
  /// are built in the same branches, so their lengths match by construction;
  /// the guard test holds that.
  final List<String> notesEn;

  List<String> notesIn({required bool arabic}) => arabic
      ? notes
      : [
          for (var i = 0; i < notes.length; i++)
            inLang(arabic: false, ar: notes[i], en: _at(notesEn, i)),
        ];

  static String? _at(List<String> l, int i) => i < l.length ? l[i] : null;

  final PileTypeInfo info;
  final double diameterMm, lengthM;
  final double baseAreaM2, perimeterM;
  final double baseUnitKpa;
  final double baseKN, skinKN, ultimateKN, allowableKN;
  final double safetyFactor;
  final List<PileLayerShare> layers;
  final List<String> notes;

  /// True where the number is held up by an input the report has and the
  /// app does not: a sand layer with SPT and no friction angle, for one.
  /// The capacity is still printed, and it is printed as incomplete.
  final bool review;
}

/// What a total load needs: how many piles, how long, and where the tip lands.
///
/// The capacity it divides by is the same [pileCapacity] the card shows, at the
/// same type, diameter and layers - so the number of piles and the capacity are
/// never two different answers. Everything here is practice: no clause sets a
/// pile's capacity, and none sets the spacing or the group.
class PileGroupDesign {
  const PileGroupDesign({
    required this.totalLoadKN,
    required this.count,
    required this.perPileKN,
    required this.requiredLengthM,
    required this.tipDepthM,
    required this.tipLevelM,
    required this.bearingLayerAr,
    required this.bearingLayerEn,
    required this.maxLengthM,
    required this.maxAllowableKN,
    required this.feasible,
    required this.line,
    required this.warning,
    this.warningsEn = const [],
  });

  final double totalLoadKN;
  final int count;
  final double perPileKN;

  /// The shortest length whose capacity carries [perPileKN], in metres below
  /// the founding level. Where nothing carries it, this is the deepest the
  /// borehole goes and [feasible] is false.
  final double requiredLengthM;

  final double tipDepthM;
  final double tipLevelM;

  /// The layer the tip sits in, named, so a tip resting in fill is visible.
  final String bearingLayerAr;

  /// The same layer's name as the printed sheet says it.
  final String bearingLayerEn;

  final double maxLengthM;
  final double maxAllowableKN;
  final bool feasible;
  final String line;

  /// Empty where the design stands. Otherwise what has to change.
  final String warning;

  /// The same warnings in English, for the printed sheet: the pdf writer shapes
  /// no Arabic, so a warning that only exists in Arabic never reaches the report
  /// the technical office reads.
  final List<String> warningsEn;
}

PileGroupDesign pileGroup({
  required double totalLoadKN,
  required PileInputs base,
  required double foundingDepthM,
  required double boreholeBottomM,
  required double groundLevelM,
  double stepM = 0.5,
}) {
  final maxLengthM = (boreholeBottomM - foundingDepthM) > 0
      ? boreholeBottomM - foundingDepthM
      : 0.0;

  PileCapacityResult at(double lengthM) => pileCapacity(
    PileInputs(
      type: base.type,
      diameterMm: base.diameterMm,
      lengthM: lengthM,
      layers: base.layers,
      gwtDepthM: base.gwtDepthM,
      deltaRatio: base.deltaRatio,
      nq: base.nq,
      qbCapKpa: base.qbCapKpa,
      safetyFactor: base.safetyFactor,
      alphaOverride: base.alphaOverride,
      kOverride: base.kOverride,
    ),
  );

  // The count divides by the capacity at the length the engineer chose: that is
  // the pile he is going to drive, not the best case the borehole allows.
  final designCapacity = at(base.lengthM).allowableKN;
  final count = designCapacity <= 0
      ? 0
      : math.max(1, (totalLoadKN / designCapacity).ceil());
  final perPile = count == 0 ? 0.0 : totalLoadKN / count;

  // The shortest pile that would carry its share. Reported, not applied: the
  // length stays the engineer's.
  var length = maxLengthM;
  for (var l = stepM; l <= maxLengthM + 1e-9; l += stepM) {
    if (at(l).allowableKN >= perPile - 1e-9) {
      length = l;
      break;
    }
  }

  final designLayer = _layerAtDepth(base.layers, foundingDepthM + base.lengthM);
  final tipDepth = foundingDepthM + length;
  final tipLevel = groundLevelM - tipDepth;
  final bearingLayerAr = designLayer?.kind.labelAr ?? kNoBearingLayerAr;
  final bearingLayerEnName = designLayer?.kind.labelEn ?? kNoBearingLayerEn;

  String n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  final line = count == 0
      ? 'مفيش سعة عند الطول المكتوب — مفيش عدد يتقال'
      : '${n(totalLoadKN)} kN على ${n(count.toDouble())} خازوق = '
            '${n(perPile)} kN للخازوق. الطول اللي بيشيل النصيب ده ${n(length)} م '
            'تحت منسوب التأسيس (قاعدة على منسوب ${n(tipLevel)})';

  final warnings = <String>[];
  final warningsEn = <String>[];
  if (count == 0) {
    warnings.add(
      'السعة عند الطول المكتوب صفر، فمفيش عدد: النوع أو الطول أو الطبقات '
      'ناقصة مدخل. الرقم مش تصميم',
    );
    warningsEn.add(
      'The capacity at the entered length is zero, so no count is reported: the '
      'type, the length or the layers are missing an input.',
    );
  }
  // The tip must not rest in a layer weaker than one the pile already passed
  // through: that is a pile founded on the wrong stratum, and it is the case
  // that looks fine on a capacity line and fails on site.
  if (designLayer != null) {
    double score(SoilLayer l) =>
        l.kind.cohesive ? l.cuKpa : (l.kind == SoilKind.rock ? 400 : l.phiDeg);
    final tipScore = score(designLayer);
    SoilLayer? stronger;
    for (final l in base.layers) {
      if (l.toM > foundingDepthM + base.lengthM + 1e-9) break;
      if (l.fromM < foundingDepthM - 1e-9) continue;
      if (score(l) > tipScore * 1.2) stronger = l;
    }
    if (stronger != null) {
      warnings.add(
        'قاعدة الخازوق في ${designLayer.kind.labelAr}، وهي أضعف من '
        '${stronger.kind.labelAr} اللي فوقها (${n(stronger.fromM)}–'
        '${n(stronger.toM)} م) — الخازوق اخترق الطبقة الأقوى وارتكز على '
        'الأضعف. الأفضل توقف الخازوق في الطبقة الأقوى أو تغيّر القطر',
      );
      warningsEn.add(
        'The tip rests in ${designLayer.kind.labelEn}, weaker than the '
        '${stronger.kind.labelEn} above it (${n(stronger.fromM)}-'
        '${n(stronger.toM)} m): the pile passes through the stronger stratum '
        'and bears on the weaker one.',
      );
    }
  }
  if (designLayer != null && designLayer.kind == SoilKind.fill) {
    warnings.add(
      'قاعدة الخازوق واقعة في ${designLayer.kind.labelAr} — الارتكاز في ردم مش '
      'ارتكاز، والطول لازم يزيد لحد طبقة حاملة',
    );
    warningsEn.add(
      'The tip rests in fill: fill is not a bearing stratum, and the pile has '
      'to reach the layer below it.',
    );
  }
  if (designLayer != null &&
      designLayer.kind.cohesive &&
      designLayer.cuKpa <= 0) {
    warnings.add(
      'الطبقة اللي فيها القاعدة (${designLayer.kind.labelAr}) من غير c_u، '
      'فالارتكاز محسوب على صفر — إدخل c_u من التقرير',
    );
    warningsEn.add(
      'The layer at the tip has no undrained strength, so the end bearing is '
      'zero: enter c_u from the report.',
    );
  }

  return PileGroupDesign(
    totalLoadKN: totalLoadKN,
    count: count,
    perPileKN: perPile,
    requiredLengthM: length,
    tipDepthM: tipDepth,
    tipLevelM: tipLevel,
    bearingLayerAr: bearingLayerAr,
    bearingLayerEn: bearingLayerEnName,
    maxLengthM: maxLengthM,
    maxAllowableKN: at(maxLengthM).allowableKN,
    feasible: count > 0,
    line: line,
    warning: warnings.join(' · '),
    warningsEn: warningsEn,
  );
}

PileCapacityResult pileCapacity(PileInputs i) {
  final info = pileTypes[i.type]!;
  final d = i.diameterMm / 1000.0;
  final area = math.pi * d * d / 4;
  final perimeter = math.pi * d;
  final alpha = i.alphaOverride > 0 ? i.alphaOverride : info.alpha;
  final k = i.kOverride > 0 ? i.kOverride : info.k;

  final notes = <String>[
    kPileBasis,
    'الاحتكاك والارتكاز أصل هندسي — الكود ٢٠٣ مالوش بنود خوازيق، والكود ٢٠٢ مش متوفر',
    'معاملات النوع افتراضية قابلة للتعديل، وتُستبدل بقيم تقرير الجسات لو '
        'أعطاها: α ${alpha.toStringAsFixed(2)} و K ${k.toStringAsFixed(2)}',
  ];
  final notesEn = <String>[
    kPileBasisEn,
    'Skin friction and end bearing rest on an engineering basis: code 203 has '
        'no pile clauses, and code 202 is not available',
    'The type factors are defaults and can be changed; the soil report\'s '
        'values replace them where it gives them: α '
        '${alpha.toStringAsFixed(2)} and K ${k.toStringAsFixed(2)}',
  ];

  final shares = <PileLayerShare>[];
  var sigmaV = 0.0;
  var skin = 0.0;
  var review = false;

  // A layer with no unit weight has no vertical stress, so its skin and the
  // toe pressure over it are short - the same shape as a sand layer with SPT
  // and no phi, and it is said out loud for the same reason.
  final noGamma = i.layers.where((l) => l.gammaKnm3 <= 0).toList();
  if (noGamma.isNotEmpty) {
    review = true;
    notes.add(
      'طبقة ${noGamma.map((l) => '${l.fromM.toStringAsFixed(1)}–'
          '${l.toM.toStringAsFixed(1)} م').join('، ')}: مفيش γ (وزن الحجم)، '
      'والإجهاد الرأسي فيها اتحسب صفر، فالاحتكاك والارتكاز ناقصين — إدخل γ '
      'من تقرير الجسات قبل ما تعتمد الرقم',
    );
    notesEn.add(
      'Layer ${noGamma.map((l) => '${l.fromM.toStringAsFixed(1)}-'
          '${l.toM.toStringAsFixed(1)} m').join(', ')}: no γ (unit weight), so '
      'the vertical stress in it is taken as zero and both the skin friction and '
      'the end bearing are underestimated - enter γ from the soil report before '
      'the '
      'number is used',
    );
  }

  for (final l in i.layers) {
    final from = math.max(l.fromM, 0.0);
    final to = math.min(l.toM, i.lengthM);
    if (to <= from) continue;
    final h = to - from;
    final midDepth = (from + to) / 2;

    // Effective vertical stress at mid-depth, with the water below the table
    // taking buoyancy.
    sigmaV = _sigmaV(i.layers, midDepth, i.gwtDepthM);

    double unitSkin;
    if (l.kind.cohesive) {
      unitSkin = alpha * l.cuKpa;
    } else if (l.kind == SoilKind.rock) {
      unitSkin = 0;
    } else {
      final delta = i.deltaRatio * l.phiDeg * math.pi / 180.0;
      unitSkin = k * sigmaV * math.tan(delta);
      if (l.phiDeg <= 0) {
        // SPT alone is not a friction angle here. The skin comes out zero, and
        // a zero that looks like a result is the thing to refuse - except in
        // fill, where zero skin is the ordinary reading and not a gap.
        if (l.kind == SoilKind.fill) {
          notes.add(
            'طبقة الردم من ${from.toStringAsFixed(1)} لـ'
            '${to.toStringAsFixed(1)} م مش داخلة في الاحتكاك (صفر) — عادةً، '
            'ولو عايزها تتحسب إدخل φ',
          );
          notesEn.add(
            'The fill layer from ${from.toStringAsFixed(1)} to '
            '${to.toStringAsFixed(1)} m is left out of the skin friction (zero) - '
            'that is the ordinary reading, and entering φ counts it',
          );
        } else {
          review = true;
          notes.add(
            'طبقة ${l.kind.labelAr} من ${from.toStringAsFixed(1)} لـ'
            '${to.toStringAsFixed(1)} م: ${l.sptN > 0 ? 'فيها SPT = ${l.sptN} بس مفيش φ' : 'مفيش φ ولا SPT'}. '
            'الاحتكاك فيها اتحسب صفر، والسعة أقل من الحقيقة — إدخل φ من التقرير '
            '(أو العلاقة اللي التقرير استخدمها) قبل ما تعتمد الرقم',
          );
          notesEn.add(
            'Layer ${l.kind.labelEn} from ${from.toStringAsFixed(1)} to '
            '${to.toStringAsFixed(1)} m: ${l.sptN > 0 ? 'SPT = ${l.sptN} but no φ' : 'no φ and no SPT'}. '
            'The skin friction in it is taken as zero and the capacity is '
            'underestimated - enter φ from the report (or the relation the report '
            'used) before the number is used',
          );
        }
      }
    }
    final shareArea = perimeter * h;
    final capacity = unitSkin * shareArea;
    skin += capacity;
    shares.add(
      PileLayerShare(
        fromM: from,
        toM: to,
        kind: l.kind,
        unitSkinKpa: unitSkin,
        areaM2: shareArea,
        capacityKN: capacity,
      ),
    );
  }

  // The toe sits in the layer that holds the pile's length.
  final toeLayer =
      _layerAtDepth(i.layers, i.lengthM) ??
      (i.layers.isEmpty ? null : i.layers.last);
  double baseUnit = 0;
  if (toeLayer != null) {
    final sigmaTip = _sigmaV(i.layers, i.lengthM, i.gwtDepthM);
    if (toeLayer.kind.cohesive) {
      baseUnit = 9.0 * toeLayer.cuKpa;
    } else if (toeLayer.kind == SoilKind.rock) {
      baseUnit = 0;
      notes.add(
        'الارتكاز على الصخر مش محسوب هنا: قدرة الصخر مدخل من تقرير الجسات، ومفيش رقم '
        'افتراضي يتكتب مكانه',
      );
      notesEn.add(
        'End bearing on rock is not computed here: the rock capacity is an input '
        'from the soil report, and no default value is substituted',
      );
    } else {
      baseUnit = i.nq * sigmaTip;
    }
    if (baseUnit > kPileBaseReviewKpa) {
      review = true;
      notes.add(
        'ارتكاز الوحدة ${baseUnit.toStringAsFixed(0)} kPa فوق '
        '${kPileBaseReviewKpa.toStringAsFixed(0)} kPa: مفيش سقف مطبّق، '
        'والرقم متساب زي ما هو — راجع الارتكاز مع تقرير الجسات '
        '(فحص ممارسة، مفيش بند)',
      );
      notesEn.add(
        'Unit end bearing ${baseUnit.toStringAsFixed(0)} kPa is over the '
        '${kPileBaseReviewKpa.toStringAsFixed(0)} kPa review line. No cap is '
        'applied and the value stands; check it against the soil report (a '
        'practice check, no clause)',
      );
    }
    if (i.qbCapKpa > 0 && baseUnit > i.qbCapKpa) {
      baseUnit = i.qbCapKpa;
      notes.add(
        'ضغط الارتكاز اتحدد بالسقف ${i.qbCapKpa.toStringAsFixed(0)} kPa',
      );
      notesEn.add(
        'The end bearing pressure is capped at '
        '${i.qbCapKpa.toStringAsFixed(0)} kPa',
      );
    }
  }

  final base = baseUnit * area;
  final ultimate = base + skin;
  final allowable = i.safetyFactor > 0 ? ultimate / i.safetyFactor : 0.0;

  if (i.diameterMm < info.shaftMinMm || i.diameterMm > info.shaftMaxMm) {
    notes.add(
      'القطر ${i.diameterMm.toStringAsFixed(0)} مم خارج المدى العملي للنوع '
      '(${info.shaftMinMm.toStringAsFixed(0)}–${info.shaftMaxMm.toStringAsFixed(0)} مم)',
    );
    notesEn.add(
      'The diameter ${i.diameterMm.toStringAsFixed(0)} mm is outside the '
      'practical range for the type '
      '(${info.shaftMinMm.toStringAsFixed(0)}-${info.shaftMaxMm.toStringAsFixed(0)} mm)',
    );
  }
  if (info.bulb) {
    notes.add(
      'النوع بقاعدة موسّعة: القدرة هنا محسوبة على قطر الساق، والقاعدة محتاجة حساب '
      'ارتكاز مستقل بعرضها',
    );
    notesEn.add(
      'The type carries a widened base: the capacity here is computed on the '
      'shaft diameter, and the base needs its own end bearing check at its width',
    );
  }

  return PileCapacityResult(
    review: review,
    info: info,
    diameterMm: i.diameterMm,
    lengthM: i.lengthM,
    baseAreaM2: area,
    perimeterM: perimeter,
    baseUnitKpa: baseUnit,
    baseKN: base,
    skinKN: skin,
    ultimateKN: ultimate,
    allowableKN: allowable,
    safetyFactor: i.safetyFactor,
    layers: shares,
    notes: notes,
    notesEn: notesEn,
  );
}

/// Effective vertical stress at a depth, with buoyant unit weight below the
/// water table. Missing unit weights fall back to 18 kN/m3 and the result says
/// so through [noteMissingGamma] when asked.
double _sigmaV(List<SoilLayer> layers, double depthM, double gwtDepthM) {
  var sigma = 0.0;
  for (final l in layers) {
    final from = l.fromM;
    final to = math.min(l.toM, depthM);
    if (to <= from) continue;
    // The layer's own unit weight, or nothing. This used to fall back to
    // 18 kN/m3, which is a plausible number for ground nobody weighed: the
    // vertical stress, the skin friction and the toe all came out looking like
    // a result. A layer with no gamma now contributes no stress, and
    // [pileCapacity] says so and marks the capacity short.
    final gamma = l.gammaKnm3;
    final above = math.max(0.0, math.min(to, gwtDepthM) - from);
    final below = math.max(0.0, to - math.max(from, gwtDepthM));
    sigma += gamma * above + (gamma - 9.81) * below;
  }
  return sigma;
}

SoilLayer? _layerAtDepth(List<SoilLayer> layers, double depthM) {
  for (final l in layers) {
    if (depthM > l.fromM && depthM <= l.toM) return l;
  }
  return null;
}
