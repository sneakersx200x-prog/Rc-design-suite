import 'package:material_ui/material_ui.dart';

import 'cover_inputs.dart';
import 'design/system/components.dart';
import 'design/system/tokens.dart';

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
  late CoverInputs covers = widget.initial ?? const CoverInputs();

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        title: const Text('Inputs'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          MonshaSectionLabel(
            text: 'Concrete cover',
            trailing: 'fire period ${covers.fireHours.toStringAsFixed(covers.fireHours == covers.fireHours.roundToDouble() ? 0 : 1)} h',
          ),
          const SizedBox(height: Space.md),
          _PeriodCard(covers: covers, onChanged: (c) => setState(() => covers = c)),
          const SizedBox(height: Space.md),
          _DurabilityCard(covers: covers, onChanged: (c) => setState(() => covers = c)),
          const SizedBox(height: Space.md),
          for (final f in covers.fields) ...[
            _CoverCard(
              field: f,
              covers: covers,
              onCover: (v) => setState(() => covers = covers.withValue(f.key, v)),
              onPlaster: (v) => setState(() => covers = covers.withPlaster(f.key, v, covers.fields
                          .firstWhere((x) => x.key == f.key)
                          .plasterType ==
                      PlasterType.none
                  ? PlasterType.cementMortar
                  : covers.fields.firstWhere((x) => x.key == f.key).plasterType)),
              onPlasterType: (t) => setState(() => covers = covers.withPlaster(
                  f.key, covers.fields.firstWhere((x) => x.key == f.key).plasterMm, t)),
            ),
            const SizedBox(height: Space.md),
          ],
          const SizedBox(height: Space.sm),
          _GeometryCard(covers: covers, onChanged: (c) => setState(() => covers = c)),
          const SizedBox(height: Space.md),
          Text(
            'Your number stays your number. Under each field is the cover the code asks for at '
            '${covers.fireHours.toStringAsFixed(covers.fireHours == covers.fireHours.roundToDouble() ? 0 : 1)} hours, from the table named beside it, measured '
            'to the outside of the links. A plaster layer counts as additional equivalent cover at 0.6 of its '
            'thickness for cement mortar, capped at 25 mm for lightweight insulating plaster, which is the '
            'note on p 2-41 to 2-42. The app never raises a cover for you: a check that would only pass at a '
            'higher cover is reported, not repaired.',
            style: Type.caption(p),
          ),
          const SizedBox(height: Space.lg),
          MonshaCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              MonshaSectionLabel(text: 'Fire verdict', trailing: 'per element'),
              const SizedBox(height: Space.sm),
              for (final f in covers.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.xs),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 3, right: Space.sm),
                      child: Icon(
                        !f.fireApplies
                            ? Icons.remove_circle_outline
                            : (f.meetsOnPlainCover
                                ? Icons.check_circle_outline
                                : (f.meetsWithPlaster ? Icons.info_outline : Icons.error_outline)),
                        size: 14,
                        color: !f.fireApplies
                            ? p.textSecondary
                            : (f.meetsOnPlainCover
                                ? p.success
                                : (f.meetsWithPlaster ? p.warning : p.error)),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        covers.verdictLine(f),
                        style: Type.caption(p).copyWith(
                            color: f.belowFireMinimum
                                ? p.error
                                : (f.meetsWithPlaster ? p.warning : p.textPrimary)),
                      ),
                    ),
                  ]),
                ),
            ]),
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
    return MonshaCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: MonshaSectionLabel(text: 'Fire period', trailing: 'hours')),
          _Choice<double>(
            value: covers.fireHours,
            options: periods,
            label: (h) => h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1),
            onChanged: (h) => onChanged(covers.withFireHours(h)),
          ),
        ]),
        const SizedBox(height: Space.sm),
        Row(children: [
          Expanded(child: Text('Prestressed member', style: Type.caption(p))),
          _Choice<bool>(
            value: covers.prestressed,
            options: const [false, true],
            label: (v) => v ? 'yes' : 'no',
            onChanged: (v) => onChanged(CoverInputs(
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
            )),
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            covers.prestressed
                ? 'Prestressed members have their own rows, the lower block of \u2068جدول\u00A0٢-٢٥\u2069 and '
                    '\u2068جدول\u00A0٢-٧\u2069. Neither is transcribed, so a prestressed member claims no fire '
                    'verdict here rather than borrowing the reinforced rows'
                : 'A slab needs 100 mm of thickness up to 2 h and 150 mm at 3 and 4 h '
                    '(\u2068جدول\u00A0٢-٢٥\u2069). A period with no transcribed cover row claims no value',
            style: Type.caption(p).copyWith(color: p.textSecondary),
          ),
        ),
      ]),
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
    return MonshaCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
              child: MonshaSectionLabel(text: 'Durability', trailing: 'tables 2-1 to 2-3')),
          _Choice<ExposureClass>(
            value: covers.exposure,
            options: ExposureClass.values,
            label: (e) => e.label,
            onChanged: (e) => onChanged(covers.withDurability(e, covers.durabilityCoverMm)),
          ),
        ]),
        const SizedBox(height: Space.sm),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Durability cover', style: Type.caption(p)),
              Text('${covers.exposure.label}: ${covers.exposure.printedRange}',
                  style: Type.caption(p).copyWith(fontSize: 9.5)),
            ]),
          ),
          _NumberField(
            value: covers.durabilityCoverMm,
            onChanged: (v) => onChanged(covers.withDurability(covers.exposure, v)),
            tone: unset ? p.warning : p.textPrimary,
            width: 92,
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            unset
                ? 'Not set. The tables print a range, so the value is the one you read off them; until then '
                    'no durability verdict is claimed and the fire value is the only requirement shown'
                : 'The requirement is the greater of this and the fire value. '
                    '${covers.durabilityLine(covers.column)}',
            style: Type.caption(p).copyWith(color: unset ? p.warning : p.textSecondary),
          ),
        ),
      ]),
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
    final tone = failing ? p.error : (closesWithPlaster ? p.warning : p.textPrimary);
    return MonshaCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(field.label, style: Type.body(p)),
              Text('his entry, ${field.sourceCell}',
                  style: Type.caption(p).copyWith(fontSize: 9.5)),
            ]),
          ),
          _NumberField(
            value: field.mm,
            onChanged: onCover,
            tone: tone,
            width: 92,
          ),
        ]),
        const SizedBox(height: Space.xs + 2),
        Text(
          field.fireApplies
              ? 'Code requires ${field.fireMinimumMm.toStringAsFixed(0)} mm at '
                  '${covers.fireHours.toStringAsFixed(covers.fireHours == covers.fireHours.roundToDouble() ? 0 : 1)} h  ·  ${field.table}'
              : 'No fire requirement applies  ·  ${field.table}',
          style: Type.caption(p).copyWith(color: failing ? p.error : p.textSecondary),
        ),
        if (field.tableName.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            // The table's name on its own line: inside a Latin sentence the
            // Arabic name breaks at its own hyphen, and it has to stay whole.
            child: Text(field.tableName,
                textDirection: TextDirection.rtl,
                style: Type.caption(p).copyWith(color: p.textSecondary)),
          ),
        if (field.fireApplies) ...[
          const SizedBox(height: Space.sm),
          Row(children: [
            Expanded(child: Text('Plaster', style: Type.caption(p))),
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
              label: (t) => t.label,
              onChanged: onPlasterType,
            ),
          ]),
          if (field.plasterEquivalentMm > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Plaster adds ${field.plasterEquivalentMm.toStringAsFixed(1)} mm equivalent, so '
                '${field.effectiveCoverMm.toStringAsFixed(1)} mm against the '
                '${field.fireMinimumMm.toStringAsFixed(0)} mm required',
                style: Type.caption(p).copyWith(color: closesWithPlaster ? p.warning : p.textSecondary),
              ),
            ),
        ],
        if (failing)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              'Below the required ${field.fireMinimumMm.toStringAsFixed(0)} mm, and plaster does not close it. '
              '${field.fireMinimumMm.toStringAsFixed(0)} mm is what the code asks for; '
              '${field.mm.toStringAsFixed(0)} mm is what you entered.',
              style: Type.caption(p).copyWith(color: p.error),
            ),
          ),
        if (field.belowAbsoluteMinimum)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              'Below the ${field.absoluteMinimumMm.toStringAsFixed(0)} mm floor for bond and durability.',
              style: Type.caption(p).copyWith(color: p.error),
            ),
          ),
      ]),
    );
  }
}

class _NumberField extends StatefulWidget {
  const _NumberField({required this.value, required this.onChanged, required this.tone, required this.width});
  final double value;
  final ValueChanged<double> onChanged;
  final Color tone;
  final double width;

  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final TextEditingController _c = TextEditingController(text: widget.value.toStringAsFixed(0));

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
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.sm),
          suffixText: 'mm',
          suffixStyle: Type.unit(p),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.control),
            borderSide: BorderSide(color: widget.tone == p.textPrimary ? p.border : widget.tone),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.control),
            borderSide: BorderSide(color: widget.tone == p.textPrimary ? p.brand : widget.tone, width: 1.5),
          ),
        ),
        onChanged: (t) {
          final v = double.tryParse(t.trim());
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
    return MonshaCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MonshaSectionLabel(
            text: 'What the tables also require',
            trailing: '${covers.fireHours.toStringAsFixed(covers.fireHours == covers.fireHours.roundToDouble() ? 0 : 1)} h'),
        const SizedBox(height: Space.sm),
        _line(p, 'Beam continuity', covers.beamContinuous ? 'continuous' : 'simply supported',
            'width at least ${covers.beamMinimumWidthMm.toStringAsFixed(0)} mm'),
        Row(children: [
          Expanded(child: Text('Beam width', style: Type.caption(p))),
          _NumberField(
            value: covers.beamWidthMm,
            onChanged: (v) => onChanged(covers.withGeometry(beamWidthMm: v)),
            tone: covers.beamWidthOk ? p.textPrimary : p.error,
            width: 92,
          ),
        ]),
        const SizedBox(height: Space.sm),
        Row(children: [
          Expanded(child: Text('Column aggregate', style: Type.caption(p))),
          _Choice<AggregateType>(
            value: covers.aggregate,
            options: AggregateType.values,
            label: (a) => a.label,
            onChanged: (a) => onChanged(covers.withGeometry(aggregate: a)),
          ),
        ]),
        Row(children: [
          Expanded(
              child: Text('Column least dimension', style: Type.caption(p))),
          _NumberField(
            value: covers.columnLeastDimensionMm,
            onChanged: (v) => onChanged(covers.withGeometry(columnLeastDimensionMm: v)),
            tone: covers.columnDimensionOk ? p.textPrimary : p.error,
            width: 92,
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            '${covers.aggregate.label} aggregate asks for at least '
            '${covers.columnMinimumLeastDimensionMm.toStringAsFixed(0)} mm at 2 h',
            style: Type.caption(p).copyWith(color: covers.columnDimensionOk ? p.textSecondary : p.error),
          ),
        ),
        const SizedBox(height: Space.sm),
        Row(children: [
          Expanded(child: Text('Slab thickness', style: Type.caption(p))),
          _NumberField(
            value: covers.slabThicknessMm,
            onChanged: (v) => onChanged(covers.withGeometry(slabThicknessMm: v)),
            tone: covers.slabThicknessOk ? p.textPrimary : p.error,
            width: 92,
          ),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
              covers.slabMinimumThicknessMm <= 0
                  ? 'No \u2068جدول\u00A0٢-٢٥\u2069 thickness row is transcribed for this period'
                  : '${covers.slabMinimumThicknessMm.toStringAsFixed(0)} mm is the least thickness at '
                      '${covers.fireHours.toStringAsFixed(covers.fireHours == covers.fireHours.roundToDouble() ? 0 : 1)} h '
                      '(\u2068جدول\u00A0٢-٢٥\u2069)',
              style: Type.caption(p).copyWith(color: covers.slabThicknessOk ? p.textSecondary : p.error)),
        ),
      ]),
    );
  }

  Widget _line(Palette p, String label, String value, String note) => Padding(
        padding: const EdgeInsets.only(bottom: Space.xs),
        child: Row(children: [
          Expanded(child: Text(label, style: Type.caption(p))),
          Text('$value  ·  $note', style: Type.caption(p).copyWith(color: p.textPrimary)),
        ]),
      );
}


/// A compact choice row: the current option, tapped to cycle. It uses no icon
/// font, so it renders the same everywhere, and it reads as text rather than as
/// a control the app has not built.
class _Choice<T> extends StatelessWidget {
  const _Choice({required this.value, required this.options, required this.label, required this.onChanged});
  final T value;
  final List<T> options;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return GestureDetector(
      onTap: () {
        final i = options.indexOf(value);
        onChanged(options[(i + 1) % options.length]);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.control),
          border: Border.all(color: p.border),
          color: p.surfaceAlt,
        ),
        child: Text(label(value), style: Type.caption(p).copyWith(color: p.textPrimary)),
      ),
    );
  }
}
