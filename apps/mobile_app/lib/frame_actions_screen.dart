import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'building_model.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'frame_diagrams.dart';
import 'l10n.dart';

// The straining actions of one line frame, drawn on the frame itself: bending
// moment, shear and axial force, each enveloped over the live-load patterns and
// carrying the value at every joint and at every extreme.
class FrameActionsScreen extends StatefulWidget {
  const FrameActionsScreen({super.key, this.lineName = 'X1'});
  final String lineName;

  @override
  State<FrameActionsScreen> createState() => _FrameActionsScreenState();
}

class _FrameActionsScreenState extends State<FrameActionsScreen> {
  late String _line = widget.lineName;

  late BuildingModel model = BuildingModel(
    xSpans: AppState.instance.numbers('model', 'xSpans', const [5, 5, 5]),
    ySpans: AppState.instance.numbers('model', 'ySpans', const [6, 6]),
    floors: AppState.instance.number('model', 'floors', 5).round(),
    storeyHeightM: AppState.instance.number('model', 'storeyHeightM', 3.1),
    // The heights the project actually holds, one per storey: the single
    // height is only what a project with equal storeys opens on.
    storeyHeights:
        AppState.instance.numbers('model', 'storeyHeights', const []).isEmpty
        ? null
        : AppState.instance.numbers('model', 'storeyHeights', const []),
    loads: AppState.instance.loads,
  );

  @override
  Widget build(BuildContext context) {
    // The line this screen was opened on. A missing line is a refusal, not the
    // first line in the building: the diagram would be another line's and would
    // look exactly like the right one.
    final line = model.beamLines.firstWhere(
      (l) => l.name == _line,
      orElse: () => throw StateError(
        'the building has no line $_line; it has '
        '${model.beamLines.map((l) => l.name).join(", ")}.',
      ),
    );
    final env = envelopeLineFrame(model, line);
    // No frame to draw: a load the frame needs is not entered, and the screen
    // names it instead of drawing a diagram built on a zero.
    if (env == null) {
      return SheetScaffold(
        title: tr('Straining actions'),
        subtitle: tr('FRAME ANALYSIS / ENVELOPE OVER THE LIVE PATTERNS'),
        // Nothing is computed on this branch, so it claims no state: a chip
        // here would be a word about a number that does not exist.
        tabs: const [],
        tabIndex: 0,
        onTab: (_) {},
        children: [
          Text(
            'This frame is not solved: '
            '${model.designLoadMissing ?? "the loads are not entered"}. '
            'Enter the loads on the Loads screen and the diagrams fill '
            'themselves.',
            style: TextStyle(color: context.palette.review, height: 1.5),
          ),
        ],
      );
    }
    return SheetScaffold(
      title: tr('Straining actions'),
      subtitle: tr('FRAME ANALYSIS / ENVELOPE OVER THE LIVE PATTERNS'),
      stateWord: tr('OWN ENGINE'),
      stateColor: context.palette.brand,
      tabs: [tr('DIAGRAMS')],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final l in model.beamLines)
              GestureDetector(
                onTap: () => setState(() => _line = l.name),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: l.name == _line
                        ? context.palette.brand.withValues(alpha: 0.12)
                        : Colors.transparent,
                    border: Border.all(
                      color: l.name == _line
                          ? context.palette.brand
                          : context.palette.hairline,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    l.name,
                    style: MTypeSheet.of(context).meta.copyWith(
                      color: l.name == _line
                          ? context.palette.brand
                          : context.palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          trf('{0} spans · {1} storeys · envelope over {2} runs', [
            '${env.spans}',
            '${env.storeys}',
            '${env.patterns}',
          ]),
          style: MTypeSheet.of(context).meta,
        ),
        const SizedBox(height: 12),
        _panel(
          tr('Bending moment'),
          'kN·m',
          env.maxMomentKNm,
          (m) => env.moment[m],
          env,
          'moment',
        ),
        const SizedBox(height: 18),
        _panel(
          tr('Shear'),
          'kN',
          env.maxShearKN,
          (m) => env.shear[m],
          env,
          'shear',
        ),
        const SizedBox(height: 18),
        _panel(
          tr('Axial force'),
          'kN',
          env.maxAxialKN,
          (m) => env.axial[m],
          env,
          'axial',
        ),
        const SizedBox(height: 14),
        Text(
          tr(
            'The envelope is taken across the frame runs: the dead load on every span, then every live '
            'pattern on top of it, solved separately each time, because a pattern changes the joint '
            'equilibrium itself and not only one member. A diagram drawn from a single pattern would put '
            'no moment in the interior columns.',
          ),
          style: MTypeSheet.of(context).unit.copyWith(height: 1.4),
        ),
      ],
    );
  }

  Widget _panel(
    String title,
    String unit,
    double scale,
    MemberDiagram? Function(int) of,
    FrameActionEnvelope env,
    String kind,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: MTypeSheet.of(context).item
                    .copyWith(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            Text(
              '${tr('max')} ${scale.toStringAsFixed(1)} $unit',
              style: MTypeSheet.of(context).meta,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            color: context.palette.fill.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.palette.hairline),
          ),
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: 240,
            width: double.infinity,
            child: CustomPaint(
              size: Size.infinite,
              painter: FrameActionDiagram(
                env: env,
                of: of,
                scale: scale,
                ink: context.palette.ink,
                soft: context.palette.muted,
                accent: context.palette.brand,
                rtl: isArabic,
                showJointValues: unit == 'kN·m',
                kind: kind,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Draws the frame in elevation and, on every member, the diagram of one
/// action: the curve is offset from the member axis by its own value and filled
/// back to the axis. Beams share the panel's scale, columns carry their own so
/// a column curve stays inside its member, and each curve prints its own peak.
/// The shear panel prints the value at each end of each span and draws the jump
/// at every interior support.
class FrameActionDiagram extends CustomPainter {
  const FrameActionDiagram({
    required this.env,
    required this.of,
    required this.scale,
    required this.ink,
    required this.soft,
    required this.accent,
    required this.rtl,
    required this.showJointValues,
    required this.kind,
  });

  final FrameActionEnvelope env;
  final MemberDiagram? Function(int) of;
  final double scale;
  final Color ink, soft, accent;
  final bool rtl;
  final bool showJointValues;

  /// 'moment', 'shear' or 'axial'. The shear panel draws the jump at each
  /// support and the value at each end of each span; the moment panel prints
  /// the peak of each member and no joint values.
  final String kind;

  @override
  void paint(Canvas canvas, Size size) {
    if (scale <= 0) return;
    const pad = 16.0, top = 14.0, bottom = 14.0;
    final storeys = env.storeys, supports = env.supports;
    final w = size.width - 2 * pad;
    final h = size.height - top - bottom;
    final storeyH = h / storeys;
    final bayW = w / env.spans;

    double xOf(int support) => pad + support * bayW;
    double yOf(int level) => size.height - bottom - level * storeyH;

    final member = Paint()
      ..color = ink.withValues(alpha: 0.85)
      ..strokeWidth = 1.4;
    final curve = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final fill = Paint()..color = accent.withValues(alpha: 0.14);
    final dir = rtl ? TextDirection.rtl : TextDirection.ltr;

    // A column's own scale, so its curve stays inside the column whatever the
    // beam scale is. Shared with the beams it would read as part of the beam
    // diagram and, at the outer columns, run out past the panel.
    var columnPeak = 0.0;
    for (var l = 0; l < storeys; l++) {
      for (var s = 0; s < supports; s++) {
        final d = of(l * supports + s);
        if (d == null) continue;
        for (final v in d.values) {
          if (v.abs() > columnPeak) columnPeak = v.abs();
        }
      }
    }
    if (columnPeak <= 0) columnPeak = scale;
    final columnReach = math.min(bayW * 0.22, storeyH * 0.20);
    final beamReach = storeyH * 0.5;

    for (var l = 0; l < storeys; l++) {
      for (var s = 0; s < supports; s++) {
        canvas.drawLine(
          Offset(xOf(s), yOf(l)),
          Offset(xOf(s), yOf(l + 1)),
          member,
        );
      }
    }
    for (var l = 1; l <= storeys; l++) {
      for (var b = 0; b < env.spans; b++) {
        canvas.drawLine(
          Offset(xOf(b), yOf(l)),
          Offset(xOf(b + 1), yOf(l)),
          member,
        );
      }
    }

    void label(String text, Offset at, {bool quiet = false}) {
      if (quiet) return;
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: soft,
            fontSize: 7.5,
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
          ),
        ),
        textDirection: dir,
      )..layout();
      final dx = (at.dx - tp.width / 2).clamp(1.0, size.width - tp.width - 1.0);
      final dy = (at.dy - tp.height / 2).clamp(0.0, size.height - tp.height);
      tp.paint(canvas, Offset(dx, dy));
    }

    ({double value, double t}) peakOf(MemberDiagram d) {
      var value = 0.0, t = 0.5;
      for (var k = 0; k < d.values.length; k++) {
        if (d.values[k].abs() > value.abs()) {
          value = d.values[k];
          t = k / (d.values.length - 1);
        }
      }
      return (value: value, t: t);
    }

    // Beams: the curve plus its fill back to the member axis, with the peak of
    // each span printed on the curve instead of a value at every joint.
    for (var l = 1; l <= storeys; l++) {
      for (var b = 0; b < env.spans; b++) {
        final d = of(storeys * supports + (l - 1) * env.spans + b);
        if (d == null || d.values.isEmpty) continue;
        final y = yOf(l);
        final path = Path();
        final back = Path()..moveTo(xOf(b), y);
        for (var k = 0; k < d.values.length; k++) {
          final t = k / (d.values.length - 1);
          final px = xOf(b) + t * bayW;
          final py = y - d.values[k] / scale * beamReach;
          if (k == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
          back.lineTo(px, py);
        }
        back.lineTo(xOf(b + 1), y);
        back.close();
        canvas.drawPath(back, fill);
        canvas.drawPath(path, curve);
        if (kind == 'shear') {
          // The value at each end of the span, so the drop at a support is
          // readable as a drop and not as one long descending line.
          // Staggered: the i end above its curve, the j end below its own, so
          // the two labels either side of a shared support do not touch.
          label(
            d.values.first.toStringAsFixed(1),
            Offset(xOf(b) + 14, y - d.values.first / scale * beamReach - 6),
          );
          label(
            d.values.last.toStringAsFixed(1),
            Offset(xOf(b + 1) - 14, y - d.values.last / scale * beamReach + 7),
          );
        } else {
          final p = peakOf(d);
          label(
            p.value.toStringAsFixed(1),
            Offset(
              xOf(b) + p.t.clamp(0.16, 0.84) * bayW,
              y - p.value / scale * beamReach - 6,
            ),
            quiet: p.value.abs() < scale * 0.06,
          );
        }
      }
    }

    // Shear: the jump at each interior support, drawn where the two spans meet.
    if (kind == 'shear') {
      for (var l = 1; l <= storeys; l++) {
        for (var s = 1; s < supports; s++) {
          final left = of(storeys * supports + (l - 1) * env.spans + (s - 1));
          final right = of(storeys * supports + (l - 1) * env.spans + s);
          if (left == null || right == null) continue;
          if (left.values.isEmpty || right.values.isEmpty) continue;
          final y = yOf(l);
          canvas.drawLine(
            Offset(xOf(s), y - left.values.last / scale * beamReach),
            Offset(xOf(s), y - right.values.first / scale * beamReach),
            curve,
          );
        }
      }
    }

    // Columns on their own scale, kept inside the member.
    for (var l = 0; l < storeys; l++) {
      for (var s = 0; s < supports; s++) {
        final d = of(l * supports + s);
        if (d == null || d.values.isEmpty) continue;
        final x = xOf(s);
        final path = Path();
        for (var k = 0; k < d.values.length; k++) {
          final t = k / (d.values.length - 1);
          final py = yOf(l) - t * storeyH;
          final px = x + d.values[k] / columnPeak * columnReach;
          if (k == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        canvas.drawPath(path, curve);
        // Mid-height of the storey, so the label never sits on a beam line or on
        // the beam's own peak label.
        final p = peakOf(d);
        final side = p.value >= 0 ? 1.0 : -1.0;
        label(
          p.value.toStringAsFixed(1),
          Offset(x + side * (columnReach + 9), yOf(l) - 0.5 * storeyH),
          quiet: p.value.abs() < columnPeak * 0.06,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant FrameActionDiagram old) =>
      old.env != env ||
      old.scale != scale ||
      old.ink != ink ||
      old.accent != accent ||
      old.rtl != rtl;
}
