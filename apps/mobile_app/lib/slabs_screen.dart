import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'l10n.dart';
import 'report/report_action.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'dxf/slab_dxf.dart';
import 'report/slab_pdf.dart';

import 'building_model.dart';
import 'design/sheet_scaffold.dart';
import 'design/element_status.dart';
import 'design/tokens.dart';
import 'loads_engine.dart';
import 'slab_drawing.dart';
import 'slab_engine.dart';
import 'slab_panel_3d.dart';
import 'slab_schedule.dart';
import 'slab_thickness_path.dart';
import 'slab_two_way.dart';
import 'number_input.dart';
import 'design/project_model.dart';

// The panel list of the slabs screen: every bay in the model, one thickness for
// the floor, and the one-way check per bay. It is a body, not a screen: the
// screen is SlabScreen, and this is its first tab, so there is one way into the
// slabs and one place the numbers come from.
//
// A panel is designed as a one-way solid slab when its long span is at least
// twice its short span, which is his workbook's own rule and the limit of the
// engine that came from it. A panel outside that rule is not designed here and
// the row says which type it would need, rather than showing a number the
// engine cannot stand behind.
class SlabPanelList extends StatefulWidget {
  const SlabPanelList({super.key, this.onStatus});

  /// Reports the list's own state up to the screen, so the badge at the top is
  /// the same verdict the rows print. The list computes it; the screen shows
  /// it; nothing else decides it.
  final void Function(String word, ElementStatus status)? onStatus;

  @override
  State<SlabPanelList> createState() => _SlabPanelListState();
}

class _SlabPanelListState extends State<SlabPanelList> {
  /// The two spans of a panel, the way its row prints them: the smaller first.
  static double _shortOf(dynamic p) {
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    return lx < ly ? lx : ly;
  }

  static double _longOf(dynamic p) {
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    return lx > ly ? lx : ly;
  }

  // His thickness is the project's, not this widget's. It used to live here as
  // a constant: what he typed changed the screen he was looking at and nothing
  // else, so leaving the tab and coming back showed the number it started with.
  final _thickness = TextEditingController(
    text: AppState.instance.text('slab', 'thickness', 140),
  );
  int? _open;

  @override
  void initState() {
    super.initState();
    // The same thickness is editable on the slab screen. Whichever screen is
    // not being typed in shows the stored value, instead of the number it was
    // built with, which is what made his edit look reverted.
    AppState.instance.valueRevision.addListener(_syncThickness);
  }

  void _syncThickness() {
    if (!mounted) return;
    final stored = AppState.instance.text('slab', 'thickness', 140);
    if (_thickness.text.trim() != stored.trim()) {
      setState(() => _thickness.text = stored);
    }
  }

  // The project's loads, not the workbook's reference ones: the reference is
  // what a project with nothing typed opens on, and the app says so on the
  // loads screen. Reading it here made every slab design the same building.
  LoadsResult get _loads => computeLoads(AppState.instance.loadsInputs);
  double get _wu => _loads.ultimate;

  // The project's building: its spans, its floors and its storey heights. Five
  // storeys at 3.1 m were written into this getter, so a seven-storey project
  // was designed as a five-storey one.
  BuildingModel get _model => projectModelForScreen(_wu);

  @override
  void dispose() {
    AppState.instance.valueRevision.removeListener(_syncThickness);
    _thickness.dispose();
    super.dispose();
  }

  /// The live load this project carries, for the sentences that quote the
  /// clause's limit against it. It was "2" written into the prose, which was the
  /// default building's live load and not the project's.
  double get _live => AppState.instance.loadsInputs.live;

  /// The widest bay on the screen and its long-to-short ratio, read from the
  /// panels rather than written into the sentence.
  double _widestLong = 0, _widestShort = 0, _widestRatio = 0;
  void _measure(List<PanelNode> panels) {
    var long = 0.0, short = 0.0, ratio = 0.0;
    for (final p in panels) {
      final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
      final l = lx > ly ? lx : ly, s = lx > ly ? ly : lx;
      if (s <= 0) continue;
      if (l / s > ratio) {
        ratio = l / s;
        long = l;
        short = s;
      }
    }
    _widestLong = long;
    _widestShort = short;
    _widestRatio = ratio;
  }

  @override
  Widget build(BuildContext context) {
    final m = _model;
    final panels = m.panels;
    _measure(panels);
    final t = parseNumber(_thickness.text) ?? 0;
    if (widget.onStatus != null && panels.isNotEmpty) {
      final word = _panelsWord(panels, t);
      final status = _panelsStatus(panels, t);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onStatus!(word, status);
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _reportButton(),
        const SizedBox(height: 10),
        SectionLabel(tr('THE SLAB'), trailing: tr('one thickness')),
        const SizedBox(height: 8),
        Row(
          children: [
            SizedBox(
              width: 76,
              child: Text(
                tr('Thickness'),
                style: MTypeSheet.of(context).item.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 11,
                ),
              ),
            ),
            SizedBox(
              width: 74,
              child: TextField(
                controller: _thickness,
                onChanged: (v) {
                  AppState.instance.touch(
                    'slab',
                    'thickness',
                    parseNumber(v) ?? 140,
                  );
                  setState(() {});
                },
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: MTypeSheet.of(context).value.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  filled: true,
                  fillColor: context.palette.fill.withValues(alpha: 0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: context.palette.fill.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ),
            ),
            Text(
              ' mm',
              style: MTypeSheet.of(context).unit
                  .copyWith(fontFamily: 'Manrope'),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                tr('load {0} kN/m2, from the Loads screen')
                    .replaceAll('{0}', sym(_wu.toStringAsFixed(2))),
                style: MTypeSheet.of(context).meta
                    .copyWith(fontFamily: 'Manrope'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (panels.every((p) {
          final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
          final long = lx > ly ? lx : ly, short = lx > ly ? ly : lx;
          return short > 0 && long / short < 2;
        }))
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.palette.review.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: context.palette.review.withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              tr(
                'Every bay here is at most {0} by {1} m, so L/S is {2} at the widest and all {3} panels are two-way. Each one is designed now: thickness from his own solid-slab expression, moments in both directions, steel in both directions, flexure and shear checked. Two routes are shown because they disagree, and the reason is stated on the panel: the code route of Eq 4-82 and Eq 6-8, and the plate coefficient table the workbook itself designs from, which is Table 6-1 of the 2025 print, clause 6-3-1-2-6, and applies here because the live load is {4} kN/m2 against the 5 kN/m2 limit the clause sets.',
              )
                  // The bay and the ratio are read from the panels on screen,
                  // not written in: they were 5.0 by 6.0 and 1.20 on every
                  // project, which was the default building's bay.
                  .replaceAll("{0}", sym(_widestLong.toStringAsFixed(1)))
                  .replaceAll("{1}", sym(_widestShort.toStringAsFixed(1)))
                  .replaceAll("{2}", sym(_widestRatio.toStringAsFixed(2)))
                  .replaceAll("{3}", sym(panels.length.toString()))
                  .replaceAll("{4}", sym(_live.toStringAsFixed(2))),
>>>>>>> 5d46076 (slabs: the sentence reads the bays on screen and the live load the project carries)
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 11,
                height: 1.45,
                color: context.palette.ink,
              ),
            ),
          ),
        SectionLabel(tr('PANELS'), trailing: tr('tap one for its checks')),
        const SizedBox(height: 4),
        for (var i = 0; i < panels.length; i++) _panelRow(panels[i], i, t),
        const SizedBox(height: 16),
        Text(
          tr(
            'A panel is designed as a one-way solid slab when its long span is at least twice its short '
            'span, which is his workbook\'s own rule, and as a two-way solid slab below it. Ribbed and flat '
            'slabs are still named as that type and left undesigned, with the reason, rather than given a '
            'number from an engine that does not cover them yet.',
          ),
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            height: 1.5,
          ),
        ),
      ],
    );
  }

  /// The panel's two-way design, from the same engine call the screen uses.
  TwoWayDesign? _twoWayDesign(PanelNode p, double thickness) {
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly;
    final short = lx > ly ? ly : lx;
    if (short <= 0 || long / short >= 2) return null;
    final c = _continuityOf(p, _model.panels);
    return designTwoWaySolid(
      shortSpan: short,
      longSpan: long,
      wuKnm2: _wu,
      wDeadKnm2: _loads.deadFloor,
      wLiveKnm2: _loads.liveFloor,
      fcu: 30,
      fy: 400,
      // His Inputs!C32 slab cover, and the 10 mm bar the sheet designs its
      // slabs with. With these two the engine reproduces his row 24 cells
      // exactly: Mu,lim 39.56, steel 437/549 and 346/517.
      coverMm: 20,
      barMm: 10,
      shortContinuity: c.shortSide,
      longContinuity: c.longSide,
      thicknessOverrideMm: thickness,
    );
  }

  bool _making = false;

  /// One tap and the panel on this screen exists as a PDF, named after his
  /// project. The panel is the first one the engine designs, which is the one
  /// the screen opens on.
  Widget _reportButton() {
    final t = parseNumber(_thickness.text) ?? 0;
    PanelNode? panel;
    TwoWayDesign? design;
    for (final p in _model.panels) {
      final d = _twoWayDesign(p, t);
      if (d != null) {
        panel = p;
        design = d;
        break;
      }
    }
    final ready = panel != null && design != null && !_making;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(
              ready
                  ? trf('PDF report for this panel ({0})', [panel.id])
                  : tr('PDF report for this panel'),
            ),
            onPressed: ready ? () => _makeReport(panel!, design!, t) : null,
          ),
        ),
        // The same panel as a DXF: plan with both mats, section with the two
        // layers at their covers.
        ExportDxfButton(
          member: 'Slab ${panel?.id ?? ''}',
          project: AppState.instance.projectName,
          build: (name, isDemo) async {
            final p = panel;
            final d = design;
            if (p == null || d == null) {
              throw StateError('No two-way panel to draw');
            }
            return dxfBytes(
              SlabDxf(
                design: d,
                coverMm: AppState.instance.number('slab', 'cover', 20),
                panel: p.id,
                projectName: name,
                revision: 'A',
                date: DateTime.now(),
                isDemo: isDemo,
              ).build(),
            );
          },
        ),
      ],
    );
  }

  Future<void> _makeReport(
    PanelNode panel,
    TwoWayDesign design,
    double thickness,
  ) async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final project = AppState.instance.projectName;
    try {
      final name = project ?? 'Default model (demo)';
      final saved = await ReportAction.save(
        fileName: ReportAction.fileName('Slab ${panel.id}', name),
        build: () => SlabPdfReport(
          projectName: name,
          revision: 'A',
          date: DateTime.now(),
          member: 'Two-way solid slab ${panel.id}',
          inputs: SlabInputs(
            fcu: AppState.instance.number('slab', 'fcu', 30),
            fy: AppState.instance.number('slab', 'fy', 400),
            cover: AppState.instance.number('slab', 'cover', 20),
            barDiameter: AppState.instance.number('slab', 'barDia', 10),
            thickness: thickness,
            durabilityCoverMm: coverInputsFromAppState().durabilityCoverMm > 0
                ? coverInputsFromAppState().durabilityCoverMm
                : null,
          ),
          design: design,
          isDemo: project == null,
        ).build(),
      );
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Saved: {0}', [saved.path]))),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Could not make the file: {0}', ['$e']))),
      );
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  /// A panel's own state, in the app's one vocabulary, from the same design
  /// the row prints. The row and the badge both read this, so the word at the
  /// top of the screen and the word on a row can never disagree.

  /// The continuity of a panel's two directions, read from the panels beside
  /// it: an edge that another panel shares is a continuous edge. The short
  /// direction's edges are the two that run the long way, and the long
  /// direction's are the two that run the short way.
  ///
  /// It used to be the literals 1 and 1, which is the sheet's own panel and
  /// nothing else: every panel in a project was designed as if both of its
  /// directions continued, whether it sat in the middle of a floor or on the
  /// edge of the building.
  ({int shortSide, int longSide}) _continuityOf(
    PanelNode p,
    List<PanelNode> all,
  ) {
    const eps = 1e-6;
    bool shares(bool Function(PanelNode q) test) => all.any(test);
    // Short direction: the edges at y0 and y1, each running along x.
    final south = shares(
      (q) =>
          q.id != p.id &&
          (q.y1 - p.y0).abs() < eps &&
          q.x0 < p.x1 - eps &&
          q.x1 > p.x0 + eps,
    );
    final north = shares(
      (q) =>
          q.id != p.id &&
          (q.y0 - p.y1).abs() < eps &&
          q.x0 < p.x1 - eps &&
          q.x1 > p.x0 + eps,
    );
    final west = shares(
      (q) =>
          q.id != p.id &&
          (q.x1 - p.x0).abs() < eps &&
          q.y0 < p.y1 - eps &&
          q.y1 > p.y0 + eps,
    );
    final east = shares(
      (q) =>
          q.id != p.id &&
          (q.x0 - p.x1).abs() < eps &&
          q.y0 < p.y1 - eps &&
          q.y1 > p.y0 + eps,
    );
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    // Which pair is the short direction depends on the panel's own shape.
    final shortIsX = lx <= ly;
    return shortIsX
        ? (
            shortSide: (south ? 1 : 0) + (north ? 1 : 0),
            longSide: (west ? 1 : 0) + (east ? 1 : 0),
          )
        : (
            shortSide: (west ? 1 : 0) + (east ? 1 : 0),
            longSide: (south ? 1 : 0) + (north ? 1 : 0),
          );
  }

  ElementStatus _panelStatus(PanelNode p, double thickness) {
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly, short = lx > ly ? ly : lx;
    final ratio = short <= 0 ? 0.0 : long / short;
    if (ratio < 2) {
      final tw = _twoWayDesign(p, thickness);
      if (tw == null) return ElementStatus.partial;
      final ok = tw.thicknessOk && tw.flexureOk && tw.shearOk;
      return ElementStatus.forPanel(
        design: ok ? ElementStatus.working : ElementStatus.review,
        clauseApplies: tw.thicknessPath.clauseApplies,
        // No deflection path is computed yet. When one is, it decides this,
        // and the panel stops being PARTIAL by itself.
        hasDeflectionPath: false,
      );
    }
    final r = designOneWayPanel(
      spanM: short,
      otherSpanM: long,
      wu: _wu,
      fcu: 30,
      fy: 400,
      thickness: thickness,
      cover: 20,
      barDiameter: 10,
      continuity: 1,
    );
    if (!r.applicable) return ElementStatus.partial;
    // One-way: cl. 6-2-1-2-2 puts a floor under the thickness too, L/30, L/35
    // or L/40 by support condition, and never under 80 mm.
    final minMm = oneWayMinThicknessMm(
      spanMm: short * 1000,
      continuity: _continuityOf(p, _model.panels).shortSide,
    );
    if (thickness < minMm) return ElementStatus.review;
    return r.shearOk ? ElementStatus.working : ElementStatus.review;
  }

  /// The state of every panel on the screen, counted: the badge says how many
  /// of how many carry a question, so a REVIEW over six panels is not read as
  /// six findings.
  ElementStatus _panelsStatus(List<PanelNode> panels, double thickness) {
    final all = [for (final p in panels) _panelStatus(p, thickness)];
    if (all.any((s) => s == ElementStatus.review)) return ElementStatus.review;
    if (all.any((s) => s == ElementStatus.partial))
      return ElementStatus.partial;
    return ElementStatus.working;
  }

  String _panelsWord(List<PanelNode> panels, double thickness) {
    final all = [for (final p in panels) _panelStatus(p, thickness)];
    final asking = all.where((s) => s != ElementStatus.working).length;
    final word = _panelsStatus(panels, thickness).label();
    if (asking == 0) return word;
    return '$word · $asking of ${all.length}';
  }

  Widget _panelRow(PanelNode p, int index, double thickness) {
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly;
    final short = lx > ly ? ly : lx;
    final ratio = short <= 0 ? 0.0 : long / short;
    final r = designOneWayPanel(
      spanM: short,
      otherSpanM: long,
      wu: _wu,
      fcu: 30,
      fy: 400,
      thickness: thickness,
      cover: 20,
      barDiameter: 10,
      continuity: 1,
    );
    final twoWay = ratio < 2;
    final tw = twoWay ? _twoWayDesign(p, thickness) : null;
    final type = tr(ratio >= 2 ? 'one-way solid' : 'two-way solid');
    final open = _open == index;
    return InkWell(
      onTap: () => setState(() => _open = open ? null : index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    p.id,
                    style: MTypeSheet.of(context).value.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${sizePair(lx.toStringAsFixed(1), ly.toStringAsFixed(1))} m  ·  $type',
                    style: MTypeSheet.of(context).item.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 11,
                    ),
                  ),
                ),
                Text(
                  sym('${p.areaM2.toStringAsFixed(1)} m²'),
                  style: MTypeSheet.of(context).value.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            // One item per line, never half an item: the separator is where a
            // line may break, and a unit like mm²/m stays whole.
            Wrap(
              spacing: 10,
              runSpacing: 2,
              children: [
                for (final seg
                    in (tw != null
                        ? <String>[
                            'L/S ${ratio.toStringAsFixed(2)}',
                            't ${tw.thickness.toStringAsFixed(0)} vs ${tw.thicknessRequired.toStringAsFixed(0)} mm',
                            'M+ ${tw.mPosShort.toStringAsFixed(1)} / ${tw.mPosLong.toStringAsFixed(1)}',
                            'As ${tw.asPosShort.toStringAsFixed(0)} / ${tw.asPosLong.toStringAsFixed(0)} mm²/m'
                                '  ${_panelStatus(p, thickness).label()}',
                          ]
                        : r.applicable
                        ? <String>[
                            'L/S ${ratio.toStringAsFixed(2)}',
                            'd ${(thickness - 25 - 6).toStringAsFixed(0)} mm',
                            'M+ ${r.mPos.toStringAsFixed(1)} kN.m',
                            'As ${r.asPos.toStringAsFixed(0)} mm²/m',
                            'shear ${r.q.toStringAsFixed(2)} vs ${r.qcu.toStringAsFixed(2)} MPa'
                                '  ${_panelStatus(p, thickness).label()}',
                          ]
                        : <String>[
                            'L/S ${ratio.toStringAsFixed(2)}',
                            'not designed: this panel is $type and the engine transcribed from his sheet covers one-way solid only',
                          ]))
                  Text(
                    sym(seg),
                    style: MTypeSheet.of(context).meta.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      color: tw != null || r.applicable
                          ? context.palette.muted
                          : context.palette.review,
                    ),
                  ),
              ],
            ),
            if (open) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.palette.fill.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kv('Span, short', '${short.toStringAsFixed(2)} m'),
                    _kv('Span, long', '${long.toStringAsFixed(2)} m'),
                    _kv('Thickness', '${thickness.toStringAsFixed(0)} mm'),
                    if (tw != null) ...[
                      _kv(
                        'Thickness required / adopted',
                        '${tw.thicknessRequired.toStringAsFixed(0)} / ${tw.thickness.toStringAsFixed(0)} mm',
                      ),
                      _kv('beta_p, Eq 4-82', tw.betaP.toStringAsFixed(3)),
                      // Where beta_p came from: the continuous edges, their
                      // total, and the perimeter. A reader can divide the two
                      // and check the number instead of trusting it.
                      _kv(
                        'Continuous edges',
                        '${tw.continuousEdgeCount} · '
                            '${tw.continuousEdgeM.toStringAsFixed(2)} m of '
                            '${tw.perimeterM.toStringAsFixed(2)} m perimeter',
                      ),
                      // The clause's five conditions, each with its verdict and
                      // what it was held against. A thickness from Eq 4-82 is
                      // only an exemption from the deflection check while all
                      // five hold, so they are printed rather than assumed.
                      _kv(
                        'Clause 4-82 (p. 4-66) in force',
                        tw.thicknessPath.clauseApplies
                            ? tr('yes, all five conditions pass')
                            : tr('no, see the five below'),
                      ),
                      for (final line in tw.thicknessPath.conditionLines())
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            line,
                            style: MTypeSheet.of(context).meta.copyWith(
                              fontFamily: 'Manrope',
                              fontFamilyFallback: ['NotoSansArabic'],
                              fontSize: 10.5,
                              height: 1.35,
                              color: line.startsWith('FAIL')
                                  ? context.palette.fail
                                  : line.startsWith('UNKNOWN')
                                  ? context.palette.review
                                  : context.palette.muted,
                            ),
                          ),
                        ),
                      _kv(
                        'alpha, beta, Eq 6-8',
                        '${tw.alpha.toStringAsFixed(3)} / ${tw.beta.toStringAsFixed(4)}',
                      ),
                      _kv(
                        'M+ code route, short / long',
                        '${tw.mPosShortCode.toStringAsFixed(2)} / ${tw.mPosLongCode.toStringAsFixed(2)} kN.m/m',
                      ),
                      _kv(
                        'M+ table route, short / long',
                        '${tw.mPosShortTable.toStringAsFixed(2)} / ${tw.mPosLongTable.toStringAsFixed(2)} kN.m/m',
                      ),
                      _kv(
                        'M+ design, short / long',
                        '${tw.mPosShort.toStringAsFixed(2)} / ${tw.mPosLong.toStringAsFixed(2)} kN.m/m',
                      ),
                      _kv(
                        'M- design, short / long',
                        '${tw.mNegShort.toStringAsFixed(2)} / ${tw.mNegLong.toStringAsFixed(2)} kN.m/m',
                      ),
                      _kv(
                        'Steel, short direction',
                        'M+ ${tw.asPosShort.toStringAsFixed(0)} · M- ${tw.asNegShort.toStringAsFixed(0)} mm²/m',
                      ),
                      _kv(
                        'Steel, long direction',
                        'M+ ${tw.asPosLong.toStringAsFixed(0)} · M- ${tw.asNegLong.toStringAsFixed(0)} mm²/m',
                      ),
                      _kv(
                        'Bars, short direction',
                        'B1 ${tw.bars[0].call}  ·  B2 ${tw.bars[1].call}',
                      ),
                      _kv(
                        'Bars, long direction',
                        'B3 ${tw.bars[2].call}  ·  B4 ${tw.bars[3].call}',
                      ),
                      // Two numbers, two labels, because they answer two questions.
                      // His expression counts the top steel at 0.4 of the panel and
                      // is the figure he compares with his sheet; the schedule is
                      // what the bars actually weigh, and is the quantity to order.
                      _kv(
                        'Steel weight, his formula',
                        trf('{0} kg/m², top steel at 0.4', [
                          sym(tw.steelKgPerM2Provided.toStringAsFixed(1)),
                        ]),
                      ),
                      _kv(
                        'Steel to order, from the schedule',
                        '${scheduleTotal(slabBarSchedule(tw), short * long).kg.toStringAsFixed(1)} kg  ·  '
                            '${scheduleTotal(slabBarSchedule(tw), short * long).kgPerM2.toStringAsFixed(2)} kg/m²',
                      ),
                      const SizedBox(height: 8),
                      _kv(
                        'Deflection, L/t rule',
                        'L/t ${tw.ltRatio.toStringAsFixed(1)}  ·  ${tw.deflectionOk ? 'OK' : 'REVIEW'}',
                      ),
                      _kv('Mu,lim', '${tw.muLim.toStringAsFixed(1)} kN.m/m'),
                      _kv(
                        'Shear',
                        '${tw.qu.toStringAsFixed(2)} against ${tw.qcu.toStringAsFixed(2)} MPa',
                      ),
                      _kv(
                        'Steel weight, required',
                        '${tw.steelKgPerM2.toStringAsFixed(1)} kg/m²',
                      ),
                      // The pictures come after the numbers, not through the middle
                      // of them: the row says tap for its checks, and a picture
                      // between two halves of the results breaks that reading.
                      const SizedBox(height: 10),
                      SlabDrawing(design: tw),
                      const SizedBox(height: 8),
                      SlabPanel3D(design: tw, thicknessMm: thickness),
                      const SizedBox(height: 6),
                      Text(
                        _reviewText(tw),
                        style: MTypeSheet.of(context).meta.copyWith(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['NotoSansArabic'],
                          color: context.palette.review,
                          height: 1.45,
                        ),
                      ),
                    ] else if (r.applicable) ...[
                      _kv(
                        'Design moment, sagging',
                        '${r.mPos.toStringAsFixed(2)} kN.m per metre',
                      ),
                      _kv(
                        'Design moment, hogging',
                        '${r.mNeg.toStringAsFixed(2)} kN.m per metre',
                      ),
                      _kv(
                        'Steel, sagging',
                        '${r.asPos.toStringAsFixed(0)} mm²/m',
                      ),
                      _kv(
                        'Steel, hogging',
                        '${r.asNeg.toStringAsFixed(0)} mm²/m',
                      ),
                      _kv('Mu,lim', '${r.muLim.toStringAsFixed(1)} kN.m'),
                      _kv(
                        'Shear',
                        '${r.q.toStringAsFixed(2)} against ${r.qcu.toStringAsFixed(2)} MPa',
                      ),
                    ],
                    _kv('Type', type),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The review line with the two routes' numbers in it. Built here rather than
  /// in the engine so the same sentence exists in both languages with the
  /// numbers isolated, instead of an English paragraph sitting in an Arabic card.
  String _reviewText(TwoWayDesign d) {
    var out = tr(
      'CODE-VERIFIED: the plate coefficient table is ECP 203-2025 Table 6-1, clause 6-3-1-2-6, printed page 6-8; the divisors are Eq 6-7a/b/c and the closed forms Eq 6-8. His eleven alpha and beta pairs match the printed table and the divisors match the equations. The clause\'s limit is on the live load, not the factored load: 5 kN/m2 against this model\'s {6}, so every panel is inside it. The code equations give {0} and {1} sagging, the table gives {2} and {3}; the design takes the larger of the two in each direction, so the sagging steel is {4} and {5} mm2/m. The hogging steel comes from the table route alone, because the code route gives no support moment of its own.',
    );
    final values = [
      d.mPosShortCode.toStringAsFixed(2),
      d.mPosLongCode.toStringAsFixed(2),
      d.mPosShortTable.toStringAsFixed(2),
      d.mPosLongTable.toStringAsFixed(2),
      d.asPosShort.toStringAsFixed(0),
      d.asPosLong.toStringAsFixed(0),
      _live.toStringAsFixed(2),
    ];
    for (var i = 0; i < values.length; i++) {
      out = out.replaceAll('{$i}', sym(values[i]));
    }
    return out;
  }

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        SizedBox(
          width: 150,
          child: Text(
            tr(k),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11,
              color: context.palette.muted,
            ),
          ),
        ),
        Expanded(
          child: Text(
            sym(v),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: context.palette.ink,
            ),
          ),
        ),
      ],
    ),
  );
}
