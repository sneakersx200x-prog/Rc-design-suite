// The geotechnical screen: the boreholes, the foundation the soil recommends,
// and the pile types with their capacity.
//
// Nothing on this screen is a clause of the concrete code, and the screen says
// so once, at the top, rather than beside every number: ECP 203 carries the
// structural design of a footing, not the soil. The soil numbers are the user's
// from the borehole report; the coefficients the report does not give are
// labelled أصل هندسي and can be edited here.

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/element_status.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'geotech_engine.dart';
import 'l10n.dart';
import 'text/bidi.dart';

/// A figure with its unit, or a range of them, set as one left-to-right run.
///
/// The paragraph on this screen is right to left, and a run with no strong
/// direction of its own is reordered inside it: '968.8 kN' prints as
/// 'kN 968.8', and a 250-600 mm range prints as 600-250. The override keeps the
/// run in the order it was written.
String _ltr(String s) => '\u202D$s\u202C';

String _fig(String number, String unit) => _ltr('$number $unit');

/// A unit in parentheses that a narrow column cannot split: the word joiner
/// keeps unitOf('kN') with both brackets when the label wraps at 1.5x text.
String _unit(String u) => '(\u2060$u\u2060)';

/// The percent sign, in the reader's own script.
String _pct(String n) => isArabic ? '$n٪' : '$n%';

/// The engine's own names, in the language the sheet is being read in. The
/// Arabic is the word the sheet has always printed; the English is the same
/// name the printed sheet uses.
String _soilName(SoilKind k) => isArabic ? k.labelAr : k.labelEn;
String _foundationName(FoundationKind k) => isArabic ? k.labelAr : k.labelEn;
String _pileTypeName(PileTypeInfo t) => isArabic ? t.labelAr : t.labelEn;
String _qAllSourceName(QAllSource s) => switch (s) {
  QAllSource.report => tr('from the soil report'),
  QAllSource.user => tr('entered by the engineer'),
  QAllSource.assumed => tr('assumed - not from a report'),
};

/// The layer the pile tip rests in, named in the reader's language.
String _bearingLayerName(PileGroupDesign g) =>
    isArabic ? g.bearingLayerAr : g.bearingLayerEn;

/// One layer's share of the pile capacity, each figure in its own run so the
/// right-to-left paragraph cannot reorder it.
String _shareLine(PileLayerShare s) =>
    '${_fig('${s.fromM.toStringAsFixed(1)}–${s.toM.toStringAsFixed(1)}', tr('m'))} · '
    '${_soilName(s.kind)} · '
    '${_fig(s.unitSkinKpa.toStringAsFixed(1), 'kPa')} · '
    '${_fig(s.capacityKN.toStringAsFixed(1), unitOf('kN'))}';

class GeotechScreen extends StatefulWidget {
  const GeotechScreen({super.key});

  @override
  State<GeotechScreen> createState() => _GeotechScreenState();
}

class _GeotechScreenState extends State<GeotechScreen> {
  late List<Borehole> _holes;
  int _hole = 0;

  late double _founding;
  late double _qAll;
  late double _load;
  late double _plan;
  late double _spacing;
  late int _columns;

  late PileType _type;
  late double _diameter;
  late double _length;
  late double _alpha;
  late double _k;
  late double _fs;
  late double _nq;
  late double _qbCap;

  /// True once the user changed a pile input. Until then the pile numbers
  /// are the app's defaults, and the card says so instead of passing them
  /// off as the engineer's own.
  late bool _pileTouched;

  /// The total load the piles have to carry, kN. Zero means it is not
  /// entered, and the count is not computed at all.
  late double _totalLoadKN;

  /// The type he chose instead of the one the soil recommends, and why. Null
  /// means he is following the recommendation.
  ///
  /// The recommendation is a judgement, so it is a suggestion he can dismiss -
  /// and the dismissal is the engineering: a type chosen against the soil's
  /// advice is a decision somebody made, and the reason is the only part of it
  /// that can be reviewed later.
  FoundationKind? _chosenKind;
  String _chosenReason = '';

  @override
  void initState() {
    super.initState();
    final raw = AppState.instance.text('geotech', 'state', '');
    final decoded = raw.isEmpty ? null : _decode(raw);
    // The sample is the screen's opening state, not the project's: a project
    // that has holes has them, and a project that cleared the sample opens
    // empty and waits for his.
    _holes = [...(decoded == null ? _sampleHoles() : decoded.holes)];
    // No default: the bearing layer is read off this depth, so 2 m standing
    // in for it picked a layer nobody asked for.
    _founding = decoded?.founding ?? 0;
    _qAll = decoded?.qAll ?? 0;
    _load = decoded?.load ?? 0;
    _plan = decoded?.plan ?? 0;
    _spacing = decoded?.spacing ?? 0;
    _columns = decoded?.columns ?? 0;
    // The pile numbers are the project's, not the screen's: they come back
    // with the boreholes. A project that never had them opens on the
    // defaults with the card saying so.
    _type =
        PileType.values[(decoded?.pileTypeIndex ??
                PileType.boredCastInSitu.index)
            .clamp(0, PileType.values.length - 1)];
    _diameter = decoded?.pileDiameterMm ?? 600;
    _length = decoded?.pileLengthM ?? 15;
    _alpha = decoded?.pileAlpha ?? 0;
    _k = decoded?.pileK ?? 0;
    _fs = decoded?.pileFs ?? 2.5;
    _nq = decoded?.pileNq ?? 30;
    _qbCap = decoded?.pileQbCap ?? 0;
    _pileTouched = decoded?.pileTouched ?? false;
    _totalLoadKN = decoded?.pileTotalLoadKN ?? 0;
    _chosenKind = decoded?.chosenKindIndex == null
        ? null
        : FoundationKind.values[(decoded!.chosenKindIndex!).clamp(
            0,
            FoundationKind.values.length - 1,
          )];
    _chosenReason = decoded?.chosenReason ?? '';
  }

  /// The type the sheet stands on: his choice where he made one, the soil's
  /// recommendation where he did not.
  FoundationKind? get _shownKind => _chosenKind ?? _recommendation?.kind;

  bool get _overridden =>
      _chosenKind != null && _chosenKind != _recommendation?.kind;

  /// A sample profile: a shape for the screen to open on, not a site.
  ///
  /// Flagged as a sample on every hole it returns, so nothing computes from it
  /// until he edits one of its layers. It used to open as if it were the site,
  /// with the recommendation and the pile capacity already run on it.
  static List<Borehole> _sampleHoles() => const [
    Borehole(
      id: 'BH-1',
      xM: 0,
      yM: 0,
      isSample: true,
      gwtDepthM: 4,
      layers: [
        SoilLayer(fromM: 0, toM: 1.5, kind: SoilKind.fill, sptN: 3),
        SoilLayer(
          fromM: 1.5,
          toM: 6,
          kind: SoilKind.clay,
          cuKpa: 80,
          gammaKnm3: 0,
        ),
        SoilLayer(
          fromM: 6,
          toM: 15,
          kind: SoilKind.sand,
          sptN: 20,
          phiDeg: 32,
          gammaKnm3: 0,
        ),
      ],
    ),
  ];

  static _Stored? _decode(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final holes = <Borehole>[];
      for (final h in (m['holes'] as List? ?? const [])) {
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
              qAllSource:
                  QAllSource.values[(lm['qAllSource'] as num?)?.toInt() ??
                      QAllSource.user.index],
            ),
          );
        }
        holes.add(
          Borehole(
            id: hm['id'] as String? ?? 'BH',
            xM: (hm['x'] as num?)?.toDouble() ?? 0,
            yM: (hm['y'] as num?)?.toDouble() ?? 0,
            gwtDepthM: (hm['gwt'] as num?)?.toDouble() ?? 0,
            groundLevelM: (hm['groundLevel'] as num?)?.toDouble() ?? 0,
            layers: layers,
          ),
        );
      }
      return _Stored(
        holes: holes,
        founding: (m['founding'] as num?)?.toDouble() ?? 0,
        qAll: (m['qAll'] as num?)?.toDouble() ?? 0,
        load: (m['load'] as num?)?.toDouble() ?? 0,
        plan: (m['plan'] as num?)?.toDouble() ?? 0,
        spacing: (m['spacing'] as num?)?.toDouble() ?? 0,
        columns: (m['columns'] as num?)?.toInt() ?? 0,
        pileTypeIndex:
            (m['pileType'] as num?)?.toInt() ?? PileType.boredCastInSitu.index,
        pileDiameterMm: (m['pileDiameterMm'] as num?)?.toDouble() ?? 600,
        pileLengthM: (m['pileLengthM'] as num?)?.toDouble() ?? 15,
        pileAlpha: (m['pileAlpha'] as num?)?.toDouble() ?? 0,
        pileK: (m['pileK'] as num?)?.toDouble() ?? 0,
        pileFs: (m['pileFs'] as num?)?.toDouble() ?? 2.5,
        pileNq: (m['pileNq'] as num?)?.toDouble() ?? 30,
        pileQbCap: (m['pileQbCap'] as num?)?.toDouble() ?? 0,
        pileTouched: m['pileTouched'] == true,
        pileTotalLoadKN: (m['pileTotalLoad'] as num?)?.toDouble() ?? 0,
        chosenKindIndex: (m['chosenKind'] as num?)?.toInt(),
        chosenReason: m['chosenReason'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  void _persist() {
    final m = {
      // A sample is never saved as the project's soil: on reload the screen
      // opens on the sample again, and the flag still says so.
      'holes': [
        for (final h in _holes)
          if (!h.isSample)
            for (final h in _holes)
              {
                'id': h.id,
                'x': h.xM,
                'y': h.yM,
                'gwt': h.gwtDepthM,
                'groundLevel': h.groundLevelM,
                'layers': [
                  for (final l in h.layers)
                    {
                      'from': l.fromM,
                      'to': l.toM,
                      'kind': l.kind.index,
                      'spt': l.sptN,
                      'cu': l.cuKpa,
                      'phi': l.phiDeg,
                      'gamma': l.gammaKnm3,
                      'qAll': l.qAllKpa,
                      'qAllSource': l.qAllSource.index,
                    },
                ],
              },
      ],
      'founding': _founding,
      'qAll': _qAll,
      'load': _load,
      'plan': _plan,
      'spacing': _spacing,
      'columns': _columns,
      'pileType': _type.index,
      'pileDiameterMm': _diameter,
      'pileLengthM': _length,
      'pileAlpha': _alpha,
      'pileK': _k,
      'pileFs': _fs,
      'pileNq': _nq,
      'pileQbCap': _qbCap,
      'pileTouched': _pileTouched,
      'pileTotalLoad': _totalLoadKN,
      'chosenKind': _chosenKind?.index,
      'chosenReason': _chosenReason,
    };
    AppState.instance.touch('geotech', 'state', jsonEncode(m));
  }

  /// A pile input changed: it is the engineer's now, and it belongs to the
  /// project, so it is saved with everything else.
  void _setPile(VoidCallback change) {
    setState(() {
      change();
      _pileTouched = true;
    });
    _persist();
  }

  /// The hole on screen. Only read where there is one: the empty state is a
  /// real state now that the sample can be cleared.
  Borehole get _current => _holes[_hole.clamp(0, _holes.length - 1)];

  bool get _noHoles => _holes.isEmpty;

  /// The one-press way out of the sample: the hole and its layers go, and the
  /// screen is left empty and waiting for his own report.
  void _clearSample() {
    setState(() {
      _holes.removeWhere((h) => h.isSample);
      _hole = 0;
    });
    _persist();
  }

  /// Every field on the screen goes through here. The sample flag clears only
  /// on a [soilEdit] - a change to the layer data itself: its kind, its depths,
  /// its SPT, its cu or phi, its q_all - because those are what say how strong
  /// the ground is. The ground level and the water depth say nothing about
  /// resistance: a man who types only those still has the sample's cu and phi
  /// under his foundation, so the sheet stays refused until he touches a layer
  /// or brings his own hole.
  void _replaceHole(Borehole h, {bool soilEdit = false}) {
    setState(
      () => _holes[_hole] = Borehole(
        id: h.id,
        xM: h.xM,
        yM: h.yM,
        gwtDepthM: h.gwtDepthM,
        groundLevelM: h.groundLevelM,
        layers: h.layers,
        isSample: soilEdit ? false : _holes[_hole].isSample,
      ),
    );
    _persist();
  }

  /// The pressure the recommendation and the design should use: the weakest
  /// layer at the founding level, not the flat number, when the layers carry
  /// one.
  BearingAtFounding get _bearing =>
      bearingAtFounding(_holes, _founding, flatQAllKpa: _qAll);

  /// True while the soil on the screen is the sample, not his site.
  bool get _sample => soilIsSample(_holes);

  /// The bottom of the deepest recorded layer, m. Zero where nothing is
  /// recorded.
  double get _layersEndM => _holes.isEmpty
      ? 0
      : _holes
            .expand((b) => b.layers)
            .fold<double>(0, (a, l) => l.toM > a ? l.toM : a);

  /// True where the founding level falls on no recorded layer at all: below
  /// the last one, or inside a gap between two.
  ///
  /// The absence of a record is not a record of good ground. This used to fall
  /// through to the automatic recommendation, which read the missing layer as
  /// "no weak layer here" and answered with a footing type and a capacity.
  bool get _noLayerAtFounding =>
      _holes.isNotEmpty &&
      !_sample &&
      _founding > 0 &&
      _holes.every((b) => b.layerAt(_founding) == null);

  /// The one thing standing between him and a recommendation, in the order the
  /// gates run. The sentence above the sheet and the card below it read the
  /// same getter, so neither can name a reason the other does not have.
  String get _refusalCause => _noHoles
      ? (isArabic ? kNoSoilRefusalAr : kNoSoilRefusalEn)
      : _sample
      ? (isArabic ? kSampleSoilRefusalAr : kSampleSoilRefusalEn)
      : _founding <= 0
      ? (isArabic ? kNoFoundingRefusalAr : kNoFoundingRefusalEn)
      : _noLayerAtFounding
      ? noLayerAtFoundingRefusal(
          arabic: isArabic,
          foundingDepthM: _founding,
          layersEndM: _layersEndM,
          inGap: _founding < _layersEndM,
        )
      : '';

  FoundationRecommendation? get _recommendation => recommendFoundation(
    FoundationInputs(
      boreholes: _holes,
      foundingDepthM: _founding,
      allowableBearingKpa: _bearing.qAllKpa,
      totalServiceLoadKN: _load,
      planAreaM2: _plan,
      columnSpacingM: _spacing,
      columnCount: _columns,
    ),
  );

  /// The pile on the hole on screen. With no hole there are no layers, so this
  /// is the arithmetic on nothing - it is not shown; the sheet's empty state
  /// is, and no number off it is printed.
  PileCapacityResult get _pile => pileCapacity(
    PileInputs(
      type: _type,
      diameterMm: _diameter,
      lengthM: _length,
      layers: _noHoles ? const [] : _current.layers,
      gwtDepthM: _noHoles ? 0 : _current.gwtDepthM,
      alphaOverride: _alpha,
      kOverride: _k,
      safetyFactor: _fs,
      nq: _nq,
      qbCapKpa: _qbCap,
    ),
  );

  /// Where the screen stands, in the app's one vocabulary: a missing bearing
  /// pressure means nothing under it was designed, an open question on the pile
  /// capacity means the number is not ready to be used, and otherwise the
  /// screen is working.
  ElementStatus get _status {
    if (_noHoles) return ElementStatus.invalid;
    if (_sample) return ElementStatus.invalid;
    if (_founding <= 0) return ElementStatus.invalid;
    if (_bearing.qAllKpa <= 0) return ElementStatus.invalid;
    final r = _recommendation;
    if (r == null) return ElementStatus.invalid;
    if (r.onAssumption || _pile.review) {
      return ElementStatus.review;
    }
    return ElementStatus.working;
  }

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    final r = _recommendation;
    final pile = _pile;
    return SheetScaffold(
      title: tr('Geotech and foundations'),
      subtitle: tr('GEOTECH / BOREHOLES AND FOUNDATION RECOMMENDATION'),
      // The chip in the body is this screen's own reading of its status; the
      // bar carries the same word so the sheet reads like every other one.
      stateWord: _status.label(),
      stateColor: _status.colour(context),
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        Row(
          children: [
            _StateChip(status: _status),
            const SizedBox(width: MSpace.sm),
            Expanded(
              child: Text(
                _noHoles
                    ? tr('No boreholes - no recommendation')
                    : _sample
                    ? tr('Sample - no recommendation')
                    : r == null
                    ? tr('No recommendation')
                    : _foundationName(r.kind),
                style: MTypeSheet.of(context).item
                    .copyWith(color: p.ink, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: MSpace.sm),
        Text(
          isolateRuns(r?.caveatIn(arabic: isArabic) ?? _refusalCause),
          style: MTypeSheet.of(context).meta
              .copyWith(color: p.muted, height: 1.6),
        ),
        const SizedBox(height: MSpace.lg),

        // ---- boreholes -------------------------------------------------
        SectionLabel(tr('Boreholes'), trailing: '${_holes.length}'),
        Wrap(
          spacing: MSpace.sm,
          children: [
            for (var i = 0; i < _holes.length; i++)
              _Chip(
                text: _holes[i].isSample
                    ? '${_holes[i].id} · ${tr('Sample')}'
                    : _holes[i].id,
                selected: i == _hole,
                onTap: () => setState(() => _hole = i),
              ),
            if (_sample)
              _Chip(
                text: tr('Clear the sample'),
                selected: false,
                onTap: _clearSample,
              ),
            _Chip(
              text: tr('+ Borehole'),
              selected: false,
              onTap: () {
                setState(() {
                  // His own hole replaces the sample: leaving the sample in
                  // the list would keep the whole sheet refused.
                  _holes.removeWhere((h) => h.isSample);
                  _holes.add(
                    Borehole(
                      id: 'BH-${_holes.length + 1}',
                      xM: 0,
                      yM: 0,
                      gwtDepthM: _current.gwtDepthM,
                      layers: const [
                        SoilLayer(
                          fromM: 0,
                          toM: 5,
                          kind: SoilKind.sand,
                          sptN: 10,
                          phiDeg: 30,
                          gammaKnm3: 0,
                        ),
                      ],
                    ),
                  );
                  _hole = _holes.length - 1;
                });
                _persist();
              },
            ),
          ],
        ),
        const SizedBox(height: MSpace.md),
        // No hole, no fields: the empty state is a state, not a broken one.
        if (_noHoles)
          Container(
            padding: const EdgeInsets.all(MSpace.md),
            decoration: BoxDecoration(
              color: p.fill.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(MRadius.md),
              border: Border.all(color: p.review),
            ),
            child: Text(
              isolateRuns(
                tr(
                  'There are no boreholes on this project - add one and write its layers from the soil report. Until they are in, there is no recommendation and no design.',
                ),
              ),
              style: MTypeSheet.of(context).item
                  .copyWith(color: p.ink, height: 1.5),
            ),
          ),
        if (!_noHoles) ...[
          _NumField(
            key: ValueKey('gwt-${_current.id}'),
            label: tr('Groundwater level (m)'),
            value: _current.gwtDepthM,
            source: tr('From the soil report'),
            onChanged: (v) => _replaceHole(
              Borehole(
                id: _current.id,
                xM: _current.xM,
                yM: _current.yM,
                gwtDepthM: v,
                layers: _current.layers,
              ),
            ),
          ),
          _NumField(
            key: ValueKey('groundLevel-${_current.id}'),
            label: tr('Ground level (m)'),
            value: _current.groundLevelM,
            source: _current.hasLevel
                ? tr(
                    'From the soil report - the levels below are measured from it',
                  )
                : tr(
                    'Not entered - the levels will not be computed, and the depth alone is what is shown',
                  ),
            onChanged: (v) => _replaceHole(
              Borehole(
                id: _current.id,
                xM: _current.xM,
                yM: _current.yM,
                gwtDepthM: _current.gwtDepthM,
                groundLevelM: v,
                layers: _current.layers,
              ),
            ),
          ),
          // Where the hole is on the plan. The model has carried x and y since
          // the first version and there was no field for them, so every hole
          // sat at the origin: a plan with one borehole on it, all of them.
          // One under the other. Side by side at 360 each label had about
          // seventy pixels beside a ninety-six pixel field, so «إحداثي x (م)»
          // broke to a word a line and «من تقرير الجسات — موقع الجسة على
          // المسقط» ran five lines down the side of the box.
          _NumField(
            key: ValueKey('x-${_current.id}'),
            label: tr('Coordinate x (m)'),
            value: _current.xM,
            source: tr('From the soil report - the borehole on the plan'),
            onChanged: (v) => _replaceHole(
              Borehole(
                id: _current.id,
                xM: v,
                yM: _current.yM,
                gwtDepthM: _current.gwtDepthM,
                groundLevelM: _current.groundLevelM,
                layers: _current.layers,
              ),
            ),
          ),
          _NumField(
            key: ValueKey('y-${_current.id}'),
            label: tr('Coordinate y (m)'),
            value: _current.yM,
            source: tr('From the soil report - the borehole on the plan'),
            onChanged: (v) => _replaceHole(
              Borehole(
                id: _current.id,
                xM: _current.xM,
                yM: v,
                gwtDepthM: _current.gwtDepthM,
                groundLevelM: _current.groundLevelM,
                layers: _current.layers,
              ),
            ),
          ),
          for (var i = 0; i < _current.layers.length; i++) ...[
            _LayerRow(
              key: ValueKey('layer-${_current.id}-$i'),
              index: i,
              layer: _current.layers[i],
              groundLevelM: _current.groundLevelM,
              onKind: (k) {
                final layers = [..._current.layers];
                final l = layers[i];
                layers[i] = SoilLayer(
                  fromM: l.fromM,
                  toM: l.toM,
                  kind: k,
                  sptN: l.sptN,
                  cuKpa: l.cuKpa,
                  phiDeg: l.phiDeg,
                  gammaKnm3: l.gammaKnm3,
                  qAllKpa: l.qAllKpa,
                  qAllSource: l.qAllSource,
                );
                _replaceHole(
                  Borehole(
                    id: _current.id,
                    xM: _current.xM,
                    yM: _current.yM,
                    gwtDepthM: _current.gwtDepthM,
                    layers: layers,
                  ),
                  soilEdit: true,
                );
              },
              onFrom: (v) => _editLayer(i, from: v),
              onTo: (v) => _editLayer(i, to: v),
              onStrength: (v) => _editLayer(i, strength: v),
              onSpt: (v) => _editLayer(i, spt: v),
              onQAll: (v) => _editLayer(i, qAll: v),
              onQAllSource: (v) => _editLayer(i, qAllSource: v),
              onGamma: (v) => _editLayer(i, gamma: v),
              onRemove: () {
                final layers = [..._current.layers]..removeAt(i);
                _replaceHole(
                  Borehole(
                    id: _current.id,
                    xM: _current.xM,
                    yM: _current.yM,
                    gwtDepthM: _current.gwtDepthM,
                    layers: layers,
                  ),
                );
              },
              p: p,
            ),
            const SizedBox(height: MSpace.sm),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Chip(
              text: tr('+ Layer'),
              selected: false,
              onTap: () {
                final last = _current.layers.isEmpty
                    ? null
                    : _current.layers.last;
                final from = last?.toM ?? 0;
                final layers = [
                  ..._current.layers,
                  SoilLayer(
                    fromM: from,
                    toM: from + 3,
                    kind: SoilKind.sand,
                    phiDeg: 30,
                    gammaKnm3: 0,
                  ),
                ];
                _replaceHole(
                  Borehole(
                    id: _current.id,
                    xM: _current.xM,
                    yM: _current.yM,
                    gwtDepthM: _current.gwtDepthM,
                    layers: layers,
                  ),
                );
              },
            ),
          ),
        ],
        if (layerDisagreementNotesIn(_holes, arabic: isArabic)
            case final disagreements when disagreements.isNotEmpty) ...[
          const SizedBox(height: MSpace.md),
          Container(
            padding: const EdgeInsets.all(MSpace.md),
            decoration: BoxDecoration(
              color: p.fill.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(MRadius.sm),
              border: Border.all(color: p.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final note in disagreements)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      note,
                      // Grey: the amber is out of the sheet's palette.
                      style: MTypeSheet.of(context).meta
                          .copyWith(color: p.muted, height: 1.5),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: MSpace.lg),

        // ---- the decision inputs ---------------------------------------
        SectionLabel(tr("The recommendation's basis")),
        _NumField(
          key: const ValueKey('founding'),
          label: tr('Founding depth (m)'),
          value: _founding,
          source: _founding <= 0
              ? tr('Not entered - the recommendation waits on it')
              : tr('Your choice, and above the water level'),
          onChanged: (v) {
            setState(() => _founding = v);
            _persist();
          },
        ),
        _NumField(
          key: const ValueKey('qAll'),
          label:
              '${tr('Allowable bearing pressure from the report')} ${_unit('kPa')}',
          value: _qAll,
          source: tr('From the soil report or a load test - not computed here'),
          onChanged: (v) {
            setState(() => _qAll = v);
            _persist();
          },
        ),
        _NumField(
          key: const ValueKey('load'),
          label: '${tr('Total service load')} ${_unit(unitOf('kN'))}',
          value: _load,
          source: tr('The sum of the column loads - optional'),
          onChanged: (v) {
            setState(() => _load = v);
            _persist();
          },
        ),
        _NumField(
          key: const ValueKey('plan'),
          label: tr('Footprint (m2)'),
          value: _plan,
          source: tr('Optional: the area fraction is computed from it'),
          onChanged: (v) {
            setState(() => _plan = v);
            _persist();
          },
        ),
        _NumField(
          key: const ValueKey('spacing'),
          label: tr('Nearest span between two columns (m)'),
          value: _spacing,
          source: tr('Optional: it governs the combined footings'),
          onChanged: (v) {
            setState(() => _spacing = v);
            _persist();
          },
        ),
        _NumField(
          key: const ValueKey('columns'),
          label: tr('Column count'),
          value: _columns.toDouble(),
          source: tr("Optional: it governs the footing's share of the load"),
          onChanged: (v) {
            setState(() => _columns = v.round());
            _persist();
          },
        ),
        const SizedBox(height: MSpace.lg),

        // ---- the recommendation ----------------------------------------
        // A sample soil has no recommendation and no pile: the two sections
        // below are the design, and there is no site to design for. The
        // refusal is what the screen shows instead.
        if (r == null || _noHoles) ...[
          _RefusalCard(
            p: p,
            noHoles: _noHoles,
            noFounding: !_noHoles && !_sample && _founding <= 0,
            noLayer: _noLayerAtFounding,
            founding: _founding,
            layersEnd: _layersEndM,
            onClear: _sample ? _clearSample : null,
          ),
          const SizedBox(height: MSpace.lg),
        ],
        if (r != null && !_noHoles) ...[
          SectionLabel(tr('The recommendation')),
          Container(
            padding: const EdgeInsets.all(MSpace.md),
            decoration: BoxDecoration(
              color: p.fill.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(MRadius.md),
              border: Border.all(color: p.brand),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _foundationName(r.kind),
                  style: MTypeSheet.of(context).value.copyWith(color: p.brand),
                ),
                const SizedBox(height: 4),
                if (r.onAssumption)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      isolateRuns(r.assumptionLineIn(arabic: isArabic)),
                      style: MTypeSheet.of(context).item
                          .copyWith(color: p.review, height: 1.5),
                    ),
                  ),
                Text(
                  '${tr('Design pressure')} '
                  '${_fig(_bearing.qAllKpa.toStringAsFixed(0), 'kPa')} — '
                  '${isolateRuns(_bearing.noteIn(arabic: isArabic))}',
                  style: MTypeSheet.of(context).item
                      .copyWith(color: p.inkSoft, height: 1.5),
                ),
                const SizedBox(height: MSpace.sm),
                for (final reason in r.reasons) ...[
                  Text(
                    isolateRuns(reason.textIn(arabic: isArabic)),
                    style: MTypeSheet.of(context).item
                        .copyWith(color: p.ink, height: 1.5),
                  ),
                  Text(
                    isolateRuns(reason.sourceIn(arabic: isArabic)),
                    style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
                  ),
                  const SizedBox(height: MSpace.sm),
                ],
                if (r.requiredAreaM2 > 0)
                  Text(
                    '${tr('Required area')} '
                    '${_fig(r.requiredAreaM2.toStringAsFixed(0), tr('m2'))}'
                    '${r.areaFraction > 0 ? ' = ${_pct((r.areaFraction * 100).toStringAsFixed(0))} ${tr('of the footprint')}' : ''}',
                    style: MTypeSheet.of(context).item
                        .copyWith(color: p.inkSoft),
                  ),
              ],
            ),
          ),
          const SizedBox(height: MSpace.sm),
          // The choice is his. The recommendation is a judgement, so it is a
          // suggestion with its reason beside it, and a tap takes another type
          // - with the reason for leaving the advice, because that reason is
          // the engineering and the only part anyone can review later.
          Wrap(
            spacing: MSpace.sm,
            runSpacing: MSpace.sm,
            children: [
              for (final k in FoundationKind.values)
                _Chip(
                  key: ValueKey('pick-${k.name}'),
                  text: k == r.kind
                      ? '${_foundationName(k)} · ${tr('recommended')}'
                      : _foundationName(k),
                  selected: _shownKind == k,
                  onTap: () {
                    setState(() {
                      _chosenKind = k == r.kind ? null : k;
                      if (_chosenKind == null) _chosenReason = '';
                    });
                    _persist();
                  },
                ),
            ],
          ),
          if (_overridden) ...[
            const SizedBox(height: MSpace.sm),
            Container(
              padding: const EdgeInsets.all(MSpace.md),
              decoration: BoxDecoration(
                color: p.fill.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(MRadius.sm),
                // A grey edge: the sheet's colours are the user's six, and
                // the amber review colour is reserved for a verdict.
                border: Border.all(color: p.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trf(
                      "You chose {0} instead of the soil's recommendation ({1}) - "
                      'say why, because this is what is read later.',
                      [_foundationName(_chosenKind!), _foundationName(r.kind)],
                    ),
                    style: MTypeSheet.of(context).item
                        .copyWith(color: p.ink, height: 1.5),
                  ),
                  _ReasonField(
                    initial: _chosenReason,
                    onChanged: (v) {
                      _chosenReason = v;
                      _persist();
                    },
                  ),
                ],
              ),
            ),
          ],
          for (final rej in r.rejected)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• ${isolateRuns(rej.textIn(arabic: isArabic))}',
                style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
              ),
            ),
          const SizedBox(height: MSpace.lg),

          // ---- piles ------------------------------------------------------
          SectionLabel(tr('Piles')),
          if (!_pileTouched) ...[
            Container(
              padding: const EdgeInsets.all(MSpace.md),
              margin: const EdgeInsets.only(bottom: MSpace.sm),
              decoration: BoxDecoration(
                color: p.fill.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(MRadius.sm),
                border: Border.all(color: p.hairline),
              ),
              child: Text(
                isolateRuns(
                  tr(
                    'No pile data is saved for this project. The diameter and the length below are defaults (600 mm / 15 m) - not from your design, and the moment you change them they are saved with the geotech.',
                  ),
                ),
                style: MTypeSheet.of(context).meta
                    .copyWith(color: p.ink, height: 1.5),
              ),
            ),
          ],
          Container(
            padding: const EdgeInsets.all(MSpace.md),
            margin: const EdgeInsets.only(bottom: MSpace.md),
            decoration: BoxDecoration(
              color: p.fill.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(MRadius.sm),
              border: Border.all(color: p.review),
            ),
            child: Text(
              isolateRuns(
                tr(
                  'The pile capacity is computed from stated engineering origins, not from an Egyptian code clause - review it against the soil report.',
                ),
              ),
              style: MTypeSheet.of(context).item
                  .copyWith(color: p.ink, height: 1.5),
            ),
          ),
          _NumField(
            key: const ValueKey('pileTotalLoad'),
            label: '${tr('Total load on the piles')} ${_unit(unitOf('kN'))}',
            value: _totalLoadKN,
            source: tr(
              'From the building analysis - zero means the count is not computed',
            ),
            onChanged: (v) {
              setState(() => _totalLoadKN = v);
              _persist();
            },
          ),
          Text(
            isolateRuns(
              trf(
                'The layers the capacity is computed on are the layers of '
                'borehole {0} (the same layers above, with their levels and '
                'SPT), at the size you change below.',
                [_current.id],
              ),
            ),
            style: MTypeSheet.of(context).meta
                .copyWith(color: p.inkSoft, height: 1.5),
          ),
          const SizedBox(height: MSpace.sm),
          if (pile.review)
            Container(
              padding: const EdgeInsets.all(MSpace.md),
              margin: const EdgeInsets.only(bottom: MSpace.sm),
              decoration: BoxDecoration(
                color: p.fill.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(MRadius.sm),
                border: Border.all(color: p.review),
              ),
              child: Text(
                isolateRuns(
                  tr(
                    'This capacity is short: a sand layer has no phi, so its skin was counted as zero. Enter phi from the report - the number is not ready to be relied on.',
                  ),
                ),
                style: MTypeSheet.of(context).item
                    .copyWith(color: p.review, height: 1.5),
              ),
            ),
          for (final t in PileType.values) ...[
            _PileCard(
              info: pileTypes[t]!,
              selected: t == _type,
              onTap: () => _setPile(() => _type = t),
              p: p,
            ),
            const SizedBox(height: MSpace.sm),
          ],
          const SizedBox(height: MSpace.sm),
          _NumField(
            key: const ValueKey('diameter'),
            label: tr('Pile diameter (mm)'),
            value: _diameter,
            source: tr(
              "From your design - the type's practical range is written above",
            ),
            onChanged: (v) => _setPile(() => _diameter = v),
          ),
          _NumField(
            key: const ValueKey('length'),
            label: tr('Pile length (m)'),
            value: _length,
            source: tr("Down from the footing's level"),
            onChanged: (v) => _setPile(() => _length = v),
          ),
          _NumField(
            key: const ValueKey('alpha'),
            label: tr('alpha (clay) - zero means the type factor'),
            value: _alpha,
            source: trf(
              'Engineering origin: {0} for the type, replaced by the '
              "report's value",
              [pileTypes[_type]!.alpha.toStringAsFixed(2)],
            ),
            onChanged: (v) => _setPile(() => _alpha = v),
          ),
          _NumField(
            key: const ValueKey('k'),
            label: tr('K (sand) - zero means the type factor'),
            value: _k,
            source: trf('Engineering origin: {0} for the type', [
              pileTypes[_type]!.k.toStringAsFixed(2),
            ]),
            onChanged: (v) => _setPile(() => _k = v),
          ),
          _NumField(
            key: const ValueKey('fs'),
            label: tr('Factor of safety'),
            value: _fs,
            source: tr('Engineering origin: 2.5 by default'),
            onChanged: (v) => _setPile(() => _fs = v),
          ),
          _NumField(
            key: const ValueKey('nq'),
            label: tr('Nq for the base in sand'),
            value: _nq,
            source: tr('Engineering origin: 30 by default'),
            onChanged: (v) => _setPile(() => _nq = v),
          ),
          const SizedBox(height: MSpace.sm),
          Container(
            padding: const EdgeInsets.all(MSpace.md),
            decoration: BoxDecoration(
              color: p.fill.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(MRadius.md),
              border: Border.all(color: p.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kv(
                  tr('Area A'),
                  '${pile.baseAreaM2.toStringAsFixed(4)} ${tr('m2')}',
                  p,
                ),
                _kv(
                  tr('Perimeter'),
                  '${pile.perimeterM.toStringAsFixed(3)} ${tr('m')}',
                  p,
                ),
                _kv(
                  tr('Unit base'),
                  _fig(pile.baseUnitKpa.toStringAsFixed(1), 'kPa'),
                  p,
                ),
                _kv(tr('Pile base'), '${pile.baseKN.toStringAsFixed(1)} kN', p),
                _kv(tr('Skin'), '${pile.skinKN.toStringAsFixed(1)} kN', p),
                _kv(
                  tr('Ultimate'),
                  '${pile.ultimateKN.toStringAsFixed(1)} kN',
                  p,
                ),
                _kv(
                  '${tr('Allowable')} (÷ ${_ltr(pile.safetyFactor.toStringAsFixed(1))})',
                  '${pile.allowableKN.toStringAsFixed(1)} kN',
                  p,
                  strong: true,
                ),
                const SizedBox(height: 6),
                Text(
                  isolateRuns(kPileBasis),
                  style: MTypeSheet.of(context).meta
                      .copyWith(color: p.review, height: 1.5),
                ),
                const SizedBox(height: MSpace.sm),
                // The basis is the line above; the engine also carries it in
                // its notes, and printing it twice read as two findings.
                for (final n in pile.notesIn(arabic: isArabic))
                  if (n != kPileBasis)
                    Text(
                      '• ${isolateRuns(n)}',
                      style: MTypeSheet.of(context).meta
                          .copyWith(color: p.muted, height: 1.4),
                    ),
              ],
            ),
          ),
          Text(
            isolateRuns(
              trf(
                'A practice check: a unit base above {0} is marked review - no '
                'clause sets the ceiling, so the number is not capped.',
                [_fig(kPileBaseReviewKpa.toStringAsFixed(0), 'kPa')],
              ),
            ),
            style: MTypeSheet.of(context).meta
                .copyWith(color: p.muted, height: 1.5),
          ),
          if (_totalLoadKN > 0) ...[
            const SizedBox(height: MSpace.md),
            Builder(
              builder: (context) {
                final g = pileGroup(
                  totalLoadKN: _totalLoadKN,
                  base: PileInputs(
                    type: _type,
                    diameterMm: _diameter,
                    lengthM: _length,
                    layers: _current.layers,
                    gwtDepthM: _current.gwtDepthM,
                    alphaOverride: _alpha,
                    kOverride: _k,
                    safetyFactor: _fs,
                    nq: _nq,
                    qbCapKpa: _qbCap,
                  ),
                  foundingDepthM: _founding,
                  boreholeBottomM: _current.bottomM,
                  groundLevelM: _current.groundLevelM,
                );
                return Container(
                  padding: const EdgeInsets.all(MSpace.md),
                  decoration: BoxDecoration(
                    color: p.fill.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(MRadius.md),
                    border: Border.all(
                      color: g.feasible && g.warning.isEmpty
                          ? p.hairline
                          : p.review,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('From the load to the count and the length'),
                        style: MTypeSheet.of(context).item.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isolateRuns(g.line),
                        style: MTypeSheet.of(context).item
                            .copyWith(color: p.ink, height: 1.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isolateRuns(
                          _bearingLayerName(g) ==
                                  kNoBearingLayerIn(arabic: isArabic)
                              ? '${tr('The pile tip is inside no layer')} · '
                                    '${tr('the longest in the borehole')} '
                                    '${_fig(g.maxLengthM.toStringAsFixed(1), tr('m'))}'
                              : '${tr('The tip is in')} '
                                    '${_bearingLayerName(g)} · '
                                    '${tr('the longest in the borehole')} '
                                    '${_fig(g.maxLengthM.toStringAsFixed(1), tr('m'))}',
                        ),
                        style: MTypeSheet.of(context).meta
                            .copyWith(color: p.muted, height: 1.4),
                      ),
                      if (g.warning.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          isolateRuns(g.warning),
                          style: MTypeSheet.of(context).meta
                              .copyWith(color: p.review, height: 1.5),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        isolateRuns(
                          tr(
                            'A practice estimate, not an approved design: the count and the length are computed with the same capacity equations above, and the Egyptian code 203 has no pile clause.',
                          ),
                        ),
                        style: MTypeSheet.of(context).meta
                            .copyWith(color: p.muted, height: 1.5),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: MSpace.md),
          Container(
            padding: const EdgeInsets.all(MSpace.md),
            decoration: BoxDecoration(
              color: p.fill.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(MRadius.sm),
              border: Border.all(color: p.hairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('The skin down the layers'),
                  style: MTypeSheet.of(context).item.copyWith(color: p.ink),
                ),
                const SizedBox(height: 4),
                for (final s in pile.layers)
                  Text(
                    _shareLine(s),
                    style: MTypeSheet.of(context).meta
                        .copyWith(color: p.inkSoft),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _editLayer(
    int i, {
    double? from,
    double? to,
    double? strength,
    double? qAll,
    QAllSource? qAllSource,
    int? spt,
    double? gamma,
  }) {
    final layers = [..._current.layers];
    final l = layers[i];
    layers[i] = SoilLayer(
      fromM: from ?? l.fromM,
      toM: to ?? l.toM,
      kind: l.kind,
      sptN: spt ?? l.sptN,
      cuKpa: strength != null && l.kind.cohesive ? strength : l.cuKpa,
      phiDeg: strength != null && !l.kind.cohesive ? strength : l.phiDeg,
      gammaKnm3: gamma ?? l.gammaKnm3,
      qAllKpa: qAll ?? l.qAllKpa,
      qAllSource: qAllSource ?? l.qAllSource,
    );
    _replaceHole(
      Borehole(
        id: _current.id,
        xM: _current.xM,
        yM: _current.yM,
        gwtDepthM: _current.gwtDepthM,
        layers: layers,
      ),
      soilEdit: true,
    );
  }

  Widget _kv(String k, String v, SheetPalette p, {bool strong = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                k,
                style: MTypeSheet.of(context).item.copyWith(color: p.inkSoft),
              ),
            ),
            Text(
              v,
              textDirection: TextDirection.ltr,
              style:
                  (strong
                          ? MTypeSheet.of(context).value
                          : MTypeSheet.of(context).item)
                      .copyWith(color: strong ? p.brand : p.ink),
            ),
          ],
        ),
      );
}

class _Stored {
  const _Stored({
    required this.holes,
    required this.founding,
    required this.qAll,
    required this.load,
    required this.plan,
    required this.spacing,
    required this.columns,
    required this.pileTypeIndex,
    required this.pileDiameterMm,
    required this.pileLengthM,
    required this.pileAlpha,
    required this.pileK,
    required this.pileFs,
    required this.pileNq,
    required this.pileQbCap,
    required this.pileTouched,
    required this.pileTotalLoadKN,
    this.chosenKindIndex,
    this.chosenReason = '',
  });

  final List<Borehole> holes;
  final double founding, qAll, load, plan, spacing;
  final int columns;

  final int pileTypeIndex;
  final double pileDiameterMm, pileLengthM, pileAlpha, pileK;
  final double pileFs, pileNq, pileQbCap;
  final bool pileTouched;
  final double pileTotalLoadKN;
  final int? chosenKindIndex;
  final String chosenReason;
}

/// The screen's state, in the app's one vocabulary and its one colour per
/// state. What used to sit here was the recommendation's kind - a name, not a
/// state - drawn in a status chip that printed OPEN under it in English.
class _StateChip extends StatelessWidget {
  const _StateChip({required this.status});

  final ElementStatus status;

  @override
  Widget build(BuildContext context) {
    final c = status.colour(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(MRadius.sm),
        border: Border.all(color: c.withValues(alpha: 0.45)),
      ),
      child: Text(
        status.label(),
        style: MTypeSheet.of(context).meta
            .copyWith(color: c, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: MSpace.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: MSpace.md,
          vertical: MSpace.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? p.brand : p.fill.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(MSpace.xl),
          border: Border.all(color: selected ? p.brand : p.hairline),
        ),
        child: Text(
          text,
          style: MTypeSheet.of(context).item.copyWith(
            color: selected ? Colors.white : p.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _LayerRow extends StatelessWidget {
  const _LayerRow({
    super.key,
    required this.index,
    required this.layer,
    required this.groundLevelM,
    required this.onKind,
    required this.onFrom,
    required this.onTo,
    required this.onStrength,
    required this.onSpt,
    required this.onQAll,
    required this.onQAllSource,
    required this.onGamma,
    required this.onRemove,
    required this.p,
  });

  final int index;
  final SoilLayer layer;
  final double groundLevelM;
  final ValueChanged<SoilKind> onKind;
  final ValueChanged<double> onFrom, onTo, onStrength, onQAll, onGamma;
  final ValueChanged<int> onSpt;
  final ValueChanged<QAllSource> onQAllSource;
  final VoidCallback onRemove;
  final SheetPalette p;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MSpace.sm),
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(MRadius.sm),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => onKind(
                  SoilKind.values[(layer.kind.index + 1) %
                      SoilKind.values.length],
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MSpace.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.groundTop,
                    borderRadius: BorderRadius.circular(MSpace.sm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _soilName(layer.kind),
                        style: MTypeSheet.of(context).item.copyWith(
                          color: p.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(Icons.arrow_drop_down, size: 18, color: p.ink),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onRemove,
                icon: Icon(Icons.close, size: 16, color: p.muted),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Three to a line, not four. At 360 a fourth column leaves each label
          // about seventy pixels, and «q_all (kPa)» broke into two lines that
          // then sat on the box's top border: the label is above the field or it
          // is not, and there is no width for it to be both.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MiniNum(
                  key: ValueKey('from-$index'),
                  label: tr('From'),
                  value: layer.fromM,
                  onChanged: onFrom,
                ),
              ),
              const SizedBox(width: MSpace.sm),
              Expanded(
                child: _MiniNum(
                  key: ValueKey('to-$index'),
                  label: tr('To'),
                  value: layer.toM,
                  onChanged: onTo,
                ),
              ),
              const SizedBox(width: MSpace.sm),
              Expanded(
                child: _MiniNum(
                  key: ValueKey('strength-$index'),
                  label: layer.kind.cohesive ? 'cu (kPa)' : '\u2066φ°\u2069',
                  emptyIsMissing: true,
                  value: layer.kind.cohesive ? layer.cuKpa : layer.phiDeg,
                  onChanged: onStrength,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MiniNum(
                  key: ValueKey('qall-$index'),
                  label: 'q_all (kPa)',
                  emptyIsMissing: true,
                  value: layer.qAllKpa,
                  onChanged: onQAll,
                ),
              ),
              const SizedBox(width: MSpace.sm),
              Expanded(
                child: _MiniNum(
                  key: ValueKey('spt-$index'),
                  label: 'SPT (N)',
                  emptyIsMissing: true,
                  value: layer.sptN.toDouble(),
                  onChanged: (v) => onSpt(v.round()),
                ),
              ),
              const SizedBox(width: MSpace.sm),
              Expanded(
                child: _MiniNum(
                  key: ValueKey('gamma-$index'),
                  label: 'γ (kN/m³)',
                  emptyIsMissing: true,
                  value: layer.gammaKnm3,
                  onChanged: onGamma,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // The layer's own level, on its own line and under its own name. It
          // sat beside the gamma cell and read as gamma's source line.
          Text(
            groundLevelM == 0
                ? '${tr('Layer level: the ground level is not entered')} — '
                      '${tr('the depth')} '
                      '${_fig('${layer.fromM.toStringAsFixed(2)}–${layer.toM.toStringAsFixed(2)}', tr('m'))}'
                : '${tr('Layer level (m)')}: ${tr('from')} '
                      '${_ltr((groundLevelM - layer.fromM).toStringAsFixed(2))} '
                      '${tr('to')} ${_ltr((groundLevelM - layer.toM).toStringAsFixed(2))} · '
                      '${tr('thickness')} '
                      '${_fig((layer.toM - layer.fromM).toStringAsFixed(2), tr('m'))}',
            style: MTypeSheet.of(context).meta.copyWith(color: p.inkSoft),
          ),
          GestureDetector(
            onTap: () => onQAllSource(
              QAllSource.values[(layer.qAllSource.index + 1) %
                  QAllSource.values.length],
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      '${tr('Who gave q_all')}: ${_qAllSourceName(layer.qAllSource)}',
                      style: MTypeSheet.of(context).meta.copyWith(
                        color: layer.qAllSource == QAllSource.report
                            ? p.pass
                            : layer.qAllSource == QAllSource.assumed
                            ? p.review
                            : p.muted,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down,
                    size: 18,
                    color: layer.qAllSource == QAllSource.report
                        ? p.pass
                        : layer.qAllSource == QAllSource.assumed
                        ? p.review
                        : p.muted,
                  ),
                ],
              ),
            ),
          ),
          if (qAllSanityNote(layer) case final note?) ...[
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${tr('A sanity check')}: ',
                    style: MTypeSheet.of(context).meta
                        .copyWith(color: p.muted, height: 1.5),
                  ),
                  TextSpan(
                    text: note.figures,
                    style: MTypeSheet.of(context).meta
                        .copyWith(color: p.fail, height: 1.5),
                  ),
                  TextSpan(
                    text:
                        ' — '
                        '${isArabic ? note.explanation : note.explanationEn}',
                    style: MTypeSheet.of(context).meta
                        .copyWith(color: p.muted, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PileCard extends StatelessWidget {
  const _PileCard({
    required this.info,
    required this.selected,
    required this.onTap,
    required this.p,
  });

  final PileTypeInfo info;
  final bool selected;
  final VoidCallback onTap;
  final SheetPalette p;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(MSpace.md),
        decoration: BoxDecoration(
          color: p.fill.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(MRadius.md),
          border: Border.all(
            color: selected ? p.brand : p.hairline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              height: 88,
              child: CustomPaint(painter: PilePainter(info: info)),
            ),
            const SizedBox(width: MSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _pileTypeName(info),
                    style: MTypeSheet.of(context).item.copyWith(color: p.ink),
                  ),
                  Text(
                    _fig(
                      '${info.shaftMinMm.toStringAsFixed(0)}–'
                      '${info.shaftMaxMm.toStringAsFixed(0)}',
                      tr('mm'),
                    ),
                    style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info.constructionIn(arabic: isArabic),
                    style: MTypeSheet.of(context).meta
                        .copyWith(color: p.inkSoft, height: 1.4),
                  ),
                  Text(
                    info.useIn(arabic: isArabic),
                    style: MTypeSheet.of(context).meta
                        .copyWith(color: p.muted, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The shaft, its casing or its enlarged base, to scale enough to tell the types
/// apart: a micro pile is a thin line, a Franki has a base, a driven pile has the
/// hammer mark at the head.
class PilePainter extends CustomPainter {
  PilePainter({required this.info});

  final PileTypeInfo info;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = Paint()
      ..color = const Color(0xFF8A8577).withValues(alpha: 0.25);
    final shaft = Paint()
      ..color = const Color(0xFF7F8A99)
      ..style = PaintingStyle.fill;
    final edge = Paint()
      ..color = const Color(0xFF43566B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final cx = size.width / 2;
    final top = 12.0;
    final bottom = size.height - 8;
    final width = info.shaftMaxMm >= 800
        ? 18.0
        : info.shaftMaxMm >= 400
        ? 13.0
        : 7.0;
    final rect = Rect.fromLTRB(cx - width / 2, top, cx + width / 2, bottom);
    canvas.drawRect(rect, shaft);
    canvas.drawRect(rect, edge);

    // The ground line.
    canvas.drawLine(
      Offset(0, top),
      Offset(size.width, top),
      ground..strokeWidth = 2,
    );

    if (info.bulb) {
      final bulb = Rect.fromCenter(
        center: Offset(cx, bottom),
        width: width * 2.2,
        height: 16,
      );
      canvas.drawOval(bulb, shaft);
      canvas.drawOval(bulb, edge);
    }
    if (info.casing) {
      final casing = Rect.fromLTRB(
        cx - width / 2 - 3,
        top,
        cx + width / 2 + 3,
        top + 26,
      );
      canvas.drawRect(casing, edge);
    }
    // The hammer mark at the head of a driven pile.
    if (info.type == PileType.drivenPrecast) {
      canvas.drawLine(
        Offset(cx - 8, top - 6),
        Offset(cx + 8, top - 6),
        edge..strokeWidth = 2,
      );
    }
    canvas.drawLine(Offset(cx, bottom), Offset(cx, bottom + 4), edge);
  }

  @override
  bool shouldRepaint(covariant PilePainter old) => old.info.type != info.type;
}

class _MiniNum extends StatefulWidget {
  const _MiniNum({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.emptyIsMissing = false,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  /// True where zero means «not entered» rather than a value: the cell is left
  /// empty instead of printing 0, because 0 kPa and 0 kN/m³ read as numbers a
  /// man entered.
  final bool emptyIsMissing;

  @override
  State<_MiniNum> createState() => _MiniNumState();
}

class _MiniNumState extends State<_MiniNum> {
  late final TextEditingController _c = TextEditingController(
    text: widget.emptyIsMissing && widget.value == 0
        ? ''
        : widget.value == widget.value.roundToDouble()
        ? widget.value.toStringAsFixed(0)
        : widget.value.toString(),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
        ),
        SizedBox(
          height: 32,
          child: TextField(
            controller: _c,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: MTypeSheet.of(context).item.copyWith(color: p.ink),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: p.fill.withValues(alpha: 0.06),
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: BorderSide(color: p.fill.withValues(alpha: 0.12)),
              ),
            ),
            onChanged: (s) => widget.onChanged(double.tryParse(s.trim()) ?? 0),
          ),
        ),
      ],
    );
  }
}

class _NumField extends StatefulWidget {
  const _NumField({
    super.key,
    required this.label,
    required this.value,
    required this.source,
    required this.onChanged,
  });

  final String label;
  final double value;
  final String source;
  final ValueChanged<double> onChanged;

  @override
  State<_NumField> createState() => _NumFieldState();
}

class _NumFieldState extends State<_NumField> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value == 0
        ? ''
        : widget.value == widget.value.roundToDouble()
        ? widget.value.toStringAsFixed(0)
        : widget.value.toString(),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: MSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: MTypeSheet.of(context).item.copyWith(color: p.ink),
                ),
                Text(
                  widget.source,
                  style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: MSpace.md),
          SizedBox(
            width: 96,
            child: TextField(
              controller: _c,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: MTypeSheet.of(context).value.copyWith(color: p.ink),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: p.fill.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(MRadius.sm),
                  borderSide: BorderSide(color: p.fill.withValues(alpha: 0.12)),
                ),
              ),
              onChanged: (s) =>
                  widget.onChanged(double.tryParse(s.trim()) ?? 0),
            ),
          ),
        ],
      ),
    );
  }
}

/// The refusal a sample soil earns, in the sheet's own vocabulary.
///
/// It sits where the recommendation and the pile would sit, because those are
/// what it replaces: a type and a capacity computed from the app's own sample
/// layers, printed as if they were his site.
class _RefusalCard extends StatelessWidget {
  const _RefusalCard({
    required this.p,
    this.noHoles = false,
    this.noFounding = false,
    this.noLayer = false,
    this.founding = 0,
    this.layersEnd = 0,
    this.onClear,
  });

  /// True where the level falls on no recorded layer: below the last one or in
  /// a gap. The card says so, and says the automatic answer is withheld.
  final bool noLayer;
  final double founding;
  final double layersEnd;

  final SheetPalette p;

  /// True where his soil is on the screen and only the level is missing: a
  /// third sentence, because the way out is the field above and not a button
  /// here. Without it the card told a man with his own borehole that his
  /// layers were the sample.
  final bool noFounding;

  /// The way out, on the card itself: the refusal and what to do about it in
  /// the same place, not one on the sheet and the other in a tab.
  final VoidCallback? onClear;

  /// True where there is no soil at all: a different sentence from the sample,
  /// because the way out is different.
  final bool noHoles;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MSpace.md),
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(MRadius.md),
        border: Border.all(color: p.review),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            noHoles
                ? tr('No boreholes - add yours')
                : noFounding
                ? tr('The founding level is not entered')
                : noLayer
                ? tr('No layer at the founding level')
                : tr(
                    'The layers are still the sample - edit a layer or add '
                    'your borehole',
                  ),
            style: MTypeSheet.of(context).item
                .copyWith(color: p.review, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            isolateRuns(
              noHoles
                  ? tr(
                      'No recommendation and no pile capacity without a '
                      'borehole: add one and write its layers from the soil '
                      'report, and only then does the design start.',
                    )
                  : noFounding
                  ? (isArabic ? kNoFoundingRefusalAr : kNoFoundingRefusalEn)
                  : noLayer
                  ? noLayerAtFoundingRefusal(
                      arabic: isArabic,
                      foundingDepthM: founding,
                      layersEndM: layersEnd,
                      inGap: founding < layersEnd,
                    )
                  : (isArabic ? kSampleSoilRefusalAr : kSampleSoilRefusalEn),
            ),
            style: MTypeSheet.of(context).item
                .copyWith(color: p.ink, height: 1.5),
          ),
          // The way out, on the card: one press, and the refusal and the thing
          // that ends it are in the same place.
          if (!noHoles && onClear != null) ...[
            const SizedBox(height: MSpace.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _Chip(
                text: tr('Clear the sample'),
                selected: false,
                onTap: onClear!,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The reason he left the recommendation, in his own words.
///
/// It is a text field rather than a number for the same reason the rest of the
/// sheet is numbers: this is the one place where the value is a sentence, and
/// a sentence is what a reviewer can weigh later.
class _ReasonField extends StatefulWidget {
  const _ReasonField({required this.initial, required this.onChanged});

  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<_ReasonField> createState() => _ReasonFieldState();
}

class _ReasonFieldState extends State<_ReasonField> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: TextField(
        key: const ValueKey('overrideReason'),
        controller: _c,
        maxLines: 2,
        // The sheet's own family with the Arabic fallback spelled out: a
        // TextField takes its text style from the theme otherwise, and the
        // theme's family has no Arabic in it, so the reason printed as boxes.
        style: MTypeSheet.of(context).item.copyWith(
          color: p.ink,
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
        ),
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          filled: true,
          fillColor: p.fill.withValues(alpha: 0.06),
          labelText: tr('The reason for the disagreement'),
          // No promise of printing: the sheet does not carry the override yet,
          // and a label may only claim what the code does.
          helperText: tr('Kept with the project'),
          helperStyle: MTypeSheet.of(context).meta.copyWith(color: p.muted),
          labelStyle: MTypeSheet.of(context).meta.copyWith(color: p.inkSoft),
        ),
      ),
    );
  }
}
