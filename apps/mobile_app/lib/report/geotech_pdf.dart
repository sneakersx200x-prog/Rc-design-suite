// The foundation sheet: the borehole the design stands on, the pile the engineer
// chose, and what a total load needs of it.
//
// The warnings get their own block on this page. They are the two that fail on
// site - a tip in fill, and a tip resting in a layer weaker than one the pile
// already passed - and a warning that only appears on a screen never reaches the
// technical office that reads this sheet.
//
// English only, the rule every sheet in this set follows.

import 'package:pdf/widgets.dart' as pw;
import '../l10n.dart';

import 'dart:convert';

import '../app_state.dart';
import '../geotech_engine.dart';
import 'report_fonts.dart';
import 'doc_l10n.dart';
import 'report_shell.dart';
import 'set_pdf.dart';

class GeotechPdfReport {
  const GeotechPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.hole,
    required this.pile,
    required this.group,
    required this.isDemo,
    this.recommendation,
    this.chosenKind,
    this.chosenReason = '',
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final Borehole hole;
  final PileCapacityResult pile;
  final PileGroupDesign group;
  final bool isDemo;

  String _f(double v, int places) => v.toStringAsFixed(places);

  static String _pileName(PileType t) => switch (t) {
    PileType.boredCastInSitu => 'bored cast in situ',
    PileType.drivenPrecast => 'driven precast',
    PileType.underReamed => 'under-reamed',
    PileType.franki => 'Franki',
    PileType.microPile => 'micro pile',
    PileType.cfa => 'continuous flight auger',
  };

  /// The project's own boreholes and pile, or null where it has none: a sheet
  /// about a borehole that does not exist is worse than no sheet.
  static GeotechPdfReport? fromProject({
    required String lang,
    required String projectName,
    required String revision,
    required DateTime date,
    required bool isDemo,
  }) {
    final raw = AppState.instance.text('geotech', 'state', '');
    if (raw.trim().isEmpty) return null;
    final read = readBoreholes(raw);
    if (!read.hasHoles) return null;
    // A page about the screen's sample would be a page about ground nobody
    // surveyed, printed on the sheet that leaves the app and gets stamped.
    if (soilIsSample(read.holes)) return null;
    final hole = read.holes.first;
    Map<String, dynamic> m = const {};
    try {
      m = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      m = const {};
    }
    double num_(String k, double fallback) =>
        (m[k] as num?)?.toDouble() ?? fallback;
    final index = ((m['pileType'] as num?)?.toInt() ?? 0).clamp(
      0,
      PileType.values.length - 1,
    );
    final type = PileType.values[index];
    final inputs = PileInputs(
      type: type,
      diameterMm: num_('pileDiameterMm', 600),
      lengthM: num_('pileLengthM', 15),
      layers: hole.layers,
      gwtDepthM: hole.gwtDepthM,
      alphaOverride: num_('pileAlpha', 0),
      kOverride: num_('pileK', 0),
      safetyFactor: num_('pileFs', 2.5),
      nq: num_('pileNq', 30),
      qbCapKpa: num_('pileQbCap', 0),
    );
    final pile = pileCapacity(inputs);
    // No default: a sheet that names a bearing layer on a depth nobody entered
    // is a sheet about another foundation.
    final founding = num_('founding', 0);
    if (founding <= 0) return null;
    // The soil's own verdict, from the same engine call the screen makes.
    final recommendation = recommendFoundation(
      FoundationInputs(
        boreholes: read.holes,
        foundingDepthM: founding,
        allowableBearingKpa: num_('qAll', 0),
      ),
    );
    final chosenIndex = (m['chosenKind'] as num?)?.toInt();
    final chosenKind = chosenIndex == null
        ? null
        : FoundationKind.values[chosenIndex.clamp(
            0,
            FoundationKind.values.length - 1,
          )];
    final group = pileGroup(
      totalLoadKN: num_('pileTotalLoad', 0),
      base: inputs,
      foundingDepthM: founding,
      boreholeBottomM: hole.bottomM,
      groundLevelM: hole.groundLevelM,
    );
    return GeotechPdfReport(
      lang: lang,
      projectName: projectName,
      revision: revision,
      date: date,
      hole: hole,
      pile: pile,
      group: group,
      isDemo: isDemo,
      recommendation: recommendation,
      chosenKind: chosenKind,
      chosenReason: m['chosenReason'] as String? ?? '',
    );
  }

  /// The soil's verdict, the types it rejected, and the engineer's choice
  /// where he made one. Null where the project has no soil, so the page is
  /// not produced at all.
  final FoundationRecommendation? recommendation;
  final FoundationKind? chosenKind;
  final String chosenReason;

  /// This sheet on its own, for a test that wants to read what it drew.
  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '${docTr(lang, 'Foundation and piles')} — $projectName',
    );
    doc.addPage(page(f, doc, sheetCount: soilOnItsOwn ? 2 : 1));
    if (soilOnItsOwn) doc.addPage(soilPage(f, doc));
    return doc.save();
  }

  /// The recommendation's own caveat, in the language this sheet prints in.
  ///
  /// It comes from the engine's twin, not from a sentence written here: the
  /// sheet and the screen have to say the same three things, and the only way
  /// they cannot drift is one owner.
  static String get caveatLine => foundationCaveatIn(arabic: kSheetIsArabic);

  /// The line the sheet prints about its own basis, above every number.
  static const String basisLine =
      'The 2025 print has no pile chapter: no capacity clause, no spacings and no '
      'minimum pile reinforcement. The capacity on this sheet is an engineering '
      'practice calculation, stated as such, with its factors printed.';

  /// Layers one sheet carries before the soil profile is given a sheet of its
  /// own. Six: the sheet's other sections take about 400 pt of the 727 it has,
  /// and a layer row is about 14 pt, so six leaves room and twelve did not -
  /// measured, the twelve-layer page needed 578.7 pt and had 560.9.
  /// Six borehole layers beside the rest of the sheet.
  ///
  /// Measured on Foundation and piles, 2026-12-26: twelve layers needed 578.7 pt
  /// against 560.9; six leaves room, twelve does not.
  static const int layersPerPage = 6;

  /// True when the borehole has more layers than one sheet carries, so the
  /// profile prints on a sheet of its own instead of pushing the page over.
  bool get soilOnItsOwn => hole.layers.length > layersPerPage;

  /// The soil profile on a sheet of its own: the list that grows with the
  /// site, away from the numbers that do not.
  pw.Page soilPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 2,
    int sheetCount = 2,
  }) => ReportShell.page(
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    f: f,
    lang: lang,
    member: 'Foundation and piles (soil profile)',
    subtitle: 'Borehole ${hole.id} · the layers the capacity was taken from',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    documentTitle: 'Foundation and piles',
    showDrawing: false,
    drawing: (height) => pw.SizedBox(height: height),
    note:
        'Every layer here is the borehole log as entered, in the order it was '
        'entered, with the level the founding depth gives it. The capacity on '
        'the first sheet is the sum of these layers; nothing on this page is a '
        'design.',
    meta: [
      ('Hole', hole.id),
      ('Layers', '${hole.layers.length}'),
      ('Layers', '${hole.layers.length} of the log'),
    ],
    flow: [_soilSection(f)],
  );

  pw.Widget _soilSection(
    ReportFonts f,
  ) => ReportShell.section(f, lang, 'SOIL PROFILE', [
    for (final l in hole.layers)
      ReportShell.row(
        f,
        lang,
        '${l.kind.labelEn} ${_f(l.fromM, 1)}-${_f(l.toM, 1)} m',
        hole.hasLevel
            ? 'level ${_f(hole.levelOf(l.fromM), 2)} to ${_f(hole.levelOf(l.toM), 2)}'
            : 'level not entered',
        '',
        'SPT ${l.sptN} · '
            '${l.kind.cohesive ? 'cu ${_f(l.cuKpa, 0)} kPa' : 'phi ${_f(l.phiDeg, 0)}°'}',
        'REPORT',
      ),
  ]);

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final warnings = group.warningsEn;
    final flagged = group.warning.isNotEmpty || pile.review;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Foundation and piles',
      subtitle:
          'Borehole ${hole.id} · practice calculation, no pile clause in this print',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Foundation and piles',
      // The sheet is all table: the calculation is printed, there is nothing
      // to draw. The flag is the shell's own for that case.
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      // The caveat is a paragraph, not a value in a column: it sits with the
      // basis line, above the numbers, where a reader meets it before them.
      note: '$basisLine\n\n$caveatLine',
      meta: [
        ('Hole', hole.id),
        (
          'Pile',
          '${_pileName(pile.info.type)} φ${_f(pile.diameterMm, 0)} × '
              '${_f(pile.lengthM, 1)} m',
        ),
        ('Allowable', '${_f(pile.allowableKN, 0)} kN'),
        ('Status', flagged ? 'REVIEW' : 'PASS'),
      ],
      flow: [
        ReportShell.section(f, lang, 'BASIS', [
          ReportShell.row(
            f,
            lang,
            'Capacity source',
            // A cell is a value, not a paragraph: the whole sentence in here
            // broke a word on every line. The basis is the sheet's note.
            'engineering practice, not a clause',
            '',
            'see the note above',
            'PRACTICE',
          ),
        ]),
        if (recommendation != null)
          ReportShell.section(f, lang, 'FOUNDATION TYPE', [
            ReportShell.row(
              f,
              lang,
              'The soil recommends',
              recommendation!.kind.labelEn,
              '',
              'from the boreholes and the founding level',
              'PRACTICE',
            ),
            if (chosenKind != null && chosenKind != recommendation!.kind)
              ReportShell.row(
                f,
                lang,
                'The engineer chose',
                chosenKind!.labelEn,
                '',
                chosenReason.isEmpty
                    ? 'chosen against the recommendation, no reason entered'
                    : chosenReason,
                'YOUR CHOICE',
              ),
            for (final k in FoundationKind.values)
              if (k != recommendation!.kind)
                ReportShell.row(
                  f,
                  lang,
                  'Not ${k.labelEn}',
                  '',
                  '',
                  'rejected by the soil; the reason is on the screen',
                  'PRACTICE',
                ),
          ]),
        // The profile prints here while it fits, and on its own sheet when the
        // borehole has more layers than this page carries.
        if (!soilOnItsOwn) _soilSection(f),
        ReportShell.section(f, lang, 'PILE CAPACITY', [
          ReportShell.row(
            f,
            lang,
            'Base area',
            _f(pile.baseAreaM2, 3),
            'm²',
            'from diameter',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Shaft perimeter',
            _f(pile.perimeterM, 3),
            'm',
            'from diameter',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Unit end bearing',
            _f(pile.baseUnitKpa, 0),
            'kPa',
            '9 cu or Nq sigma',
            'PRACTICE',
          ),
          ReportShell.row(
            f,
            lang,
            'End bearing',
            _f(pile.baseKN, 0),
            unitOf('kN'),
            'unit × area',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Skin friction',
            _f(pile.skinKN, 0),
            unitOf('kN'),
            'sum over the layers',
            'PRACTICE',
          ),
          ReportShell.row(
            f,
            lang,
            'Ultimate',
            _f(pile.ultimateKN, 0),
            unitOf('kN'),
            'bearing + skin',
            'ARITHMETIC',
          ),
          ReportShell.row(
            f,
            lang,
            'Allowable',
            _f(pile.allowableKN, 0),
            unitOf('kN'),
            'ultimate ÷ ${_f(pile.safetyFactor, 1)}',
            'PRACTICE',
          ),
        ]),
        if (group.totalLoadKN > 0)
          ReportShell.section(f, lang, 'FROM THE TOTAL LOAD', [
            ReportShell.row(
              f,
              lang,
              'Total load',
              _f(group.totalLoadKN, 0),
              unitOf('kN'),
              'input',
              'INPUT',
            ),
            ReportShell.row(
              f,
              lang,
              'Pile count',
              '${group.count}',
              '-',
              'load ÷ capacity at the chosen length',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Load per pile',
              _f(group.perPileKN, 0),
              unitOf('kN'),
              'load ÷ count',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Length that carries it',
              _f(group.requiredLengthM, 1),
              'm',
              'shortest length whose capacity carries the share',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Tip level',
              _f(group.tipLevelM, 2),
              'm',
              'ground level less founding less length',
              'ARITHMETIC',
            ),
            ReportShell.row(
              f,
              lang,
              'Bearing layer',
              group.bearingLayerAr,
              '',
              'the layer at the tip',
              'REPORT',
            ),
          ]),
        if (warnings.isNotEmpty)
          ReportShell.section(f, lang, 'WARNINGS', [
            for (var i = 0; i < warnings.length; i++)
              ReportShell.row(
                f,
                lang,
                'W${i + 1}',
                warnings[i],
                '',
                'the design as entered',
                'REVIEW',
              ),
          ]),
        if (pile.review)
          ReportShell.section(f, lang, 'INCOMPLETE INPUTS', [
            ReportShell.row(
              f,
              lang,
              'Capacity',
              'A sand layer carries SPT and no friction angle, so its skin is zero. '
                  'The capacity above is short, not a result.',
              '',
              'enter phi from the report',
              'REVIEW',
            ),
          ]),
      ],
    );
  }
}

/// The set's member for this sheet: none where the project has no boreholes.
List<ReportMember> geotechReportMembers({
  required String lang,
  required String projectName,
  required String revision,
  required DateTime date,
  required bool isDemo,
}) {
  final r = GeotechPdfReport.fromProject(
    lang: lang,
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );
  if (r == null) return const [];
  return [
    ReportMember(
      title: 'Foundation and piles',
      count: r.soilOnItsOwn ? 2 : 1,
      verdicts: [
        if (r.group.warning.isNotEmpty)
          'REVIEW: ${r.group.warningsEn.length} warning(s) about where the pile '
              'tip lands'
        else
          'PRACTICE: the capacity is an engineering calculation; this print of '
              'the code has no pile clause',
      ],
      page: (f, doc, first, total) => [
        r.page(f, doc, sheetNumber: first, sheetCount: total),
        if (r.soilOnItsOwn)
          r.soilPage(f, doc, sheetNumber: first + 1, sheetCount: total),
      ],
    ),
  ];
}
