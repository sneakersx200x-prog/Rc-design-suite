// The wind page: the inputs the chapter needs, the path they produce, and the
// refusals that stand where a number would have been.
//
// Every input starts empty. There is no default anywhere on this screen, not a
// city, not an exposure, not a C_s of 1.00, because a default is a number the
// engineer did not enter and cannot see. An input that is missing is printed
// with the reason the chapter needs it, in the engine's own words and where the
// number would have been.
//
// The rows come from lib/wind_card.dart, which the report prints as well, so a
// caveat on this screen is on the paper and a number on the paper was computed
// here.

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'number_input.dart';
import 'wind_card.dart';
import 'wind_engine.dart';
import 'climate_project.dart';
import 'climate_tables.dart';
import 'wind_project.dart';
import 'wind_special.dart';
import 'wind_tables.dart';

/// Which special case the page is showing. None is the ordinary building, and
/// the special cases do not replace it: a chimney still stands in the
/// building's wind, and q is the same q.
enum _WindCase { none, fence, chimney, vault, dome, canopy, tower, frame }

class WindScreen extends StatefulWidget {
  const WindScreen({super.key});

  @override
  State<WindScreen> createState() => _WindScreenState();
}

class _WindScreenState extends State<WindScreen> {
  // The ordinary building. Every one of these starts null.
  WindRoute? _route;
  WindSite? _site;

  /// The governorate the place page stored, when table (7-1) prints no row in
  /// it. Kept so the wind page can say that in words: an empty site field reads
  /// like a bug, and a named gap reads like a table that was read.
  String? _governorateWithNoRow;
  WindTerrain? _terrain;
  WindExposure? _exposure;
  WindDirection? _direction;
  WindBuildingKind? _kind;
  WindRoofBays? _bays;
  WindOpenings? _openings;
  WindStructureMaterial? _material;
  bool _latticeTower = false;
  bool _separatedStoreys = false;

  final Map<String, TextEditingController> _edits = {
    'height': TextEditingController(),
    'length': TextEditingController(),
    'width': TextEditingController(),
    'slope': TextEditingController(),
    'cs': TextEditingController(),
    'internalZ': TextEditingController(),
  };

  // The special case.
  _WindCase _case = _WindCase.none;
  WindFenceSupport? _fenceSupport;
  WindChimneyShape? _chimneyShape;
  WindChimneyState? _chimneyState;
  WindVaultPosition? _vaultPosition;
  WindDomeZone? _domeZone;
  WindCanopyPosition? _canopyPosition;
  WindTowerShape? _towerShape;
  WindFrameShape? _frameShape;
  final Map<String, TextEditingController> _caseEdits = {
    'length': TextEditingController(),
    'height': TextEditingController(),
    'diameter': TextEditingController(),
    'protrusion': TextEditingController(),
    'rise': TextEditingController(),
    'span': TextEditingController(),
    'slope': TextEditingController(),
    'depth': TextEditingController(),
    'members': TextEditingController(),
    'enclosed': TextEditingController(),
    'e': TextEditingController(),
    'phi': TextEditingController(),
  };

  double? _num(String key) => parseNumber(_edits[key]?.text);
  double? _caseNum(String key) => parseNumber(_caseEdits[key]?.text);

  // The project's own input first: the page opens on what he left it with, and
  // every change below writes the whole page back, so a wind design can leave
  // the screen it was typed on. A page with nothing stored opens on its
  // refusals, not on a set of zeroes.
  @override
  void initState() {
    super.initState();
    final page = decodeWindPage(
      AppState.instance.project?.modules[kWindModule]?[kWindInputKey]
          as String?,
    );
    if (page == null) {
      // The place page answers the site when the engineer picks a governorate,
      // so the wind page opens on it instead of asking for the same fact twice.
      // Only a governorate that holds exactly one row of table (7-1) is taken:
      // where the table prints several sites inside it, which one is the site is
      // his to say and the page leaves it empty.
      final climate = decodeClimateInput(
        AppState.instance.project?.modules[kClimateModule]?[kClimateInputKey]
            as String?,
      );
      final g = governorateOf(climate?.governorate);
      if (g != null) {
        _site = soleWindSite(g);
        if (g.windSites.isEmpty) _governorateWithNoRow = g.arabic;
      }
      return;
    }
    final i = page.inputs;
    _route = i.route;
    _site = i.site;
    _terrain = i.terrain;
    _exposure = i.exposure;
    _direction = i.direction;
    _kind = i.buildingKind;
    _bays = i.roofBays;
    _openings = i.openings;
    _material = i.material;
    _latticeTower = i.latticeTower;
    _separatedStoreys = i.separatedStoreys;
    void put(String key, double? v) {
      _edits[key]!.text = v == null ? '' : _plain(v);
    }

    put('height', i.heightM);
    put('length', i.lengthM);
    put('width', i.widthM);
    put('slope', i.roofSlopeDeg);
    put('cs', i.csEntered);
    put('internalZ', i.internalHeightM);
    for (final v in _WindCase.values) {
      if (v.name == page.caseName) _case = v;
    }
    _fenceSupport = page.fenceSupport;
    _chimneyShape = page.chimneyShape;
    _chimneyState = page.chimneyState;
    _vaultPosition = page.vaultPosition;
    _domeZone = page.domeZone;
    _canopyPosition = page.canopyPosition;
    _towerShape = page.towerShape;
    _frameShape = page.frameShape;
    for (final entry in page.caseNumbers.entries) {
      _caseEdits[entry.key]?.text = _plain(entry.value);
    }
  }

  /// A value written the way an engineer writes it, not with the four decimals
  /// of a printed number.
  static String _plain(double v) {
    final s = v.toStringAsFixed(6);
    return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  /// A change the engineer made: redraw, and put the whole page in the project
  /// so it reopens on it and the report set can print it without the page open.
  void _set(VoidCallback change) {
    super.setState(change);
    final p = AppState.instance.project;
    if (p == null) return;
    AppState.instance.touch(
      kWindModule,
      kWindInputKey,
      encodeWindPage(_page()),
    );
  }

  WindPage _page() => WindPage(
    inputs: _inputs,
    caseName: _case == _WindCase.none ? null : _case.name,
    fenceSupport: _fenceSupport,
    chimneyShape: _chimneyShape,
    chimneyState: _chimneyState,
    vaultPosition: _vaultPosition,
    domeZone: _domeZone,
    canopyPosition: _canopyPosition,
    towerShape: _towerShape,
    frameShape: _frameShape,
    caseNumbers: {
      for (final e in _caseEdits.entries)
        if (_caseNum(e.key) != null) e.key: _caseNum(e.key)!,
    },
  );

  @override
  void dispose() {
    for (final c in _edits.values) {
      c.dispose();
    }
    for (final c in _caseEdits.values) {
      c.dispose();
    }
    super.dispose();
  }

  WindInputs get _inputs => WindInputs(
    route: _route,
    site: _site,
    terrain: _terrain,
    exposure: _exposure,
    heightM: _num('height'),
    lengthM: _num('length'),
    widthM: _num('width'),
    direction: _direction,
    buildingKind: _kind,
    roofSlopeDeg: _num('slope'),
    roofBays: _bays,
    openings: _openings,
    csEntered: _num('cs'),
    material: _material,
    separatedStoreys: _separatedStoreys,
    latticeTower: _latticeTower,
    internalHeightM: _num('internalZ'),
  );

  /// The special case, computed from the same q the building used. A case
  /// cannot invent its own pressure: q is the site's, once.
  WindCaseResult? _caseResult(WindResult result) {
    final path = result.path;
    final exposure = _exposure;
    final height = _num('height');
    if (_case == _WindCase.none) return null;
    if (path == null || exposure == null || height == null) {
      return WindCaseResult(
        name: _caseName,
        lines: const [],
        refusals: const [
          WindRefusal(
            code: 'CASE_NEEDS_THE_MAIN_PATH',
            what: 'the special case',
            why:
                'a special case is C_f k q A on the same q as the building, '
                'and q is not computed yet: the inputs above it are not all in',
            effect: 'every number in this case',
          ),
        ],
      );
    }
    switch (_case) {
      case _WindCase.none:
        return null;
      case _WindCase.fence:
        return fenceDesign(
          qKnm2: path.qKnm2,
          exposure: exposure,
          i: WindFenceInputs(
            lengthM: _caseNum('length'),
            heightM: _caseNum('height'),
            support: _fenceSupport,
          ),
        );
      case _WindCase.chimney:
        return chimneyDesign(
          qKnm2: path.qKnm2,
          exposure: exposure,
          i: WindChimneyInputs(
            shape: _chimneyShape,
            diameterM: _caseNum('diameter'),
            heightM: _caseNum('height'),
            state: _chimneyState,
            protrusionDepthM: _caseNum('protrusion'),
            phiDeg: _caseNum('phi'),
          ),
        );
      case _WindCase.vault:
        return vaultDesign(
          qKnm2: path.qKnm2,
          exposure: exposure,
          heightM: height,
          i: WindVaultInputs(
            riseM: _caseNum('rise'),
            spanM: _caseNum('span'),
            position: _vaultPosition,
          ),
        );
      case _WindCase.dome:
        return domeDesign(
          qKnm2: path.qKnm2,
          exposure: exposure,
          heightM: height,
          i: WindDomeInputs(
            riseM: _caseNum('rise'),
            spanM: _caseNum('span'),
            position: _vaultPosition,
            zone: _domeZone,
          ),
        );
      case _WindCase.canopy:
        return canopyDesign(
          qKnm2: path.qKnm2,
          exposure: exposure,
          heightM: height,
          i: WindCanopyInputs(
            slopeDeg: _caseNum('slope'),
            widthM: _caseNum('width'),
            depthM: _caseNum('depth'),
            position: _canopyPosition,
          ),
        );
      case _WindCase.tower:
        return towerDesign(
          qKnm2: path.qKnm2,
          exposure: exposure,
          i: WindTowerInputs(
            e: _caseNum('e'),
            shape: _towerShape,
            memberAreaM2: _caseNum('members'),
            enclosedAreaM2: _caseNum('enclosed'),
            heightM: _caseNum('height'),
          ),
        );
      case _WindCase.frame:
        return frameDesign(
          qKnm2: path.qKnm2,
          exposure: exposure,
          i: WindFrameInputs(
            e: _caseNum('e'),
            shape: _frameShape,
            depthM: _caseNum('depth'),
            memberAreaM2: _caseNum('members'),
            heightM: _caseNum('height'),
          ),
        );
    }
  }

  String get _caseName => switch (_case) {
    _WindCase.none => 'None',
    _WindCase.fence => 'Fence or billboard, 7-6-5',
    _WindCase.chimney => 'Chimney, 7-6-6',
    _WindCase.vault => 'Vaulted roof, 7-6-7',
    _WindCase.dome => 'Dome, 7-6-8',
    _WindCase.canopy => 'Canopy, 7-6-9',
    _WindCase.tower => 'Lattice tower, 7-6-10',
    _WindCase.frame => 'Lattice frame, 7-6-11',
  };

  @override
  Widget build(BuildContext context) {
    final result = windFor(_inputs);
    final special = _caseResult(result);
    final rows = windCardRows(result, special: special);
    final blocked = result.blocked;
    final p = context.palette;

    return SheetScaffold(
      title: tr('Wind'),
      subtitle: 'ECP 201-2012 · chapter 7',
      stateWord: blocked ? tr('INVALID INPUT') : tr('COMPUTED'),
      stateColor: blocked ? p.fail : p.pass,
      stateHint: blocked
          ? tr('An input is missing, so nothing under it was computed')
          : tr('Every number names the table it came from'),
      tabs: [tr('WIND')],
      tabIndex: 0,
      onTab: (_) {},
      unsetInputs: [for (final r in result.refusals) r.what],
      beforeUnset: _ResultStrip(result: result, site: _site, terrain: _terrain),
      children: [
        const SizedBox(height: 8),
        if (!blocked) ...[
          const SectionLabel('THE ANSWER', trailing: 'OWN ENGINE'),
          const SizedBox(height: 8),
          for (final r in rows) _Row(r),
          const SizedBox(height: 30),
        ],
        const SectionLabel('THE SITE', trailing: 'FROM THE TABLES'),
        const SizedBox(height: 8),
        _Pick<WindRoute>(
          label: tr('Design method'),
          options: WindRoute.values,
          labelOf: (v) => v == WindRoute.ordinary
              ? tr('An ordinary building, 7-3')
              : tr('An unusual or vibrating structure'),
          selected: _route,
          onPick: (v) => _set(() => _route = v),
        ),
        if (_governorateWithNoRow != null) ...[
          NoticeStrip(
            text: trf(
              'table (7-1) p.7-86 prints no row for {0}, so the app has no speed for it: set the speed yourself by picking the printed site it is nearest to (clause 7-4-2), and the row will say it was your reading',
              [_governorateWithNoRow!],
            ),
          ),
          const SizedBox(height: 8),
        ],
        _TablePick<WindSite>(
          label: 'Site, for the basic wind speed',
          rows: WindSite.values,
          labelOf: (v) => v.labelIn(isArabic),
          valueOf: (v) => '${v.speedMps.toStringAsFixed(0)} m/s',
          selected: _site,
          onPick: (v) => _set(() => _site = v),
          sheetTitle: 'The site, from table (7-1)',
          sheetNote: (n) =>
              trf('{0} rows, each with the speed the table gives it', [n]),
          searchable: true,
        ),
        _TablePick<WindTerrain>(
          label: 'Ground topography',
          rows: WindTerrain.values,
          labelOf: (v) => v.label,
          valueOf: (v) => 'C_t ${v.ct.toStringAsFixed(2)}',
          selected: _terrain,
          onPick: (v) => _set(() => _terrain = v),
          sheetTitle: 'The ground topography, from table (7-2)',
          sheetNote: (n) => trf('{0} rows, each with the C_t it carries', [n]),
        ),
        _Pick<WindExposure>(
          label: tr('Exposure'),
          options: WindExposure.values,
          labelOf: (v) => v.label,
          selected: _exposure,
          onPick: (v) => _set(() => _exposure = v),
        ),
        const SizedBox(height: 30),
        const SectionLabel('THE BUILDING', trailing: 'YOURS TO SET'),
        const SizedBox(height: 8),
        _Num(
          label: tr('Building height'),
          unit: 'm',
          controller: _edits['height']!,
          onChanged: (_) => _set(() {}),
        ),
        _Num(
          label: tr('Plan dimension, long face'),
          unit: 'm',
          controller: _edits['length']!,
          onChanged: (_) => _set(() {}),
        ),
        _Num(
          label: tr('Plan dimension, short face'),
          unit: 'm',
          controller: _edits['width']!,
          onChanged: (_) => _set(() {}),
        ),
        _Pick<WindDirection>(
          label: tr('Wind direction'),
          options: WindDirection.values,
          labelOf: (v) => v.label,
          selected: _direction,
          onPick: (v) => _set(() => _direction = v),
        ),
        _Pick<WindBuildingKind>(
          label: tr('Roof shape'),
          options: WindBuildingKind.values,
          labelOf: (v) => v.label,
          selected: _kind,
          onPick: (v) => _set(() => _kind = v),
        ),
        if (_kind == WindBuildingKind.pitchedRoof ||
            _kind == WindBuildingKind.singleSlopeUp ||
            _kind == WindBuildingKind.singleSlopeDown ||
            _kind == WindBuildingKind.multiBayRoof)
          _Num(
            label: tr('Roof slope'),
            unit: '°',
            controller: _edits['slope']!,
            onChanged: (_) => _set(() {}),
          ),
        if (_kind == WindBuildingKind.multiBayRoof)
          _Pick<WindRoofBays>(
            label: tr('Which several-bay case'),
            options: WindRoofBays.values,
            labelOf: (v) => v.label,
            selected: _bays,
            onPick: (v) => _set(() => _bays = v),
          ),
        _Pick<WindOpenings>(
          label: tr('Where most of the openings are'),
          options: WindOpenings.values,
          labelOf: (v) => v.label,
          selected: _openings,
          onPick: (v) => _set(() => _openings = v),
        ),
        _Num(
          label: tr('C_s, the structure coefficient'),
          unit: '-',
          controller: _edits['cs']!,
          onChanged: (_) => _set(() {}),
        ),
        _Num(
          label: tr('The height the internal k is read at'),
          unit: 'm',
          controller: _edits['internalZ']!,
          onChanged: (_) => _set(() {}),
        ),
        _Pick<WindStructureMaterial>(
          label: tr('Structure material, for C_s'),
          options: WindStructureMaterial.values,
          labelOf: (v) => v.label,
          selected: _material,
          onPick: (v) => _set(() => _material = v),
        ),
        _Flag(
          label: tr('Separated storeys'),
          on: _separatedStoreys,
          onTap: () => _set(() => _separatedStoreys = !_separatedStoreys),
        ),
        _Flag(
          label: tr('A lattice tower'),
          on: _latticeTower,
          onTap: () => _set(() => _latticeTower = !_latticeTower),
        ),

        const SizedBox(height: 30),
        if (blocked) ...[
          const SectionLabel(
            'WHAT STOPS IT',
            trailing: 'NOTHING UNDER IT IS COMPUTED',
          ),
          const SizedBox(height: 6),
          for (final r in rows) _Row(r),

          const SizedBox(height: 30),
        ],
        const SectionLabel('A SPECIAL CASE', trailing: 'ONE AT A TIME'),
        const SizedBox(height: 8),
        _Pick<_WindCase>(
          label: tr('Which case'),
          options: _WindCase.values,
          labelOf: (v) => switch (v) {
            _WindCase.none => tr('None, the ordinary building only'),
            _WindCase.fence => tr('A fence or a billboard'),
            _WindCase.chimney => tr('A chimney or a minaret'),
            _WindCase.vault => tr('A vaulted roof'),
            _WindCase.dome => tr('A dome'),
            _WindCase.canopy => tr('A canopy'),
            _WindCase.tower => tr('A lattice tower'),
            _WindCase.frame => tr('A lattice frame'),
          },
          selected: _case,
          onPick: (v) => _set(() => _case = v),
        ),
        ..._caseInputs(),
        const SizedBox(height: 30),
        const SectionLabel(
          'WHAT THIS PAGE DOES NOT DO',
          trailing: 'EVERY TIME',
        ),
        const SizedBox(height: 8),
        for (final r in windLimitRows()) _Row(r),
        const SizedBox(height: 20),
        const NoticeStrip(),
      ],
    );
  }

  List<Widget> _caseInputs() {
    switch (_case) {
      case _WindCase.none:
        return const [];
      case _WindCase.fence:
        return [
          _Num(
            label: tr('Fence length, d'),
            unit: 'm',
            controller: _caseEdits['length']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Fence height, h'),
            unit: 'm',
            controller: _caseEdits['height']!,
            onChanged: (_) => _set(() {}),
          ),
          _Pick<WindFenceSupport>(
            label: tr('Standing on the ground or lifted'),
            options: WindFenceSupport.values,
            labelOf: (v) => v == WindFenceSupport.grounded
                ? tr('Standing on the ground')
                : tr('Lifted on columns'),
            selected: _fenceSupport,
            onPick: (v) => _set(() => _fenceSupport = v),
          ),
        ];
      case _WindCase.chimney:
        return [
          _Pick<WindChimneyShape>(
            label: tr('The section'),
            options: WindChimneyShape.values,
            labelOf: (v) => v.label,
            selected: _chimneyShape,
            onPick: (v) => _set(() => _chimneyShape = v),
          ),
          _Num(
            label: tr('Diameter, d'),
            unit: 'm',
            controller: _caseEdits['diameter']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Height, h'),
            unit: 'm',
            controller: _caseEdits['height']!,
            onChanged: (_) => _set(() {}),
          ),
          if (_chimneyShape == WindChimneyShape.circular)
            _Num(
              label: tr('Depth of the projections, d-prime'),
              unit: 'm',
              controller: _caseEdits['protrusion']!,
              onChanged: (_) => _set(() {}),
            ),
          _Pick<WindChimneyState>(
            label: tr('Working, closed, or a minaret'),
            options: WindChimneyState.values,
            labelOf: (v) => v.label,
            selected: _chimneyState,
            onPick: (v) => _set(() => _chimneyState = v),
          ),
          _Num(
            label: tr('Angle round the perimeter, phi'),
            unit: '°',
            controller: _caseEdits['phi']!,
            onChanged: (_) => _set(() {}),
          ),
        ];
      case _WindCase.vault:
      case _WindCase.dome:
        return [
          _Num(
            label: tr('Rise'),
            unit: 'm',
            controller: _caseEdits['rise']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Span'),
            unit: 'm',
            controller: _caseEdits['span']!,
            onChanged: (_) => _set(() {}),
          ),
          _Pick<WindVaultPosition>(
            label: tr('Above a building, or on the ground'),
            options: WindVaultPosition.values,
            labelOf: (v) => v == WindVaultPosition.aboveBuilding
                ? tr('Above a building')
                : tr('Standing on the ground'),
            selected: _vaultPosition,
            onPick: (v) => _set(() => _vaultPosition = v),
          ),
          if (_case == _WindCase.dome)
            _Pick<WindDomeZone>(
              label: tr('Which part of the dome'),
              options: WindDomeZone.values,
              labelOf: (v) => switch (v) {
                WindDomeZone.upperAndLowerSides => tr(
                  'The upper half and the lower side quarters',
                ),
                WindDomeZone.lowerFront => tr('The lower front'),
                WindDomeZone.lowerBack => tr('The lower back'),
              },
              selected: _domeZone,
              onPick: (v) => _set(() => _domeZone = v),
            ),
        ];
      case _WindCase.canopy:
        return [
          _Num(
            label: tr('Slope of the surface'),
            unit: '°',
            controller: _caseEdits['slope']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Width'),
            unit: 'm',
            controller: _caseEdits['width']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Depth, d'),
            unit: 'm',
            controller: _caseEdits['depth']!,
            onChanged: (_) => _set(() {}),
          ),
          _Pick<WindCanopyPosition>(
            label: tr('Above a building, or on the ground'),
            options: WindCanopyPosition.values,
            labelOf: (v) => v == WindCanopyPosition.aboveBuilding
                ? tr('Above a building')
                : tr('Standing on the ground'),
            selected: _canopyPosition,
            onPick: (v) => _set(() => _canopyPosition = v),
          ),
        ];
      case _WindCase.tower:
        return [
          _Pick<WindTowerShape>(
            label: tr('The shape'),
            options: WindTowerShape.values,
            labelOf: (v) => v.label,
            selected: _towerShape,
            onPick: (v) => _set(() => _towerShape = v),
          ),
          _Num(
            label: tr('Solidity ratio, e'),
            unit: '-',
            controller: _caseEdits['e']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Area of the members'),
            unit: 'm²',
            controller: _caseEdits['members']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Area the tower encloses'),
            unit: 'm²',
            controller: _caseEdits['enclosed']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Height'),
            unit: 'm',
            controller: _caseEdits['height']!,
            onChanged: (_) => _set(() {}),
          ),
        ];
      case _WindCase.frame:
        return [
          _Pick<WindFrameShape>(
            label: tr('The shape'),
            options: WindFrameShape.values,
            labelOf: (v) => v == WindFrameShape.flat
                ? tr('Flat members')
                : tr('Circular members'),
            selected: _frameShape,
            onPick: (v) => _set(() => _frameShape = v),
          ),
          _Num(
            label: tr('Solidity ratio, e'),
            unit: '-',
            controller: _caseEdits['e']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Depth, d'),
            unit: 'm',
            controller: _caseEdits['depth']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Area of the members'),
            unit: 'm²',
            controller: _caseEdits['members']!,
            onChanged: (_) => _set(() {}),
          ),
          _Num(
            label: tr('Height'),
            unit: 'm',
            controller: _caseEdits['height']!,
            onChanged: (_) => _set(() {}),
          ),
        ];
    }
  }
}

/// One row of the card. A caveat is painted in the review colour and keeps its
/// reason, because a caveat without its reason is a warning nobody can act on.
/// What the page has to say, at the top of the page.
///
/// The sheet used to open on twelve inputs and put the numbers under all of
/// them: with every input set, the first computed row sat below the fold, so
/// the screen answered a question he had not asked yet. The strip is the answer
/// first - three tiles, the numbers he opened the sheet for.
///
/// While inputs are still missing there is no q to show, but the tables have
/// already given their values: V for the site he picked, C_t for the ground he
/// picked. Those appear as tiles the moment he picks them, with the next input
/// named underneath. A screen that says only '10 inputs are not set' gives him
/// no reason to keep going; a screen where 33 m/s appears as soon as he picks
/// Cairo does.
class _ResultStrip extends StatelessWidget {
  const _ResultStrip({
    required this.result,
    required this.site,
    required this.terrain,
  });

  final WindResult result;
  final WindSite? site;
  final WindTerrain? terrain;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final path = result.path;
    final tiles = <Widget>[];
    String footer;

    if (path != null) {
      // The governing surface is the one with the largest pressure on it.
      final surfaces = [...path.surfaces]
        ..sort((a, b) => b.governingNet.abs().compareTo(a.governingNet.abs()));
      tiles.add(
        _Tile(
          label: 'q',
          value: path.qKnm2.toStringAsFixed(3),
          unit: 'kN/m2',
          source: 'Eq. (7-4), p. 7-85',
          tone: p.pass,
        ),
      );
      tiles.add(
        _Tile(
          label: 'Total force',
          value: path.totalForceKn.toStringAsFixed(1),
          unit: unitOf('kN'),
          source: 'Eq. (7-1), both faces',
          tone: p.ink,
        ),
      );
      if (surfaces.isNotEmpty) {
        tiles.add(
          _Tile(
            label: surfaces.first.surface.label,
            value: surfaces.first.governingNet.toStringAsFixed(3),
            unit: 'kN/m2',
            source: surfaces.first.governingDirection,
            tone: p.ink,
          ),
        );
      }
      footer = tr('Every number names the table it came from.');
    } else {
      final missing = result.refusals;
      tiles.add(
        _Tile(
          label: 'V',
          value: site == null ? '\u2014' : site!.speedMps.toStringAsFixed(0),
          unit: 'm/s',
          source: site == null ? 'table (7-1)' : tr(site!.label),
          tone: site == null ? p.mutedDeep : p.ink,
        ),
      );
      tiles.add(
        _Tile(
          label: 'C_t',
          value: terrain == null ? '\u2014' : terrain!.ct.toStringAsFixed(2),
          unit: '',
          source: terrain == null ? 'table (7-2)' : tr(terrain!.label),
          tone: terrain == null ? p.mutedDeep : p.ink,
        ),
      );
      tiles.add(
        _Tile(
          label: 'q',
          value: '\u2014',
          unit: 'kN/m2',
          source: tr('not yet'),
          tone: p.mutedDeep,
        ),
      );
      footer = missing.isEmpty
          ? tr('Nothing is missing.')
          : trf('Next: {0}. {1} inputs still to set.', [
              missing.first.what,
              '${missing.length}',
            ]);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: tiles[i]),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            footer,
            style: MTypeSheet.of(context).meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              color: p.mutedDeep,
            ),
          ),
        ],
      ),
    );
  }
}

/// One number on the strip: what it is, what it is worth, and where it came
/// from. The value is the largest thing in the tile, because it is the thing
/// the reader came for.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.value,
    required this.unit,
    required this.source,
    required this.tone,
  });

  final String label;
  final String value;
  final String unit;
  final String source;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = MTypeSheet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(label),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: type.meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            fontSize: 9.5,
            letterSpacing: track(1.1),
            fontWeight: FontWeight.w700,
            color: p.mutedDeep,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: type.item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: tone,
                  ),
                ),
              ),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 3),
              Text(
                unit,
                style: type.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 10,
                  color: p.mutedDeep,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          source,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: type.meta.copyWith(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            fontSize: 9.5,
            height: 1.25,
            color: p.mutedDeep,
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.row);

  final WindRow row;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tone = row.isCaveat ? p.review : p.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  tr(row.label),
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: tone,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // A value is a sentence as often as it is a number: a refusal and
              // a table reading both run long, and a Row that gives the label
              // the flexible width and the value none overflows the sheet the
              // moment a site is chosen. Both sides wrap now.
              Flexible(
                child: Text(
                  row.value,
                  textAlign: TextAlign.end,
                  style: MTypeSheet.of(context).value.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: tone,
                  ),
                ),
              ),
            ],
          ),
          if (row.source.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                row.source,
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  color: p.mutedDeep,
                ),
              ),
            ),
          if (row.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                row.note,
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  color: row.isCaveat ? tone : p.mutedDeep,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One number the engineer types. It starts empty and empty means not entered.
class _Num extends StatelessWidget {
  const _Num({
    required this.label,
    required this.unit,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final String unit;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final empty = controller.text.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(label),
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  empty ? tr('not entered') : unit,
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: empty ? p.review : p.mutedDeep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textAlign: TextAlign.right,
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
                fontSize: 15,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
                filled: true,
                fillColor: p.fill.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: p.fill.withValues(alpha: 0.12)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(
                    color: empty
                        ? p.review.withValues(alpha: 0.45)
                        : p.fill.withValues(alpha: 0.12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One choice out of a printed list. Nothing is selected until it is tapped.
class _Pick<T> extends StatelessWidget {
  const _Pick({
    required this.label,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final List<T> options;
  final String Function(T) labelOf;
  final T? selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(label),
                  style: MTypeSheet.of(context).item.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                  ),
                ),
              ),
              if (selected == null)
                Text(
                  tr('not chosen'),
                  style: MTypeSheet.of(context).meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: p.review,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final o in options)
                GestureDetector(
                  onTap: () => onPick(o),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: o == selected
                          ? p.brand.withValues(alpha: 0.18)
                          : p.fill.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: o == selected
                            ? p.brand
                            : p.fill.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Text(
                      tr(labelOf(o)),
                      style: MTypeSheet.of(context).meta.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        color: o == selected ? p.brand : p.inkSoft,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A pick whose options do not fit on the form, drawn as a field that opens the
/// table they come from.
///
/// The chips this replaces drew every row at once: the site was 22 rows of
/// table (7-1) and 269 px of form at 390 dp, 329 at 360, which pushed the first
/// numeric input off the screen; the ground topography is seven rows of table
/// (7-2) whose labels are the code's own sentences, and 179 px. A pick with two
/// or three short options stays chips, because a chip is one tap and a field is
/// two. A table is a lookup, so it gets a field.
class _TablePick<T> extends StatelessWidget {
  const _TablePick({
    required this.label,
    required this.rows,
    required this.labelOf,
    required this.valueOf,
    required this.selected,
    required this.onPick,
    required this.sheetTitle,
    required this.sheetNote,
    this.searchable = false,
  });

  final String label;
  final List<T> rows;
  final String Function(T) labelOf;
  final String Function(T) valueOf;
  final T? selected;
  final ValueChanged<T> onPick;

  /// The sheet's title, and the sentence under it that counts the rows, so a
  /// row that failed to build is a number that disagrees with the table.
  final String sheetTitle;
  final String Function(String count) sheetNote;

  /// Whether the table is long enough that a search earns its place. Seven rows
  /// are read at a glance; twenty-two are not.
  final bool searchable;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = selected;
    final item = MTypeSheet.of(context).item.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
    );
    final meta = MTypeSheet.of(context).meta.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: InkWell(
        onTap: () async {
          final picked = await showModalBottomSheet<T>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => _TableSheet<T>(
              title: sheetTitle,
              note: sheetNote,
              rows: rows,
              labelOf: labelOf,
              valueOf: valueOf,
              selected: s,
              searchable: searchable,
            ),
          );
          if (picked != null) onPick(picked);
        },
        child: Row(
          children: [
            // The label, and under it the row he chose. A table's rows are
            // sentences - 'Mountain peaks and the tops of cliffs' - and a
            // sentence in a chip on the right of a row runs off the screen; a
            // sentence under the label wraps, which is what a sentence does.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(label), style: item),
                  if (s != null) ...[
                    const SizedBox(height: 3),
                    Text(tr(labelOf(s)), style: meta.copyWith(color: p.brand)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (s == null)
              Text(tr('not chosen'), style: meta.copyWith(color: p.review))
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: p.brand.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.brand),
                ),
                child: Text(valueOf(s), style: meta.copyWith(color: p.brand)),
              ),
            const SizedBox(width: 6),
            Icon(Icons.expand_more, size: 18, color: p.mutedDeep),
          ],
        ),
      ),
    );
  }
}

/// The table itself, on a sheet: a search when the list is long, then one row
/// per option with the number the table gives it.
class _TableSheet<T> extends StatefulWidget {
  const _TableSheet({
    required this.title,
    required this.note,
    required this.rows,
    required this.labelOf,
    required this.valueOf,
    required this.selected,
    required this.searchable,
  });

  final String title;
  final String Function(String count) note;
  final List<T> rows;
  final String Function(T) labelOf;
  final String Function(T) valueOf;
  final T? selected;
  final bool searchable;

  @override
  State<_TableSheet<T>> createState() => _TableSheetState<T>();
}

class _TableSheetState<T> extends State<_TableSheet<T>> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<T> get _rows {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return widget.rows;
    return [
      for (final r in widget.rows)
        if (widget.labelOf(r).toLowerCase().contains(q) ||
            tr(widget.labelOf(r)).contains(q) ||
            widget.valueOf(r).toLowerCase().contains(q))
          r,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rows = _rows;
    final item = MTypeSheet.of(context).item.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
    );
    final meta = MTypeSheet.of(context).meta.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.85,
      decoration: BoxDecoration(
        color: p.ground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 10, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr(widget.title), style: item),
                        const SizedBox(height: 2),
                        Text(
                          widget.note('${rows.length}'),
                          style: meta.copyWith(color: p.mutedDeep),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, size: 18, color: p.muted),
                  ),
                ],
              ),
            ),
            if (widget.searchable)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                child: TextField(
                  key: const ValueKey('table-search'),
                  controller: _search,
                  onChanged: (v) => setState(() => _q = v),
                  style: item.copyWith(color: p.ink),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: p.fill.withValues(alpha: 0.05),
                    hintText: tr('Search a row, by its name or its number'),
                    hintStyle: meta.copyWith(color: p.mutedDeep),
                    prefixIcon: Icon(
                      Icons.search,
                      size: 18,
                      color: p.mutedDeep,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: p.hairline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: p.hairline),
                    ),
                  ),
                ),
              )
            else
              const SizedBox(height: 6),
            Expanded(
              child: rows.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        tr('Nothing in the table matches that.'),
                        style: meta.copyWith(color: p.mutedDeep),
                      ),
                    )
                  : ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: rows.length,
                      itemBuilder: (context, i) {
                        final r = rows[i];
                        final on = r == widget.selected;
                        return InkWell(
                          onTap: () => Navigator.of(context).pop(r),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: p.hairline),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    tr(widget.labelOf(r)),
                                    style: item.copyWith(
                                      color: on ? p.brand : p.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  widget.valueOf(r),
                                  style: meta.copyWith(
                                    color: on ? p.brand : p.mutedDeep,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  on ? Icons.check : Icons.chevron_right,
                                  size: 16,
                                  color: on ? p.brand : p.mutedDeep,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A yes or no the engineer sets, off until they set it.
class _Flag extends StatelessWidget {
  const _Flag({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
        child: Row(
          children: [
            Icon(
              on ? Icons.check_box_outlined : Icons.check_box_outline_blank,
              size: 18,
              color: on ? p.brand : p.mutedDeep,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr(label),
                style: MTypeSheet.of(context).item.copyWith(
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
      ),
    );
  }
}
