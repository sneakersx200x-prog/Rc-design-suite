import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'levels.dart';
import 'number_input.dart';

// The levels screen: the benchmark he picks, the readings he took from it, and
// every level in the building derived from them.
//
// This is the one place a level is entered and the one place it is computed.
// The section at the foot of the screen is drawn from the same schedule the
// list above prints, so the drawing and the numbers cannot disagree: they are
// one list, read twice.
class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  final Map<String, TextEditingController> _edits = {};
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    final i = AppState.instance.levelsInput;
    _text('bmLabel', i.benchmarkLabel);
    _number('bmLevel', i.benchmarkLevelM);
    _number('backsight', i.backsightM);
    _number(
      'nglReading',
      i.points
          .firstWhere(
            (p) => p.role == SurveyRole.naturalGround,
            orElse: () => const SurveyPoint(label: '', readingM: 0),
          )
          .readingM,
    );
    _number(
      'fflReading',
      i.points
          .firstWhere(
            (p) => p.role == SurveyRole.groundFloor,
            orElse: () => const SurveyPoint(label: '', readingM: 0),
          )
          .readingM,
    );
    _number('foundingDepth', i.foundingDepthM);
    _number('slopeX', i.groundSlopeX);
    _number('slopeY', i.groundSlopeY);
  }

  void _text(String key, String v) =>
      (_edits[key] ??= TextEditingController()).text = v;

  /// A field as the project holds it. An input he has not entered is an empty
  /// box, not the app's opening value: a box showing 12.500 while the schedule
  /// says "not read" is the screen contradicting the engine.
  void _number(String key, double? v) {
    if (v == null) {
      _text(key, '');
      return;
    }
    final text = v == v.roundToDouble() && v.abs() < 1e6
        ? v.toStringAsFixed(0)
        : v.toStringAsFixed(3);
    _text(key, text);
  }

  void _write(String key, String raw) {
    if (key == 'bmLabel') {
      AppState.instance.touch('levels', key, raw);
    } else {
      // An emptied field is an input he took away, not one he kept: the key
      // leaves the project, the level that hangs off it goes null, and the list
      // says which line is missing. A field that does not parse at all is left
      // alone - that is a half-typed number, not a decision.
      if (raw.trim().isEmpty) {
        AppState.instance.clearInput('levels', key);
        setState(() {});
        return;
      }
      final v = parseNumber(raw);
      if (v == null) return;
      AppState.instance.touch('levels', key, v);
    }
    setState(() {});
  }

  /// "The site is flat" as one tap.
  ///
  /// The fall of the ground is his fact about his site, so it is not the app's
  /// to assume: it opens empty, and every level away from the one reading is
  /// unknown until he says which it is. Saying it takes one tap rather than two
  /// zeros typed by hand, and the tap leaves a mark on the screen - the block
  /// keeps saying that he said flat, so a project shows a decision instead of
  /// an assumption that looks the same.
  void _sayTheSiteIsFlat() {
    AppState.instance.touch('levels', 'slopeX', 0.0);
    AppState.instance.touch('levels', 'slopeY', 0.0);
    _edits['slopeX']?.text = '0';
    _edits['slopeY']?.text = '0';
    setState(() {});
  }

  Levels get _levels => AppState.instance.levels;

  /// The top of the footing, footing by footing.
  ///
  /// The schedule above prints one "Top of footing" line, built from the
  /// deepest footing the project holds. That is the right number only while
  /// every footing is the same thickness. As soon as they differ, the deepest
  /// one is not the others' level, so this block names each footing and prints
  /// the level that belongs to it, from its own thickness. Where they are all
  /// the same it says so once instead of repeating one number twelve times.
  List<Widget> _footingTops(Levels l) {
    final rows = AppState.instance.footingsForTable();
    if (rows.isEmpty) return const [];
    final tops = <String, double?>{
      for (final r in rows) r.$1: l.topOfFootingFor(r.$2 / 1000.0),
    };
    final distinct = tops.values.toSet();
    final same = distinct.length == 1 && distinct.first != null;
    if (same) {
      final first = rows.first;
      return [
        const SectionLabel(
          'Top of footing, footing by footing',
          trailing: 'OWN ENGINE',
        ),
        SheetValue(
          label: 'All ${rows.length} footings',
          value: levelText(distinct.first),
          unit: 'm',
          source:
              'every one of them '
              '${first.$2.toStringAsFixed(0)} mm thick, so one level serves them all',
        ),
      ];
    }
    return [
      const SectionLabel(
        'Top of footing, footing by footing',
        trailing: 'OWN ENGINE',
      ),
      for (final r in rows)
        SheetValue(
          label: r.$1,
          value: levelText(tops[r.$1]),
          unit: 'm',
          source: l.bottomOfFootingM == null
              ? 'no bottom of footing yet'
              : 'bottom of footing + ${(r.$2 / 1000).toStringAsFixed(3)}',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = _levels;
    final rows = l.schedule();
    final checks = l.checks;
    final footings = _footingTops(l);
    final failing = checks.where((c) => c.ok == false).length;
    final review = checks.where((c) => c.ok == null).length;
    final word = failing > 0
        ? 'FAIL'
        : review > 0
        ? 'REVIEW'
        : 'PASS';
    final tone = failing > 0
        ? context.palette.fail
        : review > 0
        ? context.palette.review
        : context.palette.pass;

    return SheetScaffold(
      title: 'Levels',
      subtitle: 'Benchmark and survey',
      stateWord: word,
      stateColor: tone,
      tabs: const ['Survey', 'Levels', 'Section'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        if (_tab == 0) ...[
          const SectionLabel('The benchmark', trailing: 'YOURS TO SET'),
          SheetField(
            label: 'Mark, as it is called on site',
            unit: '',
            controller: _edits['bmLabel']!,
            onChanged: (v) => _write('bmLabel', v),
            source: 'the mark he chose',
          ),
          SheetField(
            label: 'Level of the mark',
            unit: 'm',
            controller: _edits['bmLevel']!,
            onChanged: (v) => _write('bmLevel', v),
            source: 'his decision, not the app\'s',
          ),
          SheetField(
            label: 'Backsight on the mark',
            unit: 'm',
            controller: _edits['backsight']!,
            onChanged: (v) => _write('backsight', v),
            source: 'staff read on the benchmark',
          ),
          const SizedBox(height: 6),
          const SectionLabel('The readings', trailing: 'STAFF READINGS'),
          SheetField(
            label: 'Natural ground',
            unit: 'm',
            controller: _edits['nglReading']!,
            onChanged: (v) => _write('nglReading', v),
            source: 'reading at the ground',
          ),
          SheetField(
            label: 'Ground floor slab',
            unit: 'm',
            controller: _edits['fflReading']!,
            onChanged: (v) => _write('fflReading', v),
            source: 'reading at the floor he sets out from',
          ),
          SheetField(
            label: 'Founding depth below the floor',
            unit: 'm',
            controller: _edits['foundingDepth']!,
            onChanged: (v) => _write('foundingDepth', v),
            source: 'the model holds the thickness, not the depth',
          ),
          SheetField(
            label: 'Fall of the ground along X',
            unit: 'm/m',
            controller: _edits['slopeX']!,
            onChanged: (v) => _write('slopeX', v),
            source: 'negative where the ground falls towards +X',
          ),
          SheetField(
            label: 'Fall of the ground along Y',
            unit: 'm/m',
            controller: _edits['slopeY']!,
            onChanged: (v) => _write('slopeY', v),
            source: 'the footing under each column sits at its own ground',
          ),
          _FlatSite(
            stated: l.input.groundSlopeX == 0 && l.input.groundSlopeY == 0,
            onTap: _sayTheSiteIsFlat,
          ),
          const SizedBox(height: 6),
          const SectionLabel('What the readings give', trailing: 'OWN ENGINE'),
          SheetValue(
            label: 'Instrument height',
            value: levelText(l.instrumentHeightM),
            unit: 'm',
            // The line under the number says how it was got, and when it
            // cannot be got it says which of the two inputs is missing instead
            // of printing two dashes and calling it arithmetic.
            source: l.input.benchmarkLevelM == null
                ? 'no level set on ${l.input.benchmarkLabel} yet'
                : l.input.backsightM == null
                ? 'no backsight on ${l.input.benchmarkLabel} yet'
                : '${l.input.benchmarkLabel} '
                      '${levelText(l.input.benchmarkLevelM)} + backsight '
                      '${readingText(l.input.backsightM)}',
          ),
          SheetValue(
            label: 'Natural ground level',
            value: levelText(l.naturalGroundM),
            unit: 'm',
            source: 'instrument height \u2212 reading',
          ),
          SheetValue(
            label: 'Ground floor level',
            value: levelText(l.groundFloorM),
            unit: 'm',
            source: 'instrument height \u2212 reading',
          ),
          const SizedBox(height: 6),
          const SectionLabel('The checks', trailing: 'EVERY TIME'),
          for (final c in checks)
            SheetValue(
              label: c.name,
              value: c.state,
              unit: '',
              state: c.state,
              stateColor: c.ok == false
                  ? context.palette.fail
                  : c.ok == null
                  ? context.palette.review
                  : context.palette.pass,
              source: c.detail,
            ),
        ],
        if (_tab == 1) ...[
          SectionLabel(
            'Every level, from ${l.input.benchmarkLabel}',
            trailing: 'OWN ENGINE',
          ),
          for (final r in rows)
            SheetValue(
              label: r.name,
              value: levelText(r.levelM),
              unit: 'm',
              source: r.source,
              valueColor: r.known ? null : context.palette.muted,
            ),
          const SizedBox(height: 6),
          ...footings,
          const SizedBox(height: 8),
          SheetValue(
            label: 'Dig below the natural ground',
            value: l.excavationDepthM == null
                ? '\u2014'
                : l.excavationDepthM!.toStringAsFixed(3),
            unit: 'm',
            source: 'natural ground \u2212 bottom of footing',
          ),
        ],
        if (_tab == 2) ...[
          const SectionLabel('The section', trailing: 'DRAWN FROM THE LIST'),
          _SectionSketch(levels: l),
          const SizedBox(height: 10),
          const SheetFixed(
            label: 'Levels drawn',
            value: 'one schedule',
            source: 'the list on the Levels tab',
          ),
        ],
      ],
    );
  }
}

/// The building in section, with a level tag on every line it draws.
///
/// The tags are the schedule's own strings, so a level that moves on the list
/// moves here in the same frame. Nothing is measured off the drawing: the
/// geometry comes from the levels, not the other way round.
class _SectionSketch extends StatelessWidget {
  const _SectionSketch({required this.levels});
  final Levels levels;

  @override
  Widget build(BuildContext context) => Container(
    height: 320,
    decoration: BoxDecoration(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: context.palette.hairline),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: CustomPaint(
        painter: _SectionPainter(
          levels: levels,
          ink: context.palette.ink,
          muted: context.palette.muted,
          hairline: context.palette.hairline,
          accent: MColors.blue500,
          paper: context.palette.card,
        ),
        size: Size.infinite,
      ),
    ),
  );
}

class _SectionPainter extends CustomPainter {
  _SectionPainter({
    required this.levels,
    required this.ink,
    required this.muted,
    required this.hairline,
    required this.accent,
    required this.paper,
  });

  final Levels levels;
  final Color ink, muted, hairline, accent, paper;

  @override
  void paint(Canvas canvas, Size size) {
    final ngl = levels.naturalGroundM;
    final ffl = levels.groundFloorM;
    final bottom = levels.bottomOfFootingM;
    final roof = levels.roofLevelM;
    if (ngl == null || ffl == null || bottom == null || roof == null) {
      _text(
        canvas,
        'No levels yet: the survey has no ground floor reading.',
        Offset(16, size.height / 2 - 8),
        muted,
        11,
      );
      return;
    }
    final top = roof + 0.6;
    final low = math.min(bottom, ngl) - 0.6;
    final span = top - low;
    double y(double level) =>
        size.height - 26 - (level - low) / span * (size.height - 52);

    final left = 46.0;
    final right = size.width - 96;
    final midX = (left + right) / 2;

    // The ground.
    final ground = Paint()
      ..color = hairline
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(0, y(ngl)), Offset(size.width, y(ngl)), ground);
    _text(canvas, 'GL ${levelText(ngl)}', Offset(6, y(ngl) + 3), muted, 9);

    // The excavation, down to the underside of the footing.
    final dig = Paint()
      ..color = accent.withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    final digRect = Rect.fromLTRB(midX - 52, y(ngl), midX + 52, y(bottom));
    canvas.drawRect(digRect, dig);

    // The footing.
    final footing = Paint()
      ..color = accent.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    final footingTop = levels.topOfFootingM ?? bottom;
    canvas.drawRect(
      Rect.fromLTRB(midX - 40, y(footingTop), midX + 40, y(bottom)),
      footing,
    );
    _tag(canvas, size, y(bottom), 'Bottom of footing ${levelText(bottom)}');
    _tag(
      canvas,
      size,
      y(footingTop),
      'Top of footing ${levelText(footingTop)}',
    );

    // The storeys, one line per floor and a soffit under each.
    final line = Paint()
      ..color = ink.withValues(alpha: 0.55)
      ..strokeWidth = 1.1;
    for (var s = 1; s <= levels.floors; s++) {
      final topLevel = levels.storeyLevelM(s);
      final soffit = levels.soffitOfM(s);
      if (topLevel == null || soffit == null) continue;
      canvas.drawLine(
        Offset(midX - 34, y(topLevel)),
        Offset(midX + 34, y(topLevel)),
        line,
      );
      canvas.drawLine(
        Offset(midX - 34, y(soffit)),
        Offset(midX + 34, y(soffit)),
        line,
      );
      _tag(
        canvas,
        size,
        y(topLevel),
        s == levels.floors
            ? 'Roof ${levelText(topLevel)}'
            : 'Floor $s ${levelText(topLevel)}',
      );
    }
    _tag(canvas, size, y(ffl), 'Ground floor ${levelText(ffl)}', bold: true);

    // The building outline, so the section reads as a building.
    final outline = Paint()
      ..color = ink.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRect(
      Rect.fromLTRB(midX - 34, y(roof), midX + 34, y(ffl)),
      outline,
    );
  }

  void _tag(
    Canvas canvas,
    Size size,
    double y,
    String label, {
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: bold ? ink : muted,
          fontSize: 9,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - 104);
    // A tag near the bottom of the box is lifted inside it: a level cut off at
    // the edge is a level nobody can read.
    final top = (y - tp.height / 2).clamp(6.0, size.height - tp.height - 6);
    // Right aligned against the sheet's own margin, so a long tag grows left
    // into the drawing instead of off the edge.
    tp.paint(canvas, Offset(size.width - 8 - tp.width, top));
  }

  void _text(Canvas canvas, String s, Offset at, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _SectionPainter old) =>
      old.levels.input.benchmarkLevelM != levels.input.benchmarkLevelM ||
      old.levels.input.backsightM != levels.input.backsightM ||
      old.levels.input.foundingDepthM != levels.input.foundingDepthM ||
      old.ink != ink ||
      old.paper != paper;
}

/// The one tap that says the site is flat.
///
/// Two zeros typed into two boxes is the same fact, but a tap is a decision he
/// can see he made: the block stays on the screen afterwards and says so. When
/// the slopes are still empty it is the offer; when they are zero it is the
/// record of his answer.
class _FlatSite extends StatelessWidget {
  const _FlatSite({required this.stated, required this.onTap});

  /// Whether the project already holds a flat site, entered by him.
  final bool stated;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = stated ? context.palette.inkSoft : MColors.blue500;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 2),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: color.withValues(alpha: stated ? 0.05 : 0.14),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Icon(
                stated ? Icons.check_circle_outline : Icons.horizontal_rule,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stated
                          ? 'The site is flat'
                          : 'The site is flat: tap to say so',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stated
                          ? 'his call, not the app\'s: the fall is 0 in both '
                                'directions because he said so'
                          : 'the fall of the ground is his: until he says, '
                                'every level away from the reading is unknown',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 9.5,
                        color: context.palette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
