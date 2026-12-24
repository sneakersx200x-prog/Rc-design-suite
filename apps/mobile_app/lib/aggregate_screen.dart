// The aggregate screen: the size the user types, the type he picks from the
// three the fire tables separate, and every limit the print puts on the size.
//
// The code has no list of nominal sizes, so this screen does not offer one. It
// opens on the size his workbook carries (20 mm) and says beside the field that
// the value is his, not a grade the code prints. Everything the engine returns
// is shown with the clause and the page it came from.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'aggregate_engine.dart';
import 'aggregate_iso.dart';
import 'app_state.dart';
import 'cover_inputs.dart' show AggregateType, CoverInputs;
import 'design/element_status.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';

class AggregateScreen extends StatefulWidget {
  const AggregateScreen({super.key});

  @override
  State<AggregateScreen> createState() => _AggregateScreenState();
}

class _AggregateScreenState extends State<AggregateScreen> {
  late double _size;
  late AggregateType _kind;
  late MarketAggregate _market;
  late bool _kindConfirmed;
  late bool _sizeConfirmed;
  late AggregateMember _member;
  late bool _prestressed;
  late bool _bundle;
  late double _formwork;
  late double _slabT;
  late double _clear;
  late double _bar;
  late int _exposure;
  late double _fcu;
  late double _fireHours;
  late ExposureCondition _condition;
  late bool _conditionTouched;

  @override
  void initState() {
    super.initState();
    final a = AppState.instance;
    // No default. 20 mm is the commonest nominal size in reinforced concrete,
    // which is exactly why it looked harmless: it is a value the project does
    // not hold, and the spacing check of cl 7-3-3-1 read it as one.
    _size = a.number('aggregate', 'nominalMaxMm', 0);
    _kind = _kindFrom(a.text('aggregate', 'kind', 'carbonate'));
    _market = _marketFrom(a.text('aggregate', 'market', 'crushedStone'));
    _kindConfirmed = a.text('aggregate', 'kindConfirmed', 'false') == 'true';
    _sizeConfirmed = a.text('aggregate', 'sizeConfirmed', 'false') == 'true';
    _member = _memberFrom(a.text('aggregate', 'member', 'beam'));
    _prestressed = a.text('aggregate', 'prestressed', 'false') == 'true';
    _bundle = a.text('aggregate', 'bundle', 'false') == 'true';
    _formwork = a.number('aggregate', 'formwork', 0);
    _slabT = a.number('aggregate', 'slabThickness', 0);
    _clear = a.number('aggregate', 'clearSpacing', 0);
    _bar = a.number('aggregate', 'largestBar', 0);
    _exposure = a
        .number('model', 'exposureClass', 2)
        .round()
        .clamp(1, 4)
        .toInt();
    // The project's one grade, under the key every other screen reads it by:
    // module 'slab', key 'fcu'. This screen read and wrote 'model'/'fcu', so a
    // grade entered here left every other screen reporting f_cu as not entered,
    // and the app believed the empty one.
    _fcu = a.number('slab', 'fcu', 30);
    // The fire period is the project's, not the screen's: the column's least
    // dimension is read off جدول ٢-٢٨ for that period, and a screen that asked
    // the table for two hours while the project says three was answering a
    // question nobody asked.
    _fireHours = a.number('cover', 'fireHours', 2);
    final savedCondition = ExposureCondition.byId(
      a.text('aggregate', 'exposureCondition', ''),
    );
    _condition = savedCondition ?? kDefaultExposureCondition;
    _conditionTouched = savedCondition != null;
  }

  static AggregateType _kindFrom(String s) => switch (s) {
    'siliceous' => AggregateType.siliceous,
    'mediumWeight' => AggregateType.mediumWeight,
    _ => AggregateType.carbonate,
  };

  static MarketAggregate _marketFrom(String s) => switch (s) {
    'gravel' => MarketAggregate.gravel,
    'manufactured' => MarketAggregate.manufactured,
    _ => MarketAggregate.crushedStone,
  };

  static AggregateMember _memberFrom(String s) => switch (s) {
    'slab' => AggregateMember.slab,
    'column' => AggregateMember.column,
    'footing' => AggregateMember.footing,
    'pileCap' => AggregateMember.pileCap,
    'wall' => AggregateMember.wall,
    _ => AggregateMember.beam,
  };

  AggregateResult get _result => computeAggregate(
    AggregateInputs(
      nominalMaxMm: _size,
      kind: _kind,
      member: _member,
      prestressed: _prestressed,
      smallestFormworkMm: _formwork,
      slabThicknessMm: _slabT,
      clearSpacingMm: _clear,
      largestBarMm: _bar,
      bundle: _bundle,
    ),
  );

  void _save(String key, Object value) =>
      AppState.instance.touch('aggregate', key, value);

  static Color _stateColor(CheckState s, SheetPalette p) => switch (s) {
    CheckState.pass => p.pass,
    CheckState.fail => p.fail,
    CheckState.review => p.review,
  };

  /// The screen's state, in the words every other screen uses.
  ///
  /// A refusal comes first here and not the missing input: the app's precedence
  /// (an invalid input outranks everything) exists for a screen whose numbers
  /// all hang on the missing input. On this screen each limit is computed on its
  /// own, so a size over the 38 mm cap is a refusal the engineer has to read
  /// even while another field is still empty — burying it under «مدخلات ناقصة»
  /// would let a failing size pass as an unfinished form.
  static ElementStatus _statusOf(AggregateResult r) {
    if (r.state == CheckState.fail) return ElementStatus.fail;
    if (r.missingInputChecks.isNotEmpty) return ElementStatus.invalid;
    if (r.unimplementedChecks.isNotEmpty || r.fire.state == CheckState.review) {
      return ElementStatus.partial;
    }
    return ElementStatus.working;
  }

  /// The field a check is waiting for, in the words its own label uses. The
  /// check's title is the clause's sentence ('خُمس أصغر بُعد في الشدة'); the
  /// reader looking for the box to fill wants the box's name.
  static String _fieldOf(AggregateCheck c) => switch (c.id) {
    'formwork' => 'أصغر بُعد في الشدة',
    'slab' => 'سمك البلاطة',
    'clear' => 'المسافة الصافية',
    'spacing' => 'أكبر قطر سيخ',
    _ => c.title,
  };

  /// What the state means here, naming the checks that produced it: a word is
  /// not information, and «مدخلات ناقصة» alone does not say which field.
  static String _stateLine(AggregateResult r) {
    if (r.state == CheckState.fail) {
      return 'المقاس مش هيتصب بالشبكة اللي تحته: ${r.failures.map((c) => c.title).join('، ')}';
    }
    if (r.missingInputChecks.isNotEmpty) {
      return 'مش محسوب لحد ما تدخل: ${r.missingInputChecks.map(_fieldOf).join('، ')}';
    }
    final notBuilt = r.unimplementedChecks.map((c) => c.title).toList();
    if (r.fire.state == CheckState.review) notBuilt.add(r.fire.table);
    if (notBuilt.isNotEmpty) {
      return 'مش منفّذ في البرنامج: ${notBuilt.join('، ')} — البند مش مقروء، فمفيش حكم';
    }
    return 'المقاس داخل تحت كل الحدود';
  }

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    final r = _result;
    return Scaffold(
      backgroundColor: p.ground,
      appBar: AppBar(
        backgroundColor: p.groundTop,
        foregroundColor: p.ink,
        elevation: 0,
        title: Text(
          'الركام',
          style: MTypeSheet.of(context).screen.copyWith(color: p.ink),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          MSpace.lg,
          MSpace.md,
          MSpace.lg,
          MSpace.xxl,
        ),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StateChip(status: _statusOf(r), sizeMm: r.nominalMaxMm),
              const SizedBox(width: MSpace.sm),
              Expanded(
                child: Text(
                  _stateLine(r),
                  style: MTypeSheet.of(context).item.copyWith(color: p.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: MSpace.lg),
          const SectionLabel('المقاس الاعتباري الأكبر (D)'),
          _NumField(
            key: const ValueKey('size'),
            label: 'المقاس الاعتباري (مم)',
            value: _size,
            source: _sizeConfirmed
                ? 'مدخل منك. بند 7-3-3-1 بيدخل بالمقاس الاعتباري مش بالأقصى'
                : 'مش مدخل — فحص المسافة في بند 7-3-3-1 متوقف عليه، ومفيش مقاس افتراضي',
            onChanged: (v) {
              setState(() {
                _size = v;
                _sizeConfirmed = true;
              });
              _save('nominalMaxMm', v);
              _save('sizeConfirmed', 'true');
            },
          ),
          Padding(
            padding: const EdgeInsets.only(top: MSpace.sm),
            child: Text(
              'المقاس الأقصى = المقاس الاعتباري + مقاس المنخل اللي بعده. المسافة الصافية في بند '
              '7-3-3-1 بتتحسب بالاعتباري، وحد ٣٨ مم مطبوع على «المقاس الحبيبي الأكبر». البرنامج '
              'بياخد الرقم اللي بتدخله اعتباريًا: لو حطيت الأقصى، المسافة بتطلع أكبر من اللازم '
              '(في اتجاه الأمان) مش أصغر.',
              style: MTypeSheet.of(context).meta
                  .copyWith(color: p.muted, height: 1.5),
            ),
          ),
          const SizedBox(height: MSpace.md),
          const SectionLabel('النوع العملي — اللي بتشتريه'),
          Wrap(
            spacing: MSpace.sm,
            runSpacing: MSpace.sm,
            children: [
              for (final m in MarketAggregate.values)
                _Chip(
                  text: m.labelAr,
                  selected: m == _market,
                  onTap: () {
                    setState(() {
                      _market = m;
                      _kind = m.suggested;
                      _kindConfirmed = false;
                    });
                    _save('market', m.name);
                    _save('kind', _kind.name);
                    _save('kindConfirmed', 'false');
                  },
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: MSpace.sm),
            child: Text(
              '${_market.labelAr}: ${_market.noteAr}. '
              'الاسم العملي هو اللي بتطلبه من المحجر، ومش بيغذّي أي جدول حريق — اللي '
              'بيغذّي الحريق هو نوع الكود اللي تحت لما تأكده.',
              style: MTypeSheet.of(context).meta
                  .copyWith(color: p.muted, height: 1.5),
            ),
          ),
          const SizedBox(height: MSpace.lg),
          const SectionLabel('نوع الكود — اللي بيغذّي جداول الحريق'),
          if (!_kindConfirmed)
            Padding(
              padding: const EdgeInsets.only(bottom: MSpace.sm),
              child: Text(
                'الاقتراح الحالي: ${_kind.labelAr}. اضغط على النوع اللي تأكده من تقرير المحجر.',
                style: MTypeSheet.of(context).meta
                    .copyWith(color: p.review, height: 1.5),
              ),
            ),
          for (final k in AggregateType.values) ...[
            _KindCard(
              kind: k,
              selected: k == _kind,
              isDefault: k == _kind && !_kindConfirmed,
              sizeMm: _size,
              fire: fireEffectOf(k, _member),
              onTap: () {
                setState(() {
                  _kind = k;
                  _kindConfirmed = true;
                });
                _save('kind', k.name);
                _save('kindConfirmed', 'true');
              },
            ),
            const SizedBox(height: MSpace.sm),
          ],
          const SizedBox(height: MSpace.sm),
          const SectionLabel('العنصر'),
          Wrap(
            spacing: MSpace.sm,
            runSpacing: MSpace.sm,
            children: [
              for (final m in AggregateMember.values)
                _Chip(
                  text: m.labelAr,
                  selected: m == _member,
                  onTap: () {
                    setState(() => _member = m);
                    _save('member', m.name);
                  },
                ),
            ],
          ),
          const SizedBox(height: MSpace.lg),
          const SectionLabel('الحدود اللي بتتحسب'),
          _NumField(
            key: const ValueKey('formwork'),
            label: 'أصغر بُعد في الشدة (مم)',
            value: _formwork,
            source: 'خُمسه هو الحد المطبوع',
            onChanged: (v) {
              setState(() => _formwork = v);
              _save('formwork', v);
            },
          ),
          if (_member == AggregateMember.slab)
            _NumField(
              key: const ValueKey('slabThickness'),
              label: 'سمك البلاطة (مم)',
              value: _slabT,
              source: 'ثُلثه هو الحد المطبوع',
              onChanged: (v) {
                setState(() => _slabT = v);
                _save('slabThickness', v);
              },
            ),
          _NumField(
            key: const ValueKey('clearSpacing'),
            label: 'المسافة الصافية بين الأسياخ (مم)',
            value: _clear,
            source: 'من تصميم التسليح — ثلاث أرباعها هو الحد المطبوع',
            onChanged: (v) {
              setState(() => _clear = v);
              _save('clearSpacing', v);
            },
          ),
          _NumField(
            key: const ValueKey('largestBar'),
            label: 'أكبر قطر سيخ (مم)',
            value: _bar,
            source: 'بند 7-3-3-1: المسافة لا تقل عن مرة ونصف المقاس ولا عن قطر السيخ',
            onChanged: (v) {
              setState(() => _bar = v);
              _save('largestBar', v);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _prestressed,
            title: Text(
              'خرسانة سابقة الإجهاد',
              style: MTypeSheet.of(context).item.copyWith(color: p.ink),
            ),
            subtitle: Text(
              'الحد الأقصى ينزل من ٣٨ لـ ٢٥ مم',
              style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
            ),
            onChanged: (v) {
              setState(() => _prestressed = v);
              _save('prestressed', '$v');
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _bundle,
            title: Text(
              'أسياخ في حزمة',
              style: MTypeSheet.of(context).item.copyWith(color: p.ink),
            ),
            subtitle: Text(
              'حد الحزمة (a في شكل ٧-٢-ب) مش مقروء — الحكم يبقى مراجعة',
              style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
            ),
            onChanged: (v) {
              setState(() => _bundle = v);
              _save('bundle', '$v');
            },
          ),
          const SizedBox(height: MSpace.lg),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const ValueKey('open-iso-picker'),
              icon: const Icon(Icons.view_in_ar_outlined, size: 18),
              label: const Text('شوف الحبيبة جنب مكعب ٢٠ مم'),
              onPressed: () async {
                final chosen = await showAggregateIsoSheet(context);
                if (chosen == null || !mounted) return;
                setState(() {
                  _size = chosen;
                  _sizeConfirmed = true;
                  _market = _marketFrom(
                    AppState.instance.text(
                      'aggregate',
                      'market',
                      'crushedStone',
                    ),
                  );
                });
              },
            ),
          ),
          const SizedBox(height: MSpace.lg),
          const SectionLabel('ظروف التعرض — جدول ٢-٢١'),
          Text(
            'الغطاء البيئي من ${ExposureCondition.table} (${ExposureCondition.page}): '
            'الشرط اللي العنصر شايفه هو اللي بيطلّعه.',
            style: MTypeSheet.of(context).meta
                .copyWith(color: p.muted, height: 1.5),
          ),
          const SizedBox(height: MSpace.sm),
          Wrap(
            spacing: MSpace.sm,
            runSpacing: MSpace.sm,
            children: [
              for (final c in ExposureCondition.all)
                _Chip(
                  key: ValueKey('exposure-${c.id}'),
                  text:
                      '${c.labelAr} · ${c.coverMm.toStringAsFixed(0)} مم'
                      '${c == kDefaultExposureCondition && !_conditionTouched ? ' · افتراضي' : ''}',
                  selected: c.id == _condition.id,
                  onTap: () {
                    setState(() {
                      _condition = c;
                      _conditionTouched = true;
                    });
                    AppState.instance.touch(
                      'aggregate',
                      'exposureCondition',
                      c.id,
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: MSpace.xs),
          Text(
            _condition.descriptionAr,
            style: MTypeSheet.of(context).meta
                .copyWith(color: p.inkSoft, height: 1.5),
          ),
          const SizedBox(height: MSpace.lg),
          const SectionLabel('الحد الأدنى للتماسك — جدول ٤-١٣'),
          Text(
            'ده حد أدنى للتماسك، مش اختيار: قسم التعرض من جدول ٤-١١ والغطاء من '
            'جدول ٤-١٣ (ص.٤-٧٢) بيدي ٢٠/٢٠ · ٢٠/٢٥ · ٢٥/٣٠ · ٣٥/٤٠ حسب fcu. '
            'الغطاء = الأكبر بين الحريق والبيئي والتماسك وأكبر قطر سيخ.',
            style: MTypeSheet.of(context).meta
                .copyWith(color: p.muted, height: 1.5),
          ),
          const SizedBox(height: MSpace.sm),
          Wrap(
            spacing: MSpace.sm,
            children: [
              for (var e = 1; e <= 4; e++)
                _Chip(
                  text: 'قسم ${'٠١٢٣٤'[e]}',
                  selected: e == _exposure,
                  onTap: () {
                    setState(() => _exposure = e);
                    AppState.instance.touch('model', 'exposureClass', e);
                  },
                ),
            ],
          ),
          const SizedBox(height: MSpace.sm),
          _NumField(
            key: const ValueKey('fcu'),
            label: 'fcu (N/mm²)',
            value: _fcu,
            source: 'مدخل المشروع — بيفرّق في الغطاء عند ٢٥',
            onChanged: (v) {
              setState(() => _fcu = v);
              AppState.instance.touch('slab', 'fcu', v);
            },
          ),
          Builder(
            builder: (context) {
              final cover = codeCover(
                exposure: _exposure,
                fcu: _fcu,
                largestBarMm: _bar,
              );
              // Fire, corrosion and the bar: the code takes the greatest of them,
              // never their sum, and the aggregate does not enter the cover at all.
              final covers = const CoverInputs();
              final fireMm = switch (_member) {
                AggregateMember.slab => covers.slab.fireMinimumMm,
                AggregateMember.beam => covers.beam.fireMinimumMm,
                AggregateMember.column => covers.column.fireMinimumMm,
                _ => 0.0,
              };
              final governing = coverGoverns(
                fireMm: fireMm,
                durabilityMm: _condition.coverMm,
                absoluteMinMm: cover.tableMm,
                largestBarMm: _bar,
              );
              return Container(
                padding: const EdgeInsets.all(MSpace.md),
                decoration: BoxDecoration(
                  color: p.fill.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(MRadius.sm),
                  border: Border.all(color: p.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'الغطاء المطلوب',
                            style: MTypeSheet.of(context).item
                                .copyWith(color: p.ink),
                          ),
                        ),
                        Text(
                          '${governing.requiredMm.toStringAsFixed(0)} مم',
                          style: MTypeSheet.of(context).value
                              .copyWith(color: p.brand),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      governing.line,
                      style: MTypeSheet.of(context).item
                          .copyWith(color: p.inkSoft, height: 1.4),
                    ),
                    Text(
                      cover.note,
                      style: MTypeSheet.of(context).meta
                          .copyWith(color: p.muted, height: 1.4),
                    ),
                    if (r.fire.state == CheckState.review)
                      Text(
                        'الحريق لسه مراجعة (${r.fire.table}) — '
                        '${governing.requiredMm.toStringAsFixed(0)} مم ده حد أدنى، '
                        'وممكن يطلع أعلى لما الجدول يتقرأ',
                        style: MTypeSheet.of(context).meta.copyWith(
                          color: _stateColor(CheckState.review, p),
                          height: 1.4,
                        ),
                      ),
                    Text(
                      '${CoverRequirement.clause} — ${CoverRequirement.page}',
                      style: MTypeSheet.of(context).meta
                          .copyWith(color: p.muted),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: MSpace.lg),
          const SectionLabel('النتيجة، حد حد'),
          for (final c in r.checks) ...[
            _CheckRow(check: c, color: _stateColor(c.state, p), p: p),
            const SizedBox(height: MSpace.sm),
          ],
          const SizedBox(height: MSpace.sm),
          _FireCard(fire: r.fire, p: p),
          if (_member == AggregateMember.column) ...[
            const SizedBox(height: MSpace.sm),
            Builder(
              builder: (context) {
                final dim = columnDimensionCheck(
                  leastMm: _formwork,
                  kind: _kind,
                  fireHours: _fireHours,
                );
                return Container(
                  padding: const EdgeInsets.all(MSpace.md),
                  decoration: BoxDecoration(
                    color: p.fill.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(MRadius.sm),
                    border: Border.all(
                      color: dim.leastMm <= 0
                          ? p.hairline
                          : dim.pass
                          ? p.pass
                          : p.fail,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'أقل بُعد للعمود',
                        style: MTypeSheet.of(context).item
                            .copyWith(color: p.ink),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dim.leastMm <= 0
                            ? 'أدخل أصغر بُعد للعمود في خانة الشدة فوق، والحد بيتحسب'
                            : dim.line,
                        style: MTypeSheet.of(context).meta
                            .copyWith(color: p.inkSoft, height: 1.4),
                      ),
                      Text(
                        '${ColumnDimensionCheck.table} عند '
                        '${'٠١٢٣٤٥٦٧٨٩'[_fireHours.round().clamp(0, 9)]} ساعة — '
                        '${ColumnDimensionCheck.page}',
                        style: MTypeSheet.of(context).meta
                            .copyWith(color: p.muted),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: MSpace.lg),
          Container(
            padding: const EdgeInsets.all(MSpace.md),
            decoration: BoxDecoration(
              color: p.fill.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(MRadius.md),
              border: Border.all(color: p.hairline),
            ),
            child: Text(
              'الكود المصري ٢٠٣ مفيش فيه قايمة مقاسات اسمية للركام: بند الركام بيحوّل التدرج '
              'للمواصفة م.ق.م ١١٠٩، والجداول ٢-١ لـ ٢-٤-ب خواص ميكانيكية وكيميائية. فالمقاس هنا '
              'مدخل منك، والبرنامج بيفرض الحدود المطبوعة بس: ٣٨ مم مسلحة، ٢٥ مم سابقة الإجهاد، '
              '١/٥ الشدة، ١/٣ سمك البلاطة، ٣/٤ المسافة الصافية.',
              style: MTypeSheet.of(context).item
                  .copyWith(color: p.inkSoft, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

/// The state word, in the app's palette and its own words: «شغال» · «راسب» ·
/// «مدخلات ناقصة» · «جزئي». It replaces a chip that read the Arabic sentence
/// looking for the English word REVIEW, found none, and printed OPEN on every
/// state — a passing size and a refused one both opened as "not started".
class _StateChip extends StatelessWidget {
  const _StateChip({required this.status, required this.sizeMm});

  final ElementStatus status;
  final double sizeMm;

  @override
  Widget build(BuildContext context) {
    // «مدخلات ناقصة» is amber here, not the fail red it carries elsewhere in
    // the app: on this screen the red is already saying «راسب» one row below,
    // and two different states in one colour is the defect this chip exists to
    // fix. A missing input is a question; a refused size is a finding.
    final c = status == ElementStatus.invalid
        ? SheetPalette.of(context).review
        : status.colour(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MSpace.md,
        vertical: MSpace.xs,
      ),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(MRadius.sm),
        border: Border.all(color: c.withValues(alpha: 0.40)),
      ),
      child: Text(
        '${status.ar} · ${sizeMm.toStringAsFixed(0)} مم',
        style: MTypeSheet.of(context).item
            .copyWith(color: c, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _KindCard extends StatelessWidget {
  const _KindCard({
    required this.kind,
    required this.selected,
    required this.isDefault,
    required this.sizeMm,
    required this.fire,
    required this.onTap,
  });

  final AggregateType kind;
  final bool selected;

  /// True where this is the type the app opened on and the engineer has not
  /// confirmed it: the screen says «افتراضي» rather than passing it off as a
  /// choice he made.
  final bool isDefault;
  final double sizeMm;
  final AggregateFireEffect fire;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SheetPalette.of(context);
    final shape = grainShapeOf(kind);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(MSpace.md),
        decoration: BoxDecoration(
          color: p.fill.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(MRadius.md),
          border: Border.all(
            color: selected ? p.brand : p.hairline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              height: 72,
              child: CustomPaint(
                painter: GrainPainter(kind: kind, nominalMaxMm: sizeMm),
              ),
            ),
            const SizedBox(width: MSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isDefault ? '${kind.labelAr} (افتراضي)' : kind.labelAr,
                    style: MTypeSheet.of(context).item.copyWith(color: p.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    shape.noteAr,
                    style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fire.columnMinLeastDimensionMm > 0
                        ? '${fire.table} ${fire.page}: أقل بُعد للعمود '
                              '${fire.columnMinLeastDimensionMm.toStringAsFixed(0)} مم'
                        : '${fire.table} ${fire.page}',
                    style: MTypeSheet.of(context).meta
                        .copyWith(color: p.inkSoft),
                  ),
                ],
              ),
            ),
            if (selected) Icon(Icons.check_circle, color: p.brand, size: 20),
          ],
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check, required this.color, required this.p});

  final AggregateCheck check;
  final Color color;
  final SheetPalette p;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MSpace.md),
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(MRadius.sm),
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  check.title,
                  style: MTypeSheet.of(context).item.copyWith(color: p.ink),
                ),
              ),
              // The limit is a length: without its unit the 38.0 beside a
              // 20 mm size reads as a ratio.
              Text(
                check.limitMm == null
                    ? '—'
                    : '${check.limitMm!.toStringAsFixed(1)} مم',
                style: MTypeSheet.of(context).value.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            check.reason,
            style: MTypeSheet.of(context).item
                .copyWith(color: p.inkSoft, height: 1.5),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                check.stateWordAr,
                style: MTypeSheet.of(context).meta
                    .copyWith(color: color, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: MSpace.xs),
              Expanded(
                child: Text(
                  '· ${check.clause} — ${check.page}',
                  style: MTypeSheet.of(context).meta.copyWith(color: p.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FireCard extends StatelessWidget {
  const _FireCard({required this.fire, required this.p});

  final AggregateFireEffect fire;
  final SheetPalette p;

  @override
  Widget build(BuildContext context) {
    final color = switch (fire.state) {
      CheckState.pass => p.pass,
      CheckState.fail => p.fail,
      CheckState.review => p.review,
    };
    return Container(
      padding: const EdgeInsets.all(MSpace.md),
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(MRadius.sm),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'مقاومة الحريق',
            style: MTypeSheet.of(context).item.copyWith(color: p.ink),
          ),
          const SizedBox(height: 4),
          Text(
            fire.text,
            style: MTypeSheet.of(context).item
                .copyWith(color: p.inkSoft, height: 1.5),
          ),
          const SizedBox(height: 4),
          Text(
            '${fire.table} — ${fire.page}',
            style: MTypeSheet.of(context).meta.copyWith(color: color),
          ),
        ],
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
        padding: const EdgeInsets.symmetric(
          horizontal: MSpace.md,
          vertical: MSpace.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? p.brand : p.fill.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(MSpace.xl),
          border: Border.all(color: selected ? p.brand : p.hairline),
        ),
        // A chip is a label, and a label longer than the phone has to wrap
        // inside it. Left to itself the chip takes its text's full width and
        // the screen clips the end: at 1.5 text the exposure row read
        // «رطوبة معتدلة · ٣٥ مم · ٢٠» with the rest off the edge.
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth:
                MediaQuery.sizeOf(context).width -
                2 * MSpace.lg -
                2 * MSpace.md,
          ),
          child: Text(
            text,
            softWrap: true,
            style: MTypeSheet.of(context).item.copyWith(
              color: selected ? Colors.white : p.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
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
    text: widget.value == 0 ? '' : _fmt(widget.value),
  );

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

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
                // An empty box with nothing in it reads as a box that failed to
                // draw. The dash says the field is waiting for a number, which
                // is what the engine means by zero here.
                hintText: '—',
                hintStyle: MTypeSheet.of(context).value
                    .copyWith(color: p.mutedDeep),
                fillColor: p.fill.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(MRadius.sm),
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

/// The heap of grains at the nominal size, in a shallow isometric view. The
/// shape is the type's: sharp and angular for a crushed carbonate, rounded for a
/// siliceous gravel or a porous medium-weight grain.
class GrainPainter extends CustomPainter {
  GrainPainter({required this.kind, required this.nominalMaxMm});

  final AggregateType kind;
  final double nominalMaxMm;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = grainShapeOf(kind);
    final sizeMm = nominalMaxMm <= 0 ? 20.0 : nominalMaxMm;
    final side = grainBedSideMm(nominalMaxMm: sizeMm);
    final grains = grainBed(kind, nominalMaxMm: sizeMm);
    final scale = math.min(size.width, size.height) / (side * 1.25);
    final fill = Paint()..color = Color(shape.colorValue);
    final edge = Paint()
      ..color = Color(shape.colorValue).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    grains.sort((a, b) => a.yMm.compareTo(b.yMm));
    for (final g in grains) {
      final cx = size.width / 2 + (g.xMm - side / 2) * scale;
      final cy =
          size.height / 2 +
          (g.yMm - side / 2) * scale * 0.55 -
          g.zMm * scale * 0.4;
      final r = g.sizeMm * scale / 2;
      if (r <= 0.2) continue;
      final path = Path();
      const n = 8;
      for (var i = 0; i < n; i++) {
        final a = (i / n) * 2 * math.pi + g.rotationDeg * math.pi / 180;
        // A convex outline: the radii only ever shrink, so an angular grain
        // reads as a broken face and not as a star.
        const profile = [0.0, 0.62, 0.18, 0.90, 0.10, 0.70, 0.30, 0.50];
        final wobble = 1 - shape.angularity * 0.30 * profile[i];
        final px = cx + math.cos(a) * r * wobble;
        final py = cy + math.sin(a) * r * wobble * 0.75;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, edge);
    }
  }

  @override
  bool shouldRepaint(covariant GrainPainter old) =>
      old.kind != kind || old.nominalMaxMm != nominalMaxMm;
}
