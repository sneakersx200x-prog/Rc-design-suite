import 'package:material_ui/material_ui.dart';

import 'analysis_for_model.dart';
import 'app_state.dart';
import 'design/system/tokens.dart';
import 'l10n.dart';

/// The frame the columns are designed on, line by line.
///
/// Every number here comes from the app's own solver: one plane frame per grid
/// line, solved storey by storey for its own load. The screen exists so the
/// analysis can be read rather than taken on trust, and it says in words what
/// it does not do.
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  late final ({List<AnalysisLine> lines, String? refusal}) _analysis =
      analysisForModel(AppState.instance.model);

  String _n(double v, [int places = 2]) => v.toStringAsFixed(places);

  /// The largest magnitude, because a hogging moment is negative and the
  /// biggest number is not the worst one.
  double _worst(List<double> v) =>
      v.isEmpty ? 0 : v.map((e) => e.abs()).reduce((a, b) => a > b ? a : b);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    TextStyle style(double size, FontWeight w, Color c) => TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: size,
      fontWeight: w,
      color: c,
      height: 1.4,
    );
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        elevation: 0,
        title: Text(
          tr('Frame analysis'),
          style: style(15, FontWeight.w700, p.textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Text(
              tr(
                'One plane frame per grid line, solved storey by storey for '
                "that line's own load. The column moment at a joint is the "
                "share the frame gives it, not the beam's full hogging. The "
                'frames are in-plane and carry gravity only: no lateral load, '
                'no diaphragm and no bracing between parallel lines, so a '
                'column moment here is a gravity moment and nothing else.',
              ),
              style: style(11.5, FontWeight.w400, p.textSecondary),
            ),
          ),
          const SizedBox(height: 14),
          if (_analysis.refusal != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                'No frame is solved: ${_analysis.refusal}. Enter the loads on '
                'the Loads screen and this page fills itself.',
                style: style(11.5, FontWeight.w400, p.warning),
              ),
            ),
          for (final line in _analysis.lines) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        line.name,
                        style: style(14, FontWeight.w700, p.textPrimary),
                      ),
                      const Spacer(),
                      Text(
                        trf('{0} storeys', ['${line.frame.storeys}']),
                        style: style(10.5, FontWeight.w500, p.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trf(
                      'load {0} kN   ·   reactions {1} kN   ·   out of balance {2} kN',
                      [
                        _n(line.frame.totalLoadKN, 1),
                        _n(line.frame.totalReactionKN, 1),
                        _n(
                          line.frame.totalReactionKN - line.frame.totalLoadKN,
                          4,
                        ),
                      ],
                    ),
                    style: style(11, FontWeight.w400, p.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trf('column moment at a joint, top {0} kNm, base {1} kNm', [
                      _n(_worst(line.frame.columnTopMomentsKNm)),
                      _n(_worst(line.frame.columnBaseMomentsKNm)),
                    ]),
                    style: style(11.5, FontWeight.w500, p.textPrimary),
                  ),
                  if (line.spaceTopKNm != null)
                    Text(
                      trf(
                        'the same joint in the 3D frame: top {0} kNm, base '
                        '{1} kNm, against the plane frame\'s {2} kNm',
                        [
                          _n(line.spaceTopKNm!.abs()),
                          _n(line.spaceBaseKNm?.abs() ?? 0),
                          _n(line.differenceKNm?.abs() ?? 0),
                        ],
                      ),
                      style: style(11, FontWeight.w400, p.textSecondary),
                    ),
                  Text(
                    trf('beam end moment, worst {0} kNm', [
                      _n(_worst(line.frame.beamEndMomentsKNm)),
                    ]),
                    style: style(11.5, FontWeight.w500, p.textPrimary),
                  ),
                  Text(
                    trf('column axial, worst {0} kN', [
                      _n(_worst(line.frame.columnAxialKN), 1),
                    ]),
                    style: style(11.5, FontWeight.w500, p.textPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
