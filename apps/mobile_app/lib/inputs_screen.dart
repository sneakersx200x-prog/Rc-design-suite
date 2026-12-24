import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'l10n.dart';
import 'cover_inputs.dart';
import 'cover_text.dart';
import 'design/system/components.dart';
import 'design/system/tokens.dart';
import 'number_input.dart';

// The four covers he types, each with the code's own requirement printed under
// it for the two-hour period he set, plus the second route the code allows: a
// plaster layer that counts as additional equivalent cover.
//
// Nothing here computes a cover. The field holds his number; the line under it
// says what the code asks for and turns red when his number, with or without
// plaster, is still short. A check that would pass by raising his value is not
// a check.

class InputsScreen extends StatefulWidget {
  const InputsScreen({super.key, this.initial});
  final CoverInputs? initial;

  @override
  State<InputsScreen> createState() => _InputsScreenState();
}

class _InputsScreenState extends State<InputsScreen> {
  /// The screen edits the project's own object, not a copy: every change goes
  /// through AppState and is written to disk, and leaving the screen flushes
  /// the debounce so nothing is lost to a kill.
  late CoverInputs covers = widget.initial ?? _fromAppState();

  static CoverInputs _fromAppState() => coverInputsFromAppState();

  /// One writer for every edit: the project object and the file behind it.
  void _commit(CoverInputs c) {
    setState(() => covers = c);
    final a = AppState.instance;
    a.touch('cover', 'slab', c.slabMm);
    a.touch('cover', 'beam', c.beamMm);
    a.touch('cover', 'column', c.columnMm);
    a.touch('cover', 'footing', c.footingMm);
    a.touch('cover', 'slabPlaster', c.slabPlasterMm);
    a.touch('cover', 'beamPlaster', c.beamPlasterMm);
    a.touch('cover', 'columnPlaster', c.columnPlasterMm);
    a.touch('cover', 'footingPlaster', c.footingPlasterMm);
    a.touch('cover', 'slabThickness', c.slabThicknessMm);
    a.touch('cover', 'columnLeast', c.columnLeastDimensionMm);
    a.touch('cover', 'durability', c.durabilityCoverMm);
    a.touch('cover', 'fireHours', c.fireHours);
    a.touch('cover', 'prestressed', '${c.prestressed}');
    a.touch('cover', 'exposure', c.exposure.name);
    a.touch('cover', 'aggregate', c.aggregate.name);
    final aggregateSize = c.aggregateSizeMm;
    if (aggregateSize != null) {
      a.touch('cover', 'aggregateSize', aggregateSize);
    }
  }

  @override
  void deactivate() {
    // Leaving the screen writes the debounce out, so a change survives a kill.
    AppState.instance.flush();
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        title: Text(
          tr('Inputs'),
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          AstructSectionLabel(
            text: tr('Concrete cover'),
            trailing: trf('fire period {0} h', [
              covers.fireHours.toStringAsFixed(
                covers.fireHours == covers.fireHours.roundToDouble() ? 0 : 1,
              ),
            ]),
          ),
          const SizedBox(height: Space.md),
          _PeriodCard(covers: covers, onChanged: _commit),
          const SizedBox(height: Space.md),
          _DurabilityCard(covers: covers, onChanged: _commit),
          const SizedBox(height: Space.md),
          for (final f in covers.fields) ...[
            _CoverCard(
              field: f,
              covers: covers,
              onCover: (v) => _commit(covers.withValue(f.key, v)),
              onPlaster: (v) => _commit(
                covers.withPlaster(
                  f.key,
                  v,
                  covers.fields.firstWhere((x) => x.key == f.key).plasterType ==
                          PlasterType.none
                      ? PlasterType.cementMortar
                      : covers.fields
                            .firstWhere((x) => x.key == f.key)
                            .plasterType,
                ),
              ),
              onPlasterType: (t) => _commit(
                covers.withPlaster(
                  f.key,
                  covers.fields.firstWhere((x) => x.key == f.key).plasterMm,
                  t,
                ),
              ),
            ),
            const SizedBox(height: Space.md),
          ],
          const SizedBox(height: Space.sm),
          _GeometryCard(covers: covers, onChanged: _commit),
          const SizedBox(height: Space.md),
          Text(
            trf(
              'Your number stays your number. Under each field is the cover the code asks for at {0} '
              'hours, from the table named beside it, measured to the outside of the links. A plaster '
              'layer counts as additional equivalent cover at 0.6 of its thickness for cement mortar, '
              'capped at 25 mm for lightweight insulating plaster, which is the note on p 2-41 to 2-42. '
              'The app never raises a cover for you: a check that would only pass at a higher cover is '
              'reported, not repaired.',
              [
                covers.fireHours.toStringAsFixed(
                  covers.fireHours == covers.fireHours.roundToDouble() ? 0 : 1,
                ),
              ],
            ),
            style: Type.caption(p),
          ),
          const SizedBox(height: Space.lg),
          AstructCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AstructSectionLabel(
                  text: tr('FIRE VERDICT'),
                  trailing: tr('per element'),
                ),
                const SizedBox(height: Space.sm),
                for (final f in covers.fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 3,
                            right: Space.sm,
                          ),
                          child: Icon(
                            !f.fireApplies
                                ? Icons.remove_circle_outline
                                : (f.meetsOnPlainCover
                                      ? Icons.check_circle_outline
                                      : (f.meetsWithPlaster
                                            ? Icons.info_outline
                                            : Icons.error_outline)),
                            size: 14,
                            color: !f.fireApplies
                                ? p.textSecondary
                                : (f.meetsOnPlainCover
                                      ? p.success
                                      : (f.meetsWithPlaster
                                            ? p.warning
                                            : p.error)),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            coverVerdictLine(covers, f),
                            style: Type.caption(p).copyWith(
                              color: f.belowFireMinimum
                                  ? p.error
                                  : (f.meetsWithPlaster
                                        ? p.warning
                                        : p.textPrimary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The fire period. Each element's row moves with it, and where a row is not
/// transcribed the card claims no value rather than borrowing one.
class _PeriodCard extends StatelessWidget {
  const _PeriodCard({required this.covers, required this.onChanged});
  final CoverInputs covers;
  final ValueChanged<CoverInputs> onChanged;

  static const List<double> periods = [1, 1.5, 2, 3, 4];

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return AstructCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AstructSectionLabel(
                  text: tr('FIRE PERIOD'),
                  trailing: tr('hours'),
                ),
              ),
              _Choice<double>(
                value: covers.fireHours,
                options: periods,
                label: (h) => h == h.roundToDouble()
                    ? h.toStringAsFixed(0)
                    : h.toStringAsFixed(1),
                onChanged: (h) => onChanged(covers.withFireHours(h)),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Expanded(
                child: Text(tr('Prestressed member'), style: Type.caption(p)),
              ),
              _Choice<bool>(
                value: covers.prestressed,
                options: const [false, true],
                label: (v) => tr(v ? 'yes' : 'no'),
                onChanged: (v) => onChanged(
                  CoverInputs(
                    slabMm: covers.slabMm,
                    beamMm: covers.beamMm,
                    columnMm: covers.columnMm,
                    footingMm: covers.footingMm,
                    slabPlasterMm: covers.slabPlasterMm,
                    beamPlasterMm: covers.beamPlasterMm,
                    columnPlasterMm: covers.columnPlasterMm,
                    footingPlasterMm: covers.footingPlasterMm,
                    slabPlasterType: covers.slabPlasterType,
                    beamPlasterType: covers.beamPlasterType,
                    columnPlasterType: covers.columnPlasterType,
                    footingPlasterType: covers.footingPlasterType,
                    aggregate: covers.aggregate,
                    beamContinuous: covers.beamContinuous,
                    beamWidthMm: covers.beamWidthMm,
                    columnLeastDimensionMm: covers.columnLeastDimensionMm,
                    slabThicknessMm: covers.slabThicknessMm,
                    exposure: covers.exposure,
                    durabilityCoverMm: covers.durabilityCoverMm,
                    fireHours: covers.fireHours,
                    prestressed: v,
                    fireProtectivePaint: covers.fireProtectivePaint,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              covers.prestressed
                  ? trf(
                      'Prestressed members have their own rows, the lower block of {0} and {1}. Neither is '
                      'transcribed, so a prestressed member claims no fire verdict here rather than borrowing '
                      'the reinforced rows',
                      [arName('جدول\u00A0٢-٢٥'), arName('جدول\u00A0٢-٧')],
                    )
                  : trf(
                      'A slab needs 100 mm of thickness up to 2 h and 150 mm at 3 and 4 h ({0}). A period with '
                      'no transcribed cover row claims no value',
                      [arName('جدول\u00A0٢-٢٥')],
                    ),
              style: Type.caption(p).copyWith(color: p.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// The durability cover, a second requirement beside the fire one: the cover has
/// to meet the greater of the two. The tables print a range per class, so the
/// value is the one read off them, and unset claims nothing.
class _DurabilityCard extends StatelessWidget {
  const _DurabilityCard({required this.covers, required this.onChanged});
  final CoverInputs covers;
  final ValueChanged<CoverInputs> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final unset = covers.durabilityCoverMm <= 0;
    return AstructCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AstructSectionLabel(
                  text: tr('DURABILITY'),
                  trailing: tr('tables 2-1 to 2-3'),
                ),
              ),
              _Choice<ExposureClass>(
                value: covers.exposure,
                options: ExposureClass.values,
                label: (e) => tr(e.label),
                onChanged: (e) => onChanged(
                  covers.withDurability(e, covers.durabilityCoverMm),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Durability cover'), style: Type.caption(p)),
                    Text(
                      '${tr(covers.exposure.label)}: ${sym(covers.exposure.printedRange)}',
                      style: Type.caption(p).copyWith(fontSize: 9.5),
                    ),
                  ],
                ),
              ),
              _NumberField(
                value: covers.durabilityCoverMm,
                onChanged: (v) =>
                    onChanged(covers.withDurability(covers.exposure, v)),
                tone: unset ? p.warning : p.textPrimary,
                width: 92,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              unset
                  ? tr(
                      'Not set. The tables print a range, so the value is the one you read off them; until '
                      'then no durability verdict is claimed and the fire value is the only requirement shown',
                    )
                  : trf(
                      'The requirement is the greater of this and the fire value. {0}',
                      [coverDurabilityLine(covers, covers.column)],
                    ),
              style: Type.caption(p)
                  .copyWith(color: unset ? p.warning : p.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverCard extends StatelessWidget {
  const _CoverCard({
    required this.field,
    required this.covers,
    required this.onCover,
    required this.onPlaster,
    required this.onPlasterType,
  });
  final CoverField field;
  final CoverInputs covers;
  final ValueChanged<double> onCover;
  final ValueChanged<double> onPlaster;
  final ValueChanged<PlasterType> onPlasterType;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final failing = field.belowFireMinimum;
    final closesWithPlaster = field.meetsWithPlaster;
    final tone = failing
        ? p.error
        : (closesWithPlaster ? p.warning : p.textPrimary);
    return AstructCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(field.label), style: Type.body(p)),
                    Text(
                      trf('his entry, {0}', [field.sourceCell]),
                      style: Type.caption(p).copyWith(fontSize: 9.5),
                    ),
                  ],
                ),
              ),
              _NumberField(
                value: field.mm,
                onChanged: onCover,
                tone: tone,
                width: 92,
              ),
            ],
          ),
          const SizedBox(height: Space.xs + 2),
          Text(
            field.fireApplies
                ? trf('Code requires {0} mm at {1} h  ·  {2}', [
                    field.fireMinimumMm.toStringAsFixed(0),
                    covers.fireHours.toStringAsFixed(
                      covers.fireHours == covers.fireHours.roundToDouble()
                          ? 0
                          : 1,
                    ),
                    arName(field.table),
                  ])
                : trf('No fire requirement applies  ·  {0}', [
                    arName(tr(field.table)),
                  ]),
            style: Type.caption(p)
                .copyWith(color: failing ? p.error : p.textSecondary),
          ),
          if (field.tableName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              // The table's name on its own line: inside a Latin sentence the
              // Arabic name breaks at its own hyphen, and it has to stay whole.
              child: Text(
                field.tableName,
                textDirection: TextDirection.rtl,
                style: Type.caption(p).copyWith(color: p.textSecondary),
              ),
            ),
          if (field.fireApplies) ...[
            const SizedBox(height: Space.sm),
            Row(
              children: [
                Expanded(child: Text(tr('Plaster'), style: Type.caption(p))),
                _NumberField(
                  value: field.plasterMm,
                  onChanged: onPlaster,
                  tone: p.textPrimary,
                  width: 76,
                ),
                const SizedBox(width: Space.sm),
                _Choice<PlasterType>(
                  value: field.plasterType,
                  options: PlasterType.values,
                  label: (t) => tr(t.label),
                  onChanged: onPlasterType,
                ),
              ],
            ),
            if (field.plasterEquivalentMm > 0)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  trf(
                    'Plaster adds {0} mm equivalent, so {1} mm against the {2} mm required',
                    [
                      field.plasterEquivalentMm.toStringAsFixed(1),
                      field.effectiveCoverMm.toStringAsFixed(1),
                      field.fireMinimumMm.toStringAsFixed(0),
                    ],
                  ),
                  style: Type.caption(p).copyWith(
                    color: closesWithPlaster ? p.warning : p.textSecondary,
                  ),
                ),
              ),
          ],
          if (failing)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                trf(
                  'Below the required {0} mm, and plaster does not close it. {0} mm is what the code '
                  'asks for; {1} mm is what you entered.',
                  [
                    field.fireMinimumMm.toStringAsFixed(0),
                    field.mm.toStringAsFixed(0),
                  ],
                ),
                style: Type.caption(p).copyWith(color: p.error),
              ),
            ),
          if (field.belowAbsoluteMinimum)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                trf('Below the {0} mm floor for bond and durability.', [
                  field.absoluteMinimumMm.toStringAsFixed(0),
                ]),
                style: Type.caption(p).copyWith(color: p.error),
              ),
            ),
        ],
      ),
    );
  }
}

class _NumberField extends StatefulWidget {
  const _NumberField({
    required this.value,
    required this.onChanged,
    required this.tone,
    required this.width,
  });
  final double value;
  final ValueChanged<double> onChanged;
  final Color tone;
  final double width;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value.toStringAsFixed(0),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return SizedBox(
      width: widget.width,
      child: TextField(
        controller: _c,
        keyboardType: const TextInputType.numberWithOptions(decimal: false),
        textAlign: TextAlign.right,
        style: Type.value(p).copyWith(color: widget.tone),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: Space.sm,
          ),
          suffixText: 'mm',
          suffixStyle: Type.unit(p),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.control),
            borderSide: BorderSide(
              color: widget.tone == p.textPrimary ? p.border : widget.tone,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.control),
            borderSide: BorderSide(
              color: widget.tone == p.textPrimary ? p.brand : widget.tone,
              width: 1.5,
            ),
          ),
        ),
        onChanged: (t) {
          final v = parseNumber(t);
          if (v != null) widget.onChanged(v);
        },
      ),
    );
  }
}

class _GeometryCard extends StatelessWidget {
  const _GeometryCard({required this.covers, required this.onChanged});
  final CoverInputs covers;
  final ValueChanged<CoverInputs> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return AstructCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AstructSectionLabel(
            text: tr('What the tables also require'),
            trailing: sym(
              '${covers.fireHours.toStringAsFixed(covers.fireHours == covers.fireHours.roundToDouble() ? 0 : 1)} h',
            ),
          ),
          const SizedBox(height: Space.sm),
          _line(
            p,
            tr('Beam continuity'),
            tr(covers.beamContinuous ? 'continuous' : 'simply supported'),
            trf('width at least {0} mm', [
              covers.beamMinimumWidthMm.toStringAsFixed(0),
            ]),
          ),
          _line(
            p,
            tr('Beam width'),
            trf('{0} mm', [covers.beamWidthMm.toStringAsFixed(0)]),
            tr('the beam\'s own width, read from the frame'),
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Expanded(
                child: Text(tr('Column aggregate'), style: Type.caption(p)),
              ),
              _Choice<AggregateType>(
                value: covers.aggregate,
                options: AggregateType.values,
                label: (a) => tr(a.label),
                onChanged: (a) => onChanged(covers.withGeometry(aggregate: a)),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('Maximum aggregate size'),
                  style: Type.caption(p),
                ),
              ),
              _Choice<double>(
                value: covers.aggregateSizeMm,
                options: const [10.0, 14.0, 20.0, 25.0],
                label: (v) => '${v.toStringAsFixed(0)} mm',
                onChanged: (v) =>
                    onChanged(covers.withGeometry(aggregateSizeMm: v)),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('Column least dimension'),
                  style: Type.caption(p),
                ),
              ),
              _NumberField(
                value: covers.columnLeastDimensionMm,
                onChanged: (v) =>
                    onChanged(covers.withGeometry(columnLeastDimensionMm: v)),
                tone: covers.columnDimensionOk ? p.textPrimary : p.error,
                width: 92,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              trf('{0} aggregate asks for at least {1} mm at 2 h', [
                tr(covers.aggregate.label),
                covers.columnMinimumLeastDimensionMm.toStringAsFixed(0),
              ]),
              style: Type.caption(p).copyWith(
                color: covers.columnDimensionOk ? p.textSecondary : p.error,
              ),
            ),
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Expanded(
                child: Text(tr('Slab thickness'), style: Type.caption(p)),
              ),
              _NumberField(
                value: covers.slabThicknessMm,
                onChanged: (v) =>
                    onChanged(covers.withGeometry(slabThicknessMm: v)),
                tone: covers.slabThicknessOk ? p.textPrimary : p.error,
                width: 92,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              covers.slabMinimumThicknessMm <= 0
                  ? trf('No {0} thickness row is transcribed for this period', [
                      arName('جدول\u00A0٢-٢٥'),
                    ])
                  : trf('{0} mm is the least thickness at {1} h ({2})', [
                      covers.slabMinimumThicknessMm.toStringAsFixed(0),
                      covers.fireHours.toStringAsFixed(
                        covers.fireHours == covers.fireHours.roundToDouble()
                            ? 0
                            : 1,
                      ),
                      arName('جدول\u00A0٢-٢٥'),
                    ]),
              style: Type.caption(p).copyWith(
                color: covers.slabThicknessOk ? p.textSecondary : p.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Both halves are Flexible: with the label in an Expanded and the value
  // unconstrained, a long value took the whole row and the label was squeezed
  // to one character per line - «Beam width» printed as a column of letters at
  // 360 dp. Each side now wraps instead of starving the other.
  Widget _line(Palette p, String label, String value, String note) => Padding(
    padding: const EdgeInsets.only(bottom: Space.xs),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(flex: 2, child: Text(label, style: Type.caption(p))),
        const SizedBox(width: Space.xs),
        Flexible(
          flex: 5,
          child: Text(
            '$value  ·  $note',
            style: Type.caption(p).copyWith(color: p.textPrimary),
          ),
        ),
      ],
    ),
  );
}

/// A compact choice row: the current option, tapped to cycle. It uses no icon
/// font, so it renders the same everywhere, and it reads as text rather than as
/// a control the app has not built.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.value,
    required this.options,
    required this.label,
    required this.onChanged,
  });
  final T? value;
  final List<T> options;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return GestureDetector(
      onTap: () {
        // Nothing chosen yet: the first tap picks the first option rather than
        // stepping to the second, so an empty field is one tap from a value.
        final i = value == null ? -1 : options.indexOf(value as T);
        onChanged(options[(i + 1) % options.length]);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.control),
          border: Border.all(color: p.border),
          color: p.surfaceAlt,
        ),
        child: Text(
          value == null ? '—' : label(value as T),
          style: Type.caption(p).copyWith(color: p.textPrimary),
        ),
      ),
    );
  }
}
