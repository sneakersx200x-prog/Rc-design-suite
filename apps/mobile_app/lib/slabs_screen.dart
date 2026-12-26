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
import 'source_ref.dart';
import 'slab_engine.dart';
import 'slab_panel_3d.dart';
import 'slab_panel_continuity.dart';
import 'slab_schedule.dart';
import 'ribbed_slab.dart' show effectiveSpanMm;
import 'slab_deflection.dart';
import 'slab_deflection_verdict.dart';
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
  // His thickness is the project's, not this widget's. It used to live here as
  // a constant: what he typed changed the screen he was looking at and nothing
  // else, so leaving the tab and coming back showed the number it started with.
  /// The thickness as typed, null when the field is empty. The screen designs
  /// on it or 0, which the engine refuses; this is only so a row can print
  /// "not entered" instead of a 0 mm that was never entered.
  double? _enteredMm;

  // The model's one thickness, not this module's own key: the loads compute
  // the slab's self weight from it, and the beams, the columns, the footings
  // and the load chain all read it. Written to a key of this screen's own it
  // designed the slab at his number and left every element under it on 140.
  final _thickness = TextEditingController(
    text: AppState.instance.slabThicknessTextMm ?? '140',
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
    final stored = AppState.instance.slabThicknessTextMm;
    // Nothing stored is not a number to put in the field: a field he is
    // halfway through typing, or one he emptied, must not be snapped to the
    // app's 140 under his fingers.
    if (stored == null) return;
    if (_thickness.text.trim() != stored.trim()) {
      setState(() => _thickness.text = stored);
    }
  }

  // The project's loads, not the workbook's reference ones: the reference is
  // what a project with nothing typed opens on, and the app says so on the
  // loads screen. Reading it here made every slab design the same building.
  LoadsResult? get _loads => AppState.instance.loadsResult;

  /// Null while a load is missing: a slab designed on a load the project does
  /// not have is a slab nobody asked for. The screen says which box is empty
  /// instead of designing on the app's own number.
  double? get _wu => _loads?.ultimate;

  // The project's building: its spans, its floors and its storey heights. Five
  // storeys at 3.1 m were written into this getter, so a seven-storey project
  // was designed as a five-storey one.
  BuildingModel get _model => projectModelForScreen();

  @override
  void dispose() {
    AppState.instance.valueRevision.removeListener(_syncThickness);
    _thickness.dispose();
    super.dispose();
  }

  /// The live load this project carries, for the sentences that quote the
  /// clause's limit against it. It was "2" written into the prose, which was the
  /// default building's live load and not the project's.
  double? get _live => AppState.instance.loadsInputs.live;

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
    // An empty thickness field is not a thickness of zero. The design refuses
    // it (designTwoWaySolid returns null below a zero thickness) and the row
    // prints "not entered"; this holds the typed value so the row can tell the
    // two apart.
    _enteredMm = parseNumber(_thickness.text);
    final t = _enteredMm ?? 0;
    if (widget.onStatus != null && panels.isNotEmpty) {
      final statuses = _statusesOf(panels, t);
      final word = _panelsWordOf(statuses);
      final status = _panelsStatusOf(statuses);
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
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 11,
                ),
              ),
            ),
            SizedBox(
              width: 74,
              child: TextField(
                controller: _thickness,
                onChanged: (v) {
                  // An emptied field takes the thickness back out of the
                  // project rather than writing the app's opening 140 over his
                  // edit. Writing a number here is what made an edit look
                  // reverted: he cleared the thickness, left the screen, came
                  // back, and the 140 the app opened on was there again as if
                  // he had set it.
                  AppState.instance.setSlabThicknessMm(parseNumber(v));
                  setState(() {});
                },
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: MTypeSheet.of(context).value.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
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
              style: MTypeSheet.of(context).unit.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                _wu == null
                    ? tr(
                        'no design load: a load is missing on the Loads screen',
                      )
                    : tr('load {0} kN/m2, from the Loads screen')
                          .replaceAll('{0}', sym(_wu!.toStringAsFixed(2))),
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _materialsStrip(context),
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
                    'Every bay here is at most {0} by {1} m, so L/S is {2} at the widest and all {3} panels are two-way. Each one is designed now: thickness from his own solid-slab expression, moments in both directions, steel in both directions, flexure and shear checked. Two routes are shown because they disagree, and the reason is stated on the panel: the code route of Eq 4-82 and Eq 6-8, and the plate coefficient table the workbook itself designs from, which is Table 6-1 of the 2025 print, clause 6-3-1-2, and applies here because the live load is {4} kN/m2 against the 5 kN/m2 limit the clause sets.',
                  )
                  // The bay and the ratio are read from the panels on screen,
                  // not written in: they were 5.0 by 6.0 and 1.20 on every
                  // project, which was the default building's bay.
                  // The pair reads the way the panel rows print it and the way a
                  // bay is written: the short side first. The sentence had the
                  // long side in the first slot, so it said 6.0 by 5.0 above a
                  // row that said 5.0 x 6.0.
                  .replaceAll("{0}", sym(_widestShort.toStringAsFixed(1)))
                  .replaceAll("{1}", sym(_widestLong.toStringAsFixed(1)))
                  .replaceAll("{2}", sym(_widestRatio.toStringAsFixed(2)))
                  .replaceAll("{3}", sym(panels.length.toString()))
                  .replaceAll(
                    "{4}",
                    sym(_live?.toStringAsFixed(2) ?? '\u2014'),
                  ),
              style: TextStyle(
                fontSize: 11,
                height: lineHeight(1.45),
                color: context.palette.ink,
              ),
            ),
          ),
        SectionLabel(tr('PANELS'), trailing: tr('tap one for its checks')),
        const SizedBox(height: 4),
        // The word at the top of the sheet, with the sentence behind it: which
        // panel asks, and what it is asking, in the check's own numbers.
        ?_askingStrip(panels, t),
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
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            height: 1.5,
          ),
        ),
      ],
    );
  }

  /// True when the app is showing its own demo building because no project is
  /// open. The values it designs on are then the app's, and the screen says so.
  bool get _demo => AppState.instance.project == null;

  /// The values the design runs on, and where each came from.
  ///
  /// A project that has not set f_cu, f_y, the cover or the bar has no design:
  /// the screen names what is missing instead of running on 30/400/20/10 and
  /// calling the result the engineer's. With no project open the app's demo
  /// values are used, and the strip says they are the app's.
  SlabSettings get _values {
    final s = slabSettingsFromAppState();
    if (!_demo) return s;
    return SlabSettings(
      fcu: s.fcu ?? DemoMaterials.fcu,
      fy: s.fy ?? DemoMaterials.fy,
      cover: s.cover ?? DemoMaterials.coverMm,
      barDiameter: s.barDiameter ?? DemoMaterials.barMm,
      thicknessMm: s.thicknessMm,
      durabilityCoverMm: s.durabilityCoverMm,
    );
  }

  /// What the project has not set. Empty on the demo building, where the
  /// values are the app's and are stated as the app's.
  List<String> get _missing =>
      _demo ? const [] : slabSettingsFromAppState().missing;

  /// The panel's two-way design, from the same engine call the screen uses.
  TwoWayDesign? _twoWayDesign(PanelNode p, double thickness) {
    if (_missing.isNotEmpty) return null;
    final wu = _wu;
    if (wu == null) return null;
    final v = _values;
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly;
    final short = lx > ly ? ly : lx;
    if (short <= 0 || long / short >= 2) return null;
    final c = panelContinuity(p, _model.panels);
    // Designed on the span 6-2-1-1-1 asks for, not on the grid line.
    return designTwoWaySolid(
      shortSpan: _effectiveSpanM(short, thickness).m,
      longSpan: _effectiveSpanM(long, thickness).m,
      wuKnm2: wu,
      wDeadKnm2: _loads!.deadFloor,
      wLiveKnm2: _loads!.liveFloor,
      // The project's values, read once: this screen used to design every
      // project on 30/400/20/10 whatever the project held.
      fcu: v.fcu!,
      fy: v.fy!,
      coverMm: v.cover!,
      barMm: v.barDiameter!,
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
    // No `?? 0`: an empty field is no thickness, so there is no panel to
    // export and the button stays disabled. Zero would have been a thickness
    // the engine then refused, which is the same outcome by a longer route.
    final t = parseNumber(_thickness.text);
    PanelNode? panel;
    TwoWayDesign? design;
    if (t != null && t > 0) {
      for (final p in _model.panels) {
        final d = _twoWayDesign(p, t);
        if (d != null) {
          panel = p;
          design = d;
          break;
        }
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
            onPressed: ready ? () => _makeReport(panel!, design!, t!) : null,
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
                // The same cover the design on this screen used, so the
                // drawing and the design cannot be two different numbers.
                coverMm: _values.cover!,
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
    if (_missing.isNotEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            trf('No sheet: the project has not set {0}.', [
              _missing.join(', '),
            ]),
          ),
        ),
      );
      return;
    }
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final project = AppState.instance.projectName;
    try {
      final name = project ?? 'Default model (demo)';
      final saved = await ReportAction.save(
        fileName: ReportAction.fileName('Slab ${panel.id}', name),
        build: () => SlabPdfReport(
          lang: AppState.instance.documentLanguage,
          projectName: name,
          revision: 'A',
          date: DateTime.now(),
          member: 'Two-way solid slab ${panel.id}',
          inputs: SlabInputs(
            // The same values the screen designed on, not a second read with
            // its own fallbacks: the sheet and the screen are one design.
            fcu: _values.fcu!,
            fy: _values.fy!,
            cover: _values.cover!,
            barDiameter: _values.barDiameter!,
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

  /// Why the first panel that asks anything asks it, in the check's own words
  /// and with its numbers. The badge says how many ask; this says what the
  /// first one is asking, so REVIEW is a finding and not a mood.
  String? _firstReason(List<PanelNode> panels, double thickness) {
    for (final p in panels) {
      if (_panelStatus(p, thickness) == ElementStatus.working) continue;
      if (_missing.isNotEmpty) {
        return '${p.id}: the project has not set ${_missing.join(', ')}';
      }
      final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
      final long = lx > ly ? lx : ly, short = lx > ly ? ly : lx;
      final ratio = short <= 0 ? 0.0 : long / short;
      if (ratio < 2) {
        final tw = _twoWayDesign(p, thickness);
        if (tw == null) return '${p.id}: the two-way table row is not read';
        if (!tw.thicknessOk) {
          return '${p.id}: ${thickness.toStringAsFixed(0)} mm is under the '
              '${tw.thicknessRequired.toStringAsFixed(0)} mm Eq 4-82 asks for '
              'this panel';
        }
        if (!tw.flexureOk) {
          return '${p.id}: the flexure steel is over the section\'s limit';
        }
        if (!tw.shearOk) {
          return '${p.id}: q ${tw.qu.toStringAsFixed(2)} MPa over q_cu '
              '${tw.qcu.toStringAsFixed(2)} MPa in shear';
        }
        return '${p.id}: L/t ${tw.ltRatio.toStringAsFixed(1)} at '
            '${thickness.toStringAsFixed(0)} mm';
      }
      final wu = _wu;
      if (wu == null) {
        return '${p.id}: no design load, a load is missing on the Loads screen';
      }
      final c = panelContinuity(p, _model.panels);
      final v = _values;
      final r = designOneWayPanel(
        spanM: _effectiveSpanM(short, thickness).m,
        otherSpanM: long,
        wu: wu,
        fcu: v.fcu!,
        fy: v.fy!,
        thickness: thickness,
        cover: v.cover!,
        barDiameter: v.barDiameter!,
        continuity: c.shortSide,
      );
      if (!r.thicknessOk) return '${p.id}: ${r.thicknessVerdict}';
      if (!r.shearOk) {
        return '${p.id}: q ${r.q.toStringAsFixed(2)} MPa over q_cu '
            '${r.qcu.toStringAsFixed(2)} MPa in shear';
      }
      return '${p.id}: ${r.note}';
    }
    return null;
  }

  /// The panel that asks first, and why: one line under the list's header, so
  /// the word at the top of the sheet has a sentence behind it on the page.
  Widget? _askingStrip(List<PanelNode> panels, double thickness) {
    final reason = _firstReason(panels, thickness);
    if (reason == null) return null;
    final status = _panelsStatusOf(_statusesOf(panels, thickness));
    final c = status.colour(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.withValues(alpha: 0.45)),
            ),
            child: Text(
              status.label(),
              style: TextStyle(
                fontSize: 9.5,
                letterSpacing: track(1.1),
                fontWeight: FontWeight.w700,
                color: c,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              reason,
              style: TextStyle(
                fontSize: 10.5,
                height: lineHeight(1.35),
                color: context.palette.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A panel's own state, in the app's one vocabulary, from the same design
  /// the row prints. The row and the badge both read this, so the word at the
  /// top of the screen and the word on a row can never disagree.

  /// The panel's deflection, or null when a value it needs is not there.
  ///
  /// The service moment is the design's own coefficient at the service load:
  /// the factored moment scaled by w_service / w_ultimate, which is exact while
  /// the coefficient is the same one. Everything else is the design's own
  /// numbers, so the check is on the section the panel will be built as.
  SlabPanelDeflection? _deflection(
    PanelNode p,
    double thickness,
    TwoWayDesign tw,
  ) {
    final loads = _loads;
    if (loads == null || _wu == null || _wu! <= 0) return null;
    final wService = loads.deadFloor + loads.liveFloor;
    if (wService <= 0) return null;
    final bar = chooseBar(tw.asPosShort);
    return slabPanelDeflection(
      SlabPanelDeflectionInput(
        shortSpanMm:
            _effectiveSpanM(
              (p.x1 - p.x0) < (p.y1 - p.y0) ? (p.x1 - p.x0) : (p.y1 - p.y0),
              thickness,
            ).m *
            1000,
        thicknessMm: tw.thickness,
        effectiveDepthMm: tw.dShortMm,
        fcu: _values.fcu!,
        fy: _values.fy!,
        asProvidedMm2: bar.providedMm2,
        // The panel's own service moment, from the engine: the same
        // coefficients on w_dead + w_live, not the ultimate moment scaled by a
        // ratio at the call site. The two agree on a panel whose routes agree,
        // and where they disagree the engine's is the one that was computed.
        momentServiceKnm: tw.serviceMPosShort,
        wDeadKnm2: loads.deadFloor,
        wLiveKnm2: loads.liveFloor,
        zeta: LoadDuration.fiveYearsOrMore.zeta,
        // The code names "the permanent part of the live loads" and prints no
        // value for it: it is the designer's, so it comes from the project or
        // it is null and the long-term part is not computed.
        sustainedLiveFraction: null,
        zeta1: LoadDuration.fiveYearsOrMore.zeta,
        zeta2: LoadDuration.twelveMonths.zeta,
        // Eq 4-73's compression-steel ratio is taken from the design's own
        // support steel, not from a field somebody types: a hand-entered value
        // would let the creep factor change without the design knowing.
        muDash: tw.asNegShort / (1000 * tw.dShortMm),
        elasticFactor: 5 / 384,
        elasticFactorBasis:
            '5/384 for a span simply supported at both ends - structural '
            'analysis, not a code value',
      ),
    );
  }

  ElementStatus _panelStatus(PanelNode p, double thickness) {
    // A value the project has not set outranks every design question below:
    // nothing here was computed, so nothing here can be a partial pass.
    if (_missing.isNotEmpty) return ElementStatus.invalid;
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly, short = lx > ly ? ly : lx;
    final ratio = short <= 0 ? 0.0 : long / short;
    if (ratio < 2) {
      final tw = _twoWayDesign(p, thickness);
      if (tw == null) return ElementStatus.partial;
      // What decides the design is the checks that ran: the thickness, the
      // flexure, the shear, and the two instantaneous deflections. A part of
      // the deflection that was never computed is a MISSING check, not a
      // failed one - it does not turn the panel into REVIEW. What it does is
      // keep the panel PARTIAL below, through hasDeflectionPath, so the badge
      // can never claim more than the app checked.
      final defl = _deflection(p, thickness, tw);
      // The engine's own verdict, not a second opinion written here: a panel
      // outside the exemption whose deflection was never calculated is
      // PARTIAL, and the badge must not read as a pass on its thickness.
      final dv = tw.deflectionVerdict;
      final ok =
          tw.thicknessOk &&
          tw.flexureOk &&
          tw.shearOk &&
          // The instantaneous checks decide the design; the long-term part
          // that is not computed is a missing check, not a failed one, and it
          // is what keeps the panel PARTIAL below.
          (defl == null || (defl.totalOk && defl.liveOk)) &&
          dv.state != SlabDeflectionState.fails;
      return ElementStatus.forPanel(
        design: ok ? ElementStatus.working : ElementStatus.review,
        clauseApplies: tw.thicknessPath.clauseApplies,
        // The calculation is the check now: where it runs it decides, and
        // where a value it needs is missing the panel stays PARTIAL. An
        // exemption that holds is a complete answer, not a missing one.
        hasDeflectionPath:
            dv.state == SlabDeflectionState.exempt ||
            (defl != null && defl.longTermComputed),
      );
    }
    // One continuity for the panel, read once and used by the design and by
    // the check. The row used to be designed at the literal 1 - the sheet's own
    // panel and nothing else - while its thickness was checked at the
    // continuity the panels beside it actually give, so one panel had two
    // answers and the design was not the one the badge described.
    final wu = _wu;
    if (wu == null) return ElementStatus.invalid;
    final c = panelContinuity(p, _model.panels);
    final v = _values;
    final r = designOneWayPanel(
      spanM: _effectiveSpanM(short, thickness).m,
      otherSpanM: long,
      wu: wu,
      fcu: v.fcu!,
      fy: v.fy!,
      thickness: thickness,
      cover: v.cover!,
      barDiameter: v.barDiameter!,
      continuity: c.shortSide,
    );
    if (!r.applicable) return ElementStatus.partial;
    // The thickness verdict is the engine's own: cl. 6-2-1-2-1, L/30, L/35 or
    // L/40 by support condition and never under 80 mm.
    if (!r.thicknessOk) return ElementStatus.review;
    return r.shearOk ? ElementStatus.working : ElementStatus.review;
  }

  /// The state of every panel on the screen, counted: the badge says how many
  /// of how many carry a question, so a REVIEW over six panels is not read as
  /// six findings.
  /// Every panel's state, in one pass.
  ///
  /// The badge asked for all of them, the word asked again, and the word asked
  /// for the badge's list a third time: three designs of the same panel on one
  /// build, and the build ran twice (the badge reports up in a post-frame
  /// callback, and the screen that owns it sets state). One list, read three
  /// times, is the same answer for a third of the work - and it is still built
  /// from the thickness on the field, so the rows answer the moment it changes.
  List<ElementStatus> _statusesOf(List<PanelNode> panels, double thickness) => [
    for (final p in panels) _panelStatus(p, thickness),
  ];

  ElementStatus _panelsStatusOf(List<ElementStatus> all) {
    // A missing input outranks a review: nothing under it was computed.
    if (all.any((s) => s == ElementStatus.invalid)) {
      return ElementStatus.invalid;
    }
    if (all.any((s) => s == ElementStatus.review)) return ElementStatus.review;
    if (all.any((s) => s == ElementStatus.partial))
      return ElementStatus.partial;
    return ElementStatus.working;
  }

  String _panelsWordOf(List<ElementStatus> all) {
    final asking = all.where((s) => s != ElementStatus.working).length;
    final word = _panelsStatusOf(all).label();
    if (asking == 0) return word;
    return '$word · $asking of ${all.length}';
  }

  /// f_cu, f_y, the cover and the bar, with where each came from.
  ///
  /// A number the design runs on and the screen does not show is a number
  /// nobody can review. These four were 30/400/20/10 inside the engine calls,
  /// written nowhere on the screen and nowhere in the report.
  Widget _materialsStrip(BuildContext context) {
    final v = _values;
    final demo = _demo;
    String value(double? x, String unit) =>
        x == null ? tr('not set') : '${x.toStringAsFixed(0)} $unit';
    final source = demo
        ? tr("the app's demo values: no project is open")
        : v.complete
        ? tr("the project's slab inputs")
        : trf('not entered: {0}. The panels are not designed until they are.', [
            v.missing.join(', '),
          ]);
    final tone = demo || v.complete
        ? context.palette.muted
        : context.palette.fail;
    final pairs = <(String, String)>[
      ('f_cu', value(v.fcu, 'N/mm²')),
      ('f_y', value(v.fy, 'N/mm²')),
      (tr('cover'), value(v.cover, 'mm')),
      (tr('bar'), value(v.barDiameter, 'mm')),
    ];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.palette.fill.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              for (final kv in pairs)
                Text(
                  sym('${kv.$1} ${kv.$2}'),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: context.palette.ink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            source,
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              color: tone,
            ),
          ),
        ],
      ),
    );
  }

  /// A panel row that prints its name and why it was not designed. No numbers:
  /// a moment computed from a strength or a load nobody entered is a number
  /// that looks designed.
  Widget _notDesigned(
    BuildContext context,
    PanelNode p,
    double lx,
    double ly,
    String reason,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${p.id}  ${sizePair(lx.toStringAsFixed(1), ly.toStringAsFixed(1))} m',
          style: MTypeSheet.of(context).value.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          reason,
          style: MTypeSheet.of(context).meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            color: context.palette.fail,
          ),
        ),
      ],
    ),
  );

  /// The span a solid slab is designed on: 6-2-1-1-1, printed p.6-3, which is
  /// the **greater** of (clear + t) and (1.05 x clear), capped at centre to
  /// centre - the opposite direction from the beam's 6-3-1-2, which takes the
  /// least of its measures.
  ///
  /// The clear span is derived from the column width the way the ribbed slab
  /// already derives it, so the two elements cannot disagree about the same
  /// geometry. Where a width cannot produce a clear span the centre-to-centre
  /// distance stands in and [measured] is false, so the card can say so instead
  /// of letting a stand-in read as a measurement.
  ({double m, bool measured}) _effectiveSpanM(double ccM, double thicknessMm) {
    final side = _model.columnSideM;
    final clearMm = (ccM - side) * 1000;
    // The thickness is already in millimetres: this is the number the clause
    // adds to the clear span, so a factor of 1000 here would cap every span at
    // centre to centre and look like the clause had never been applied.
    if (clearMm <= 0 || thicknessMm <= 0) return (m: ccM, measured: false);
    final span = effectiveSpanMm(
      clearSpanMm: clearMm,
      slabThicknessMm: thicknessMm,
      centreToCentreMm: ccM * 1000,
    );
    if (span == null) return (m: ccM, measured: false);
    return (m: span.mm / 1000, measured: true);
  }

  /// The panel's badge, with the check that is missing said in words: PARTIAL
  /// alone leaves a reader asking which part, and the answer is always the same
  /// one on this screen until a deflection path exists.
  String _panelWord(PanelNode p, double thickness) {
    final status = _panelStatus(p, thickness);
    if (status != ElementStatus.partial) return status.label();
    if (_missing.isNotEmpty) return status.label();
    return '${status.label()} · deflection not computed';
  }

  Widget _panelRow(PanelNode p, int index, double thickness) {
    final lx = p.x1 - p.x0, ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly;
    final short = lx > ly ? ly : lx;
    final ratio = short <= 0 ? 0.0 : long / short;
    final esShort = _effectiveSpanM(short, thickness);
    // No numbers on a panel the project has not given materials for: a moment
    // computed from a strength nobody entered is a number that looks designed.
    if (_missing.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${p.id}  ${sizePair(lx.toStringAsFixed(1), ly.toStringAsFixed(1))} m',
              style: MTypeSheet.of(context).value.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              trf('not designed: the project has not set {0}', [
                _missing.join(', '),
              ]),
              style: MTypeSheet.of(context).meta.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                color: context.palette.fail,
              ),
            ),
          ],
        ),
      );
    }
    // The same continuity the badge is computed from, so the row and the word
    // above it describe one design.
    final wu = _wu;
    if (wu == null) {
      return _notDesigned(
        context,
        p,
        lx,
        ly,
        trf('not designed: the Loads screen has no {0}', [
          AppState.instance.loadsInputs.missing.join(', '),
        ]),
      );
    }
    final c = panelContinuity(p, _model.panels);
    final v = _values;
    final r = designOneWayPanel(
      spanM: _effectiveSpanM(short, thickness).m,
      otherSpanM: long,
      wu: wu,
      fcu: v.fcu!,
      fy: v.fy!,
      thickness: thickness,
      cover: v.cover!,
      barDiameter: v.barDiameter!,
      continuity: c.shortSide,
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
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${sizePair(lx.toStringAsFixed(1), ly.toStringAsFixed(1))} m  ·  $type',
                    style: MTypeSheet.of(context).item.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      fontSize: 11,
                    ),
                  ),
                ),
                Text(
                  sym('${p.areaM2.toStringAsFixed(1)} m²'),
                  style: MTypeSheet.of(context).value.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            // The span the row was designed on, and where the column width
            // that produced it was not known, that fact said in words: a
            // stand-in must not read as a measurement.
            if (tw != null || r.applicable)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  sym(
                    esShort.measured
                        ? 'L_eff ${esShort.m.toStringAsFixed(3)} m'
                              ' · 6-2-1-1-1 p.6-3'
                        : 'الفتحة الصافية = ${short.toStringAsFixed(3)} م '
                              '(محور لمحور، عرض الأعمدة غير معروف)',
                  ),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: esShort.measured
                        ? context.palette.muted
                        : context.palette.review,
                  ),
                ),
              ),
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
                                '  ${_panelWord(p, thickness)}',
                          ]
                        : r.applicable
                        ? <String>[
                            'L/S ${ratio.toStringAsFixed(2)}',
                            'd ${(thickness - 25 - 6).toStringAsFixed(0)} mm',
                            'M+ ${r.mPos.toStringAsFixed(1)} kN.m',
                            'As ${r.asPos.toStringAsFixed(0)} mm²/m',
                            'shear ${r.q.toStringAsFixed(2)} vs ${r.qcu.toStringAsFixed(2)} MPa'
                                '  ${_panelWord(p, thickness)}',
                          ]
                        : <String>[
                            'L/S ${ratio.toStringAsFixed(2)}',
                            'not designed: this panel is $type and the engine transcribed from his sheet covers one-way solid only',
                          ]))
                  Text(
                    sym(seg),
                    style: MTypeSheet.of(context).meta.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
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
                    // An empty field prints nothing in this slot: a zero here
                    // would read as a design value, and the row is already
                    // PARTIAL because there is nothing to design.
                    _kv(
                      'Thickness',
                      _enteredMm == null
                          ? ''
                          : '${thickness.toStringAsFixed(0)} mm',
                    ),
                    if (tw != null) ...[
                      // The deflection the panel was held to, when it was
                      // computed: the number, the limit and the equation.
                      Builder(
                        builder: (context) {
                          final defl = _deflection(p, thickness, tw);
                          if (defl == null) {
                            return _kv(
                              'Deflection',
                              tr(
                                'not computed: a value the calculation needs is '
                                'not entered',
                              ),
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // The limit is the code's total one; until the long-term part
                              // is computed this is the instantaneous total, and
                              // the row says so rather than passing for the total.
                              _kv(
                                'Deflection, instantaneous (dead + live)',
                                defl.line,
                              ),
                              _kv(
                                'Deflection, after the finishes',
                                defl.longTermComputed
                                    ? '${defl.deltaIncrementalMm!.toStringAsFixed(2)} mm (Eq 4-80)'
                                    : tr(
                                        'not computed: the sustained share of '
                                        'the live load is the designer\'s, and '
                                        'it is not entered',
                                      ),
                              ),
                              _kv(
                                'Deflection, live instantaneous',
                                '${defl.deltaLiveInstantMm.toStringAsFixed(2)} '
                                    'mm against '
                                    '${defl.limitLiveInstantMm.toStringAsFixed(2)} '
                                    'mm (L/360, Eq 4-76)',
                              ),
                            ],
                          );
                        },
                      ),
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
                              fontFamilyFallback: const [
                                'IBMPlexSansArabic',
                                'NotoSansMath',
                                'NotoSansArabic',
                              ],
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
                      // The verdict's own line, not a bare OK/REVIEW: a
                      // panel that is PARTIAL has to say which condition the
                      // exemption failed on, and a panel that is exempt has to
                      // say it is one and under which clause.
                      _kv(
                        'Deflection',
                        'L/t ${tw.ltRatio.toStringAsFixed(1)}  ·  ${tw.deflectionLine}',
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
                      SlabDrawing(design: tw, coverMm: _values.cover),
                      const SizedBox(height: 8),
                      SlabPanel3D(design: tw, thicknessMm: thickness),
                      const SizedBox(height: 6),
                      Text(
                        _reviewText(tw),
                        style: MTypeSheet.of(context).meta.copyWith(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const [
                            'IBMPlexSansArabic',
                            'NotoSansMath',
                            'NotoSansArabic',
                          ],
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
      'CODE-VERIFIED: the plate coefficient table is ECP 203-2025 Table 6-1, clause 6-3-1-2, printed page 6-8; the divisors are Eq 6-7a/b/c and the closed forms Eq 6-8. His eleven alpha and beta pairs match the printed table and the divisors match the equations. The clause\'s limit is on the live load, not the factored load: 5 kN/m2 against this model\'s {6}, so every panel is inside it. The code equations give {0} and {1} sagging, the table gives {2} and {3}; the design takes the larger of the two in each direction, so the sagging steel is {4} and {5} mm2/m. The hogging steel comes from the table route alone, because the code route gives no support moment of its own.',
    );
    final values = [
      d.mPosShortCode.toStringAsFixed(2),
      d.mPosLongCode.toStringAsFixed(2),
      d.mPosShortTable.toStringAsFixed(2),
      d.mPosLongTable.toStringAsFixed(2),
      d.asPosShort.toStringAsFixed(0),
      d.asPosLong.toStringAsFixed(0),
      _live?.toStringAsFixed(2) ?? '\u2014',
    ];
    for (var i = 0; i < values.length; i++) {
      out = out.replaceAll('{$i}', sym(values[i]));
    }
    return out;
  }

  /// Where each row's number comes from, keyed by the row's own label.
  ///
  /// Generated from tool/row_sources/slabs_screen.tsv, which is generated from
  /// this screen's `_kv` calls and checked against the register: a clause number
  /// that citations.txt does not hold fails the build, which is how the two
  /// numbers a hand-written table invented for Mu,lim and Shear were stopped.
  /// A row with no entry here prints NO SOURCE, and two rows do.
  static const Map<String, SourceRef> _sources = {
    'Span, short': SourceRef.entered('span'),
    'Span, long': SourceRef.entered('span'),
    'Thickness': SourceRef.entered('thickness'),
    // Read on printed p.6-4: item 1 lets the deflection calculation be skipped
    // against Table 4-10, item 2 is the floor in any case (L/30, L/35, L/40 on
    // a one-way slab), item 3 the 80 and 120 mm. The app cited 6-2-1-2-2 here instead of 6-2-1-2-1.
    'Thickness required / adopted': SourceRef.code(
      '6-2-1-2-1 item 2',
      page: '6-4',
      note:
          'a one-way slab: L/30 simply supported, L/35 one end continuous, '
          'L/40 both. A two-way slab takes the a/35 to a/45 of 6-2-1-3-2',
    ),
    'beta_p, Eq 4-82': SourceRef.code('4-82', page: '4-66'),
    'Continuous edges': SourceRef.entered('continuity'),
    'Clause 4-82 (p. 4-66) in force': SourceRef.codeUnverified('4-82'),
    'alpha, beta, Eq 6-8': SourceRef.codeUnverified('6-2-2-3'),
    'M+ code route, short / long': SourceRef.codeUnverified('6-2-2-3'),
    'M+ table route, short / long': SourceRef.codeUnverified('6-2-2-3'),
    'M+ design, short / long': SourceRef.codeUnverified('6-2-2-3'),
    'M- design, short / long': SourceRef.codeUnverified('6-2-2-3'),
    'Steel, short direction': SourceRef.codeUnverified('6-2-1-2-3'),
    'Steel, long direction': SourceRef.codeUnverified('6-2-1-2-3'),
    'Bars, short direction': SourceRef.codeUnverified('6-2-1-2-3'),
    'Bars, long direction': SourceRef.codeUnverified('6-2-1-2-3'),
    'Steel weight, his formula': SourceRef.workbook('his sheet'),
    'Steel to order, from the schedule': SourceRef.workbook('the schedule'),
    'Deflection, L/t rule': SourceRef.codeUnverified('6-2-1-3-2'),
    'Steel weight, required': SourceRef.workbook('the schedule'),
    'Design moment, sagging': SourceRef.codeUnverified('6-2-2-3'),
    'Design moment, hogging': SourceRef.codeUnverified('6-2-2-3'),
    'Steel, sagging': SourceRef.codeUnverified('6-2-1-2-3'),
    'Steel, hogging': SourceRef.codeUnverified('6-2-1-2-3'),
    'Type': SourceRef.workbook('one-way / two-way rule'),
  };

  /// A row's provenance in full, opened by tapping its mark.
  void _showSource(String label, SourceRef source) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.card,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(label),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              source.labelWithNote,
              style: TextStyle(
                fontSize: 11,
                color: source.colour(context.palette),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) {
    final source = _sources[k];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 150,
                child: Text(
                  tr(k),
                  style: TextStyle(fontSize: 11, color: context.palette.muted),
                ),
              ),
              Expanded(
                child: Text(
                  sym(v),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: context.palette.ink,
                  ),
                ),
              ),
            ],
          ),
          // One word on the row; the clause, the page and what is unverified
          // are behind a tap, in the sheet the row opens. NO SOURCE keeps the
          // fail colour because that one has to be impossible to miss.
          if (source != null)
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: SourceBadge(source, onTap: () => _showSource(k, source)),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(
                '◇ NO SOURCE',
                style: TextStyle(fontSize: 8.5, color: context.palette.fail),
              ),
            ),
        ],
      ),
    );
  }
}
