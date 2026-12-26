// The place page: one governorate picked, and what the printed tables say about
// it, on one screen, in the code's own words.
//
// The page exists because the same pick answers three questions that were being
// asked on three screens: the basic wind speed of table (7-1), the seismic zone
// of table (8-2-b), and the design temperature. It does not compute a wind
// pressure and it does not design anything: it reads the tables and hands their
// rows to the pages that do, through the project.
//
// Three rules are the whole of the honesty of this screen, and each is visible:
//
// 1. A number the table prints is shown with the table, the page and the row it
//    came from. Nothing is shown without its source.
// 2. Where the table has no row for the governorate the page refuses, names the
//    clause that covers the gap (7-4-2 for wind), and offers the printed rows
//    as a choice - it does not guess at the nearest town. The nearest site is a
//    fact about the map, and this app carries no map.
// 3. A number the engineer types over a table's is marked as his: the row turns
//    to the review's amber, says "manual, not from the code", and keeps the
//    table's own value beside it so the two can be compared. A number the code
//    does not print at all (the design temperature range) starts empty and says
//    why it is empty.
//
// The exposure and the topography are on this screen too, because the engineer
// setting a site wants them in front of him, but they are not read from the
// governorate: tables (7-2) and (7-3) key them by the ground around the site,
// not by the place's name, and a governorate holds a city centre and open
// desert both. The screen says that instead of picking one for him.

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'climate_project.dart';
import 'climate_tables.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'number_input.dart';
import 'seismic_zones.dart';
import 'wind_tables.dart';

class ClimateScreen extends StatefulWidget {
  const ClimateScreen({super.key});

  @override
  State<ClimateScreen> createState() => _ClimateScreenState();
}

class _ClimateScreenState extends State<ClimateScreen> {
  String? _governorate;
  WindSite? _windSite;
  String? _seismicPlace;
  WindExposure? _exposure;
  WindTerrain? _terrain;

  final _vManual = TextEditingController();
  final _agManual = TextEditingController();
  final _temperature = TextEditingController();
  final _height = TextEditingController();

  @override
  void initState() {
    super.initState();
    final i = decodeClimateInput(
      AppState.instance.project?.modules[kClimateModule]?[kClimateInputKey]
          as String?,
    );
    if (i == null) return;
    _governorate = i.governorate;
    _seismicPlace = i.seismicPlace;
    for (final s in WindSite.values) {
      if (s.name == i.windSite) _windSite = s;
    }
    _vManual.text = _plain(i.vManual);
    _agManual.text = _plain(i.agManual);
    _temperature.text = _plain(i.temperatureC);
  }

  @override
  void dispose() {
    for (final c in [_vManual, _agManual, _temperature, _height]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _plain(double? v) {
    if (v == null) return '';
    final s = v.toStringAsFixed(6);
    return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  double? _num(TextEditingController c) => parseNumber(c.text);

  void _set(VoidCallback change) {
    setState(change);
    final p = AppState.instance.project;
    if (p == null) return;
    AppState.instance.touch(
      kClimateModule,
      kClimateInputKey,
      encodeClimateInput(
        ClimateInput(
          governorate: _governorate,
          windSite: _windSite?.name,
          seismicPlace: _seismicPlace,
          vManual: _num(_vManual),
          agManual: _num(_agManual),
          temperatureC: _num(_temperature),
        ),
      ),
    );
  }

  Governorate? get _gov => governorateOf(_governorate);

  /// The row of table (7-1) the speed is read from: the one the engineer picked
  /// inside the governorate, or the governorate's only row. Null where the
  /// governorate holds none and he has not picked one.
  WindSite? get _site {
    final g = _gov;
    if (_windSite != null) return _windSite;
    if (g == null) return null;
    return soleWindSite(g);
  }

  /// The row of table (8-2-b) the zone is read from.
  SeismicZoneEntry? get _seismicRow {
    final g = _gov;
    if (g == null) return null;
    final rows = g.seismicRows;
    if (_seismicPlace != null) {
      for (final r in rows) {
        if ((r.city ?? r.governorate) == _seismicPlace) return r;
      }
    }
    return rows.length == 1 ? rows.first : null;
  }

  Future<void> _pickGovernorate() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.card,
      builder: (_) => _GovernorateSheet(selected: _governorate),
    );
    if (chosen == null) return;
    _set(() {
      if (chosen.isEmpty) {
        _governorate = null;
        _windSite = null;
        _seismicPlace = null;
        return;
      }
      _governorate = chosen;
      // A new governorate invalidates the two choices that belonged to the old
      // one: keeping them would read a site inside the wrong governorate.
      _windSite = null;
      _seismicPlace = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final g = _gov;
    final site = _site;
    final row = _seismicRow;
    final height = _num(_height);
    final exposure = _exposure;
    final k = (height == null || exposure == null)
        ? null
        : kAt(zM: height, exposure: exposure);
    final vManual = _num(_vManual);
    final agManual = _num(_agManual);

    return SheetScaffold(
      title: tr('The place'),
      subtitle: 'ECP 201-2012 · tables (7-1) (7-2) (7-3) (8-2-b)',
      stateWord: g == null ? tr('NOT ENTERED YET') : tr('READ FROM THE TABLES'),
      stateColor: g == null ? p.muted : p.pass,
      stateHint: g == null
          ? tr('Pick a governorate and the tables answer')
          : tr('Every number names the table it came from'),
      tabs: [tr('THE PLACE')],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        const SizedBox(height: 8),
        const SectionLabel('THE PLACE', trailing: 'ONE PICK'),
        const SizedBox(height: 8),
        _Field(
          label: tr('Governorate'),
          value: g == null ? tr('not chosen') : g.label(isArabic),
          hint: g == null
              ? tr('table (8-2-b) p.119 prints the governorates')
              : '${g.arabic} · ${g.english}',
          onTap: _pickGovernorate,
          onClear: g == null ? null : () => _set(() => _governorate = null),
        ),

        const SizedBox(height: 30),
        const SectionLabel('WIND, TABLE (7-1)', trailing: 'p. 7-86'),
        const SizedBox(height: 8),
        if (g == null)
          _Line(
            label: tr('The basic wind speed'),
            value: '—',
            source: tr('pick a governorate first'),
          )
        else if (g.windSites.isEmpty) ...[
          _Line(
            label: tr('The basic wind speed'),
            value: tr('not in the table'),
            source:
                'table (7-1) p.7-86 · ${trf('no row for {0}', [g.label(isArabic)])}',
            note: tr(
              'clause 7-4-2: a location the table does not list takes the value of the nearest site it does list. Which site is nearest is a fact about the map, and this app does not carry one, so it does not choose for you: pick the printed site the site is nearest to, and the row will say it was your reading.',
            ),
            caveat: true,
          ),
          const SizedBox(height: 4),
          _Chips<WindSite>(
            label: tr('Pick the printed site the site is nearest to'),
            options: WindSite.values,
            labelOf: (v) => v.labelIn(isArabic),
            selected: _windSite,
            onPick: (v) => _set(() => _windSite = v),
          ),
        ] else if (g.windSites.length > 1) ...[
          _Chips<WindSite>(
            label: trf('Which site in {0}', [g.label(isArabic)]),
            options: g.windSites,
            labelOf: (v) => v.labelIn(isArabic),
            selected: _windSite,
            onPick: (v) => _set(() => _windSite = v),
          ),
          const SizedBox(height: 4),
          if (site == null)
            _Line(
              label: tr('The basic wind speed'),
              value: '—',
              source: trf(
                'this governorate holds {0} printed rows, so the table does not say which one is the site',
                ['${g.windSites.length}'],
              ),
            )
          else
            _Line(
              label: tr('The basic wind speed'),
              value: '${site.speedMps.toStringAsFixed(0)} m/s',
              source: site.reading.source,
            ),
        ] else if (site != null)
          _Line(
            label: tr('The basic wind speed'),
            value: '${site.speedMps.toStringAsFixed(0)} m/s',
            source: '${site.reading.source} · ${site.label}',
          ),
        if (site != null) ...[
          const SizedBox(height: 4),
          _Num(
            label: tr('V you enter instead'),
            unit: 'm/s',
            controller: _vManual,
            onChanged: (_) => _set(() {}),
          ),
          if (vManual != null)
            _Line(
              label: tr('What the design uses'),
              value: '${_plain(vManual)} m/s',
              source: tr('manual, not from the code'),
              note: trf(
                'table (7-1) prints {0} m/s for {1}. The number you typed stands in its place on every page that reads this project, and this line is on the report so the difference is not silent.',
                [site.speedMps.toStringAsFixed(0), site.label],
              ),
              caveat: true,
            ),
        ],

        const SizedBox(height: 30),
        const SectionLabel('THE GROUND', trailing: '(7-2) (7-3)'),
        const SizedBox(height: 6),
        _Note(
          tr(
            'Tables (7-2) and (7-3) key the topography and the exposure by the ground around the site, not by the governorate: one governorate holds a city centre and open desert both. So they are chosen here, beside the place, and the screen does not read them from its name.',
          ),
        ),
        const SizedBox(height: 4),
        _Chips<WindExposure>(
          label: tr('Exposure, table (7-3) p.7-88'),
          options: WindExposure.values,
          labelOf: (v) => v.label,
          selected: _exposure,
          onPick: (v) => setState(() => _exposure = v),
        ),
        _Chips<WindTerrain>(
          label: tr('Topography, table (7-2) p.7-87'),
          options: WindTerrain.values,
          labelOf: (v) => v.label,
          selected: _terrain,
          onPick: (v) => setState(() => _terrain = v),
        ),
        _Num(
          label: tr('The height k is read at'),
          unit: 'm',
          controller: _height,
          onChanged: (_) => setState(() {}),
        ),
        if (_terrain != null)
          _Line(
            label: tr('C_t, the topography coefficient'),
            value: _terrain!.ct.toStringAsFixed(2),
            source: _terrain!.reading.source,
            note: _terrain!.note,
          ),
        if (exposure != null && height != null)
          if (k == null)
            _Line(
              label: tr('k, the exposure coefficient'),
              value: tr('outside the table'),
              source: trf('table (7-3) stops at {0} m', ['240']),
              caveat: true,
            )
          else
            _Line(
              label: tr('k, the exposure coefficient'),
              value: k.text,
              source: k.source,
              note: k.note,
            ),

        const SizedBox(height: 30),
        const SectionLabel('SEISMIC, TABLE (8-2-B)', trailing: 'p. 119'),
        const SizedBox(height: 8),
        if (g == null)
          _Line(
            label: tr('The seismic zone'),
            value: '—',
            source: tr('pick a governorate first'),
          )
        else if (g.seismicRows.isEmpty)
          _Line(
            label: tr('The seismic zone'),
            value: tr('not in the table'),
            source:
                'table (8-2-b) p.119 · ${trf('no row for {0}', [g.label(isArabic)])}',
            note: tr(
              'The table names no row for this governorate, so the app prints no zone. Figure (8-1) p.118 is the map that covers a place the table misses, and it is not digitised here.',
            ),
            caveat: true,
          )
        else ...[
          if (g.seismicRows.length > 1)
            _Chips<String>(
              label: trf('Which row of {0}', [g.label(isArabic)]),
              options: [for (final r in g.seismicRows) r.city ?? r.governorate],
              labelOf: (v) => v,
              selected: _seismicPlace,
              onPick: (v) => _set(() => _seismicPlace = v),
            ),
          if (row == null)
            _Line(
              label: tr('The seismic zone'),
              value: '—',
              source: trf(
                'table (8-2-b) prints {0} rows for this governorate, so the zone depends on the site inside it',
                ['${g.seismicRows.length}'],
              ),
            )
          else ...[
            _Line(
              label: tr('The seismic zone'),
              value: row.zone,
              source:
                  'table (8-2-b) p.119 · ${row.governorate}${row.city == null ? '' : ' · ${row.city}'}',
              note: row.multiZone
                  ? trf(
                      'the table prints {0} for this row and leaves the choice inside the governorate to the site; the governing one - the higher - is taken, which is what clause 8-4-1-4 asks for',
                      [row.zone],
                    )
                  : '',
            ),
            if (row.agG != null)
              _Line(
                label: tr('a_g, the design ground acceleration'),
                value: '${row.agG!.toStringAsFixed(3)} g',
                source:
                    'table (8-2-a) p.116 · ${tr('zone')} ${row.zones.join(' / ')}',
              ),
          ],
        ],
        if (row?.agG != null) ...[
          const SizedBox(height: 4),
          _Num(
            label: tr('a_g you enter instead'),
            unit: 'g',
            controller: _agManual,
            onChanged: (_) => _set(() {}),
          ),
          if (agManual != null)
            _Line(
              label: tr('What the design uses'),
              value: '${_plain(agManual)} g',
              source: tr('manual, not from the code'),
              note: trf(
                'table (8-2-a) prints {0} g for zone {1}. The number you typed stands in its place on every page that reads this project.',
                [row!.agG!.toStringAsFixed(3), row.zones.join(' / ')],
              ),
              caveat: true,
            ),
        ],

        const SizedBox(height: 30),
        const SectionLabel('TEMPERATURE, CLAUSE 5-10', trailing: 'p. 53'),
        const SizedBox(height: 6),
        _Line(
          label: tr('The design temperature range, concrete'),
          value: '±${kDesignTemperatureConcreteK.toStringAsFixed(0)} K',
          source: kTemperatureSource,
          note: trf(
            'The page prints one range for the whole country and carries no map and no governorate, so this number is the same in every place: the governorate does not move it. Steel and composite structures take ±{0} K on the same item, and a concrete column ±{1} K between opposite faces.',
            [
              kDesignTemperatureSteelK.toStringAsFixed(0),
              kDesignTemperatureColumnFacesK.toStringAsFixed(0),
            ],
          ),
        ),
        _Num(
          label: tr('A range you enter instead'),
          unit: 'K',
          controller: _temperature,
          onChanged: (_) => _set(() {}),
        ),
        if (_num(_temperature) != null)
          _Line(
            label: tr('What the design uses'),
            value: '${_plain(_num(_temperature))} K',
            source: tr('manual, not from the code'),
            note: trf(
              'clause 5-10 p.53 prints ±{0} K for concrete. The number you typed stands in its place on every page that reads this project.',
              [kDesignTemperatureConcreteK.toStringAsFixed(0)],
            ),
            caveat: true,
          ),

        const SizedBox(height: 30),
        const SectionLabel(
          'WHAT THIS PAGE DOES NOT DO',
          trailing: 'EVERY TIME',
        ),
        const SizedBox(height: 8),
        for (final line in [
          tr(
            'It does not compute a wind pressure. The wind page reads the site from this record and does the chapter-7 arithmetic on its own page.',
          ),
          tr(
            'It does not design for the earthquake. The seismic page reads the place from this record and designs; the zone and a_g here are the table rows it starts from.',
          ),
          tr(
            'It does not interpolate a governorate the tables do not print, and it does not read the seismic map (figure 8-1) that covers them.',
          ),
        ])
          _Row(line),
        const SizedBox(height: 20),
      ],
    );
  }
}

/// One reading on the page: its name, its number, where the number came from,
/// and - when it is the engineer's number or a refusal - why it says so.
class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    required this.source,
    this.note = '',
    this.caveat = false,
  });

  final String label;
  final String value;
  final String source;
  final String note;
  final bool caveat;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = MTypeSheet.of(context);
    final tone = caveat ? p.review : p.ink;
    TextStyle s(TextStyle base) => base.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
      color: base.color == null ? null : (caveat ? tone : base.color),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label, style: s(type.item))),
              const SizedBox(width: 10),
              Text(
                '\u2066$value\u2069',
                style: s(type.value).copyWith(color: tone),
              ),
            ],
          ),
          if (source.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                source,
                style: type.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  color: caveat ? tone : p.mutedDeep,
                ),
              ),
            ),
          if (note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                note,
                style: type.meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  color: caveat ? tone : p.mutedDeep,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
      child: Text(
        tr(text),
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
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.review.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.review.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: MTypeSheet.of(context).meta.copyWith(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          color: p.ink,
          height: 1.35,
        ),
      ),
    );
  }
}

/// The governorate, picked out of the printed list. A name that is not in the
/// list is not offered: the page has no way to read a zone for it, and offering
/// it would end in a refusal the picker could have prevented.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.hint,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final String hint;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = MTypeSheet.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: type.item.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
              ),
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: type.value.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      color: p.ink,
                    ),
                  ),
                ),
                if (onClear != null)
                  TextButton(onPressed: onClear, child: Text(tr('Clear'))),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              hint,
              style: type.meta.copyWith(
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
      ),
    );
  }
}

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
    final type = MTypeSheet.of(context);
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
                  label,
                  style: type.item.copyWith(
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
                  style: type.meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    color: empty ? p.mutedDeep : p.mutedDeep,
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
              style: type.value.copyWith(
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
                  borderSide: BorderSide(color: p.fill.withValues(alpha: 0.12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A short printed list, tapped rather than typed: the rows are the code's, and
/// a typed approximation of one is a row the code does not print.
class _Chips<T> extends StatelessWidget {
  const _Chips({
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
    final type = MTypeSheet.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: type.item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final o in options)
                InkWell(
                  onTap: () => onPick(o),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: o == selected
                          ? p.brand.withValues(alpha: 0.18)
                          : p.fill.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: o == selected
                            ? p.brand
                            : p.fill.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Text(
                      labelOf(o),
                      style: type.meta.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        color: o == selected ? p.ink : p.inkSoft,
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

/// Table (8-2-b) as a list: every governorate the page prints, with the zones
/// it carries, so the pick is made against the page and not against a guess.
class _GovernorateSheet extends StatefulWidget {
  const _GovernorateSheet({this.selected});
  final String? selected;

  @override
  State<_GovernorateSheet> createState() => _GovernorateSheetState();
}

class _GovernorateSheetState extends State<_GovernorateSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = MTypeSheet.of(context);
    final list = [
      for (final g in kGovernorates)
        if (_q.trim().isEmpty ||
            g.arabic.contains(_q.trim()) ||
            g.english.toLowerCase().contains(_q.trim().toLowerCase()))
          g,
    ];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('The governorates, table (8-2-b) p.119'),
              style: type.section.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              onChanged: (v) => setState(() => _q = v),
              style: type.item.copyWith(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                color: p.ink,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: tr('Search'),
                hintStyle: type.meta.copyWith(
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
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final g = list[i];
                  final zones = <String>{for (final r in g.seismicRows) r.zone}
                      .join(' / ');
                  return ListTile(
                    dense: true,
                    title: Text(
                      g.label(isArabic),
                      style: type.item.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        color: p.ink,
                      ),
                    ),
                    subtitle: Text(
                      [
                        if (g.windSites.isNotEmpty)
                          '${tr('wind')} ${g.windSites.map((s) => s.speedMps.toStringAsFixed(0)).toSet().join(' / ')} m/s · ${g.windSites.map((s) => s.labelIn(isArabic)).join(' / ')}',
                        if (zones.isNotEmpty) '${tr('zone')} $zones',
                        if (g.windSites.isEmpty) tr('no row in table (7-1)'),
                      ].join(' · '),
                      style: type.meta.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        color: p.mutedDeep,
                      ),
                    ),
                    trailing: g.arabic == widget.selected
                        ? Icon(Icons.check, size: 16, color: p.pass)
                        : null,
                    onTap: () => Navigator.of(context).pop(g.arabic),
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
