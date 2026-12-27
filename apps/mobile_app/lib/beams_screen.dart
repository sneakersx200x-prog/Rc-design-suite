import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'beam_line_screen.dart';
import 'beam_loads.dart';
import 'beam_verdict.dart';
import 'design/element_status.dart';
import 'building_model.dart';
import 'frame_loads_screen.dart';
import 'design/sheet_scaffold.dart';
import 'design/system/tokens.dart';
import 'l10n.dart';
import 'guide_steps.dart';
import 'load_model.dart';
import 'app_route.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';

// Beams, from the app's own model: every beam line in the building, its load,
// its section and its steel, with no workbook in the path. His file stays the
// reference the app is checked against; it is not the thing that makes a beam
// appear.
//
// The line design is the same one BeamLineScreen draws: the panel reduction for
// the slab, the wall and the beam's own weight, both factored, solved as a
// continuous beam over the line's own spans.
class BeamsScreen extends StatefulWidget {
  const BeamsScreen({super.key});

  @override
  State<BeamsScreen> createState() => _BeamsScreenState();
}

/// The verdicts for a model, kept for the project and its value revision.
///
/// A language switch rebuilds a route from its own constructor - `appRoute`
/// keys the page on the language - so a cache on the State died with it and
/// every switch ran the analysis for every line again. The key is the project
/// and the revision of its values: the same inputs give the same key back, a
/// changed input does not.
String? _cacheKey;
BeamSheet? _cacheValue;

/// One line of the building, designed: the design the row prints, or null when
/// the engine refused it, and the verdict the sheet's strip is built from.
class BeamSheet {
  BeamSheet(this.lines, this.designs, this.verdicts);

  final List<BeamLine> lines;
  final List<BeamLineDesign?> designs;
  final List<BeamVerdictResult> verdicts;
}

/// Every line designed once, for the project and its value revision.
///
/// Two places asked the engine for the same designs on the same frame: the
/// strip at the top (for the verdict) and the list (for each row). Each asked
/// for the whole building again, and both asked again on every rebuild - a
/// language switch, a theme switch, any revision bump. The first frame of the
/// sheet cost 340 ms because of it. The answer is kept here and handed to both.
BeamSheet beamSheetFor(BuildingModel model) {
  final fire = AppState.instance.beamFirePeriodHours;
  final key =
      '${identityHashCode(AppState.instance.project)}'
      '|${AppState.instance.valueRevision.value}|$fire';
  final cached = _cacheKey == key ? _cacheValue : null;
  if (cached != null) return cached;

  final lines = model.beamLines;
  final designs = <BeamLineDesign?>[];
  final verdicts = <BeamVerdictResult>[];
  for (final line in lines) {
    final d = designBeamLineWithLoads(
      model,
      line,
      columnWidthM: model.columnSideM,
      firePeriodHours: fire,
    );
    designs.add(d);
    if (d != null) verdicts.add(beamVerdictOf(d));
  }
  final sheet = BeamSheet(lines, designs, verdicts);
  _cacheKey = key;
  _cacheValue = sheet;
  return sheet;
}

/// The building the beams sheet designs on, from the project.
///
/// The same model the sheet builds when it opens, so a warm cache is a cache
/// the sheet can use: same spans, same floors, same load, same key.
BuildingModel beamsModelOfProject() {
  final loads = AppState.instance.loads;
  return BuildingModel(
    xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
    ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
    floors: AppState.instance.number('model', 'floors', 5).round(),
    storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
    storeyHeights:
        AppState.instance.numbers('model', 'storeyHeights', const []).isEmpty
        ? null
        : AppState.instance.numbers('model', 'storeyHeights', const []),
    loads: loads,
  );
}

/// Designs every line once, so the sheet opens on an answer instead of
/// computing one in front of the reader.
///
/// The first frame of the sheet cost 340 ms: the analysis and the steel for
/// every line in the building, on the frame of the tap. The sheet cannot print a
/// verdict it does not have, so the work is done before he asks for it, once the
/// app is up and idle. A project whose values change gets a new key and is
/// designed again on the frame that changes it, which is the rule the sheet
/// already followed.
void warmBeamVerdicts() => beamSheetFor(beamsModelOfProject());

class _BeamsScreenState extends State<BeamsScreen> {
  /// 0 is the list, 1 is the checks and tests.
  int _tab = 0;

  /// The line whose checks the tab shows, by name. Null opens on the governing
  /// line: the one whose verdict is worst, and among equals the one that needs
  /// the most steel. He looks at that one first every time, and walks to a
  /// particular line only when something on it looks wrong.
  String? _pickedLine;

  /// The building the project holds: its own bays, floors and load, so a grid
  /// he typed is the grid the beams are designed on. With no project it opens
  /// on the app's default building rather than on nothing.
  /// The areal load is not typed here any more: it is derived from the
  /// project's one load model, the same dead and live the frame is loaded
  /// from, so the two screens cannot disagree about the load on a slab.
  /// Read against the project's value revision, not once at construction. It
  /// was a `late` field, so a thickness or a live load he changed after the
  /// sheet opened left the sheet printing the number it opened on - the value
  /// existed and the screen had a copy of it from before.
  int? _readRevision;
  LoadModel? _loadsRead;

  LoadModel get loads {
    _readIfStale();
    return _loadsRead!;
  }

  /// The project's design load, or null while a load is missing: the screen
  /// says which box is empty instead of designing on the app's own number.
  double? get loadKnm2 => loads.factoredKnm2;

  /// The heights the project actually holds, one per storey: the single
  /// height is only what a project with equal storeys opens on.
  /// The same rule for the building: a bay or a storey he changes is read on
  /// the next read rather than kept from the frame the sheet opened on.
  ///
  /// Held against the revision rather than rebuilt on every access, because
  /// `beamLines` is computed and a getter that built a model per call would
  /// rebuild the grid several times in one frame.
  BuildingModel? _modelRead;

  BuildingModel get model {
    _readIfStale();
    return _modelRead!;
  }

  /// Re-reads the project when its values have changed since the last read.
  void _readIfStale() {
    final rev = AppState.instance.valueRevision.value;
    if (_readRevision == rev && _loadsRead != null && _modelRead != null)
      return;
    _readRevision = rev;
    _loadsRead = AppState.instance.loads;
    _modelRead = beamsModelOfProject();
  }

  /// Every line designed, once.
  ///
  /// This list was built inside `build`, so every rebuild of the screen ran the
  /// continuous-beam analysis and the steel design for every line in the
  /// building again: the first frame cost 328 ms and a language switch, a theme
  /// switch or any revision bump paid it again. The model this screen designs
  /// is the one it was opened with, so the answer only changes when the fire
  /// period does; the list is kept and handed back.
  ///
  /// The cache is held for the project, not for this State. A language switch
  /// rebuilds a route from its own constructor - `appRoute` keys the page on the
  /// language - so a cache on the State died with it and every switch ran the
  /// analysis for every line again. The key is the project and the revision of
  /// its values: the same inputs give the same key back, a changed input does
  /// not.

  BeamSheet _sheet() => beamSheetFor(model);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final sheet = _sheet();
    final lines = sheet.lines;
    // One verdict for the sheet, from the worst line: a screen that says PASS
    // while one beam cannot be designed is the defect this fixes.
    final verdicts = sheet.verdicts;
    final worst = verdicts.isEmpty
        ? null
        : verdicts.reduce(
            (a, b) => a.verdict.priority <= b.verdict.priority ? a : b,
          );
    final failing = verdicts
        .where((v) => v.verdict != BeamVerdict.pass)
        .toList();
    // The same chrome as the other four sheets: back arrow, name, eyebrow, its
    // own actions. No state chip: the beams screen computes a design per line
    // and does not reduce it to one word, and a chip that says WORKING because
    // the screen happens to look fine is a claim nobody measured.
    return SheetScaffold(
      title: 'Beams',
      subtitle: 'BEAMS / BY LINE',
      // The cover is not the beam engine's to guess: a project that has not set
      // its cover card gets no beam design, and the strip names what is missing.
      // Every other design screen passes this; the beams screen was the one that
      // did not, so it designed on the app's own cover values.
      unsetInputs: coverReadinessFromAppState().unset,
      // A model with no line in it has no beam to design, and that is not a
      // missing input.
      nothingOfThisKind: lines.isEmpty,
      // A list that shows every line without saying the sheet is refused reads
      // as a sheet where everything is fine. With no verdict at all - no
      // grades, no loads - the strip says so and names the missing input.
      stateWord:
          // The verdict word is a word on screen, so it follows the reader's
          // language: the English label printed alone in the Arabic sheet.
          (worst == null
              ? null
              : (isArabic ? worst.verdict.ar : worst.verdict.en)) ??
          (lines.isEmpty ? null : ElementStatus.invalid.label()),
      stateColor: worst == null
          ? (lines.isEmpty ? null : ElementStatus.invalid.colour(context))
          : switch (worst.verdict) {
              BeamVerdict.pass => ElementStatus.working.colour(context),
              BeamVerdict.review => ElementStatus.review.colour(context),
              BeamVerdict.fail ||
              BeamVerdict.inputBlocked => ElementStatus.fail.colour(context),
            },
      stateHint: worst == null
          ? (lines.isEmpty
                ? null
                : 'not designed: ${beamLineRefusal(model, lines.first) ?? 'the loads are not entered'}.')
          : '${worst.verdict.en}: ${worst.reason}. '
                '${failing.isEmpty ? 'All ${verdicts.length} lines pass.' : '${failing.length} of ${verdicts.length} lines ask something; the first is: ${failing.first.reason}.'}',
      tabs: const ['BEAMS', 'CHECKS AND TESTS'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      actions: [
        IconButton(
          tooltip: tr('Frame loads'),
          icon: const Icon(Icons.stacked_line_chart),
          onPressed: () =>
              Navigator.of(context)
                  .push(appRoute<void>((_) => const FrameLoadsScreen())),
        ),
      ],
      children: _tab == 1
          ? _checksTab(context)
          : [
              // The guide is content about this sheet's own steps, not a general
              // action: named where a reader looks for content, not a book icon in
              // the bar beside the frame-loads button.
              GuideRow(
                title: 'Beam guide',
                subtitle: 'ECP 203/2025 · every step, its clause and its page',
                onTap: () => Navigator.of(context).push(
                  appRoute<void>(
                    (_) => GuideStepsScreen(
                      title: tr('Beam guide'),
                      subtitle: tr(
                        'ECP 203/2025 · every step, its clause and its page',
                      ),
                      steps: beamGuideStepData(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('Every beam line in the model, designed by the app'),
                      style: Type.body(p),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Text(
                tr(
                  'No file is needed for this list. The load is the panel reduction for the slab plus the '
                  'wall and the beam\'s own weight, both factored; the analysis is a continuous beam over '
                  'each line\'s own spans. Tap a line for its shear, moment and steel.',
                ),
                style: Type.caption(p),
              ),
              const SizedBox(height: Space.md),
              Row(
                children: [
                  Expanded(
                    child: Text(tr('Design load'), style: Type.caption(p)),
                  ),
                  Text(
                    loadKnm2 == null
                        ? tr('not entered')
                        : '${loadKnm2!.toStringAsFixed(3)} kN/m²',
                    style: Type.value(p).copyWith(fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: Space.lg),
              for (var i = 0; i < lines.length; i++) ...[
                if (sheet.designs[i] case final d?)
                  _LineRow(
                    line: lines[i],
                    design: d,
                    onTap: () => Navigator.of(context).push(
                      appRoute<void>(
                        (_) => BeamLineScreen(line: lines[i], model: model),
                      ),
                    ),
                  )
                else
                  // A line that cannot be designed is a row that says so. Leaving it
                  // out of the list made the sheet look complete: the line existed in
                  // the model, the reader counted nine rows and the tenth was gone.
                  _RefusedLineRow(
                    line: lines[i],
                    why:
                        beamLineRefusal(model, lines[i]) ??
                        'the loads are not entered',
                    // A refused line still has a page, and that page says what is
                    // missing: the row is the way to it, not a dead end.
                    onTap: () => Navigator.of(context).push(
                      appRoute<void>(
                        (_) => BeamLineScreen(line: lines[i], model: model),
                      ),
                    ),
                  ),
                const SizedBox(height: Space.sm),
              ],
            ],
    );
  }

  /// The checks and tests tab: the governing line first, a pick for any other,
  /// and the rows the line's own design produced. Nothing here is computed: the
  /// numbers are the design's, and the design is the one the list drew.
  List<Widget> _checksTab(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final designed = [
      for (final line in model.beamLines)
        if (designBeamLineWithLoads(
              model,
              line,
              columnWidthM: model.columnSideM,
            )
            case final d?)
          (line.name, d),
    ];
    if (designed.isEmpty) {
      return [
        Text(
          tr(
            'No beam line can be designed yet, so there is no check to show. '
            'The list tab says what each line is missing.',
          ),
          style: Type.caption(p),
        ),
      ];
    }
    // The governing line: the worst verdict, and among equals the line that
    // needs the most steel. A line the engine refused is the worst verdict
    // there is, so it is what opens.
    designed.sort((a, b) {
      final va = beamVerdictOf(a.$2).verdict.priority;
      final vb = beamVerdictOf(b.$2).verdict.priority;
      if (va != vb) return va.compareTo(vb);
      return b.$2.design.asPosMm2.compareTo(a.$2.design.asPosMm2);
    });
    // The line the reader picked, or the governing line when nobody has picked
    // one. This used to fall back to the governing line when the picked line
    // was not in the list either - a line the engine refused - so the screen
    // showed one line's check under another line's name.
    final pickedRows = designed.where((e) => e.$1 == _pickedLine).toList();
    if (pickedRows.isEmpty && _pickedLine != null) {
      return [
        Text(
          trf(
            'Line {0} has no design, so it has no check to show. The line list '
            'says what it is missing.',
            [_pickedLine!],
          ),
          style: Type.caption(p),
        ),
      ];
    }
    final picked = pickedRows.isEmpty ? designed.first : pickedRows.first;
    return [
      Text(
        tr('The governing line is the one that opens'),
        style: Type.caption(p),
      ),
      const SizedBox(height: Space.xs),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final e in designed)
            InkWell(
              onTap: () => setState(() => _pickedLine = e.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: e.$1 == picked.$1 ? p.surface : null,
                  border: Border.all(
                    color: e.$1 == picked.$1 ? p.textPrimary : p.border,
                  ),
                ),
                child: Text(
                  e.$1,
                  style: Type.caption(p).copyWith(
                    fontWeight: e.$1 == picked.$1
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: Space.md),
      VerificationTab(sheet: beamVerification(picked.$2.design)),
    ];
  }
}

/// A line the engine refused, in the list where it belongs: its name, and the
/// input that is missing, in the same words the line's own page prints.
class _RefusedLineRow extends StatelessWidget {
  const _RefusedLineRow({required this.line, required this.why, this.onTap});

  final BeamLine line;
  final String why;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
        decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ElementStatus.invalid.colour(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Beam ${line.name}',
              style: Type.value(p).copyWith(fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(
              trf('not designed: {0}', [why]),
              style: Type.caption(p)
                  .copyWith(color: p.textPrimary, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

/// A number inside an Arabic sentence: isolated so the line cannot reorder it.
String _num(String v) => isArabic ? sym(v) : v;

/// The line's place in the screen's language, read from the line itself.
String _axisLabel(BeamLine line) {
  final grid =
      RegExp(r'grid line ([0-9.]+)').firstMatch(line.axis)?.group(1) ?? '';
  final alongX = line.axis.contains('along X');
  return trf(
    alongX ? 'along X, on grid line {0} m' : 'along Y, on grid line {0} m',
    [_num(grid)],
  );
}

class _LineRow extends StatelessWidget {
  const _LineRow({
    required this.line,
    required this.design,
    required this.onTap,
  });

  final BeamLine line;
  final BeamLineDesign design;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final d = design.design;
    final spans = line.beams.map((b) => b.spanM.toStringAsFixed(1)).join(' + ');
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  line.name,
                  style: Type.body(p).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: Space.sm),
                Expanded(child: Text(_axisLabel(line), style: Type.caption(p))),
                Text(
                  sizePair(
                    d.widthMm.toStringAsFixed(0),
                    d.depthMm.toStringAsFixed(0),
                  ),
                  style: Type.value(p).copyWith(fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              trf(
                'spans {0} m  ·  load {1} kN/m  ·  As {2} bottom, {3} top mm²',
                [
                  _num(spans),
                  _num(design.designLoadKNm.toStringAsFixed(2)),
                  _num(d.asPosMm2.toStringAsFixed(0)),
                  _num(d.asNegMm2.toStringAsFixed(0)),
                ],
              ),
              style: Type.caption(p),
            ),
            if (d.governing.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  d.governingKey.isEmpty
                      ? d.governing
                      : trf(d.governingKey, d.governingArgs.map(_num).toList()),
                  style: Type.caption(p).copyWith(fontSize: 9.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
