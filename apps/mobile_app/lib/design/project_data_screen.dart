// Every number the project holds, on one sheet, each line a door to the screen
// that owns it.
//
// He asked for this screen in his own words: one place that shows the project's
// data - the dimensions, the storeys, the levels, the materials, the cover, the
// loads, the soil and the seismic - every element with its inputs, and every
// line leading to the screen that edits it. So this screen computes nothing and
// designs nothing. It reads what the project holds and says where it came from.
//
// The one rule that shapes the whole file: an empty field stays empty. A project
// that has not entered a live load has not entered zero - the app's own opening
// value is not his number, and a sheet that prints 0 tells him a number was
// chosen when nobody chose it. So every line is read through Project.has(), and
// a value the project does not hold prints «ناقص» in the muted ink, with the
// door still open: the missing line is the one he most needs to reach.
//
// The look is his design, not a new one: the same card the dashboard uses
// (surface fill, one hairline border, 14 px radius, a soft shadow on paper),
// the same label-and-value row, the same section label above a block of values,
// and the same type scale. The hexes come from lib/design/tokens.dart, which is
// where his mockup's palette was ported to; nothing here carries a colour of its
// own.

import 'package:material_ui/material_ui.dart';

import '../app_route.dart';
import '../app_state.dart';
import '../building_screen.dart';
import '../climate_screen.dart';
import '../geotech_screen.dart';
import '../inputs_screen.dart';
import '../levels_screen.dart';
import '../loads_screen.dart';
import '../l10n.dart';
import '../plan_screen.dart';
import '../seismic_screen.dart';
import '../wind_screen.dart';
import 'sheet_scaffold.dart';
import 'system/components.dart';
import 'project_dashboard.dart';
import 'system/tokens.dart';
import '../materials/cost_card.dart';
import '../report/project_report_button.dart';

/// One line of the sheet: a name, the value the project holds for it, and the
/// screen that owns it.
class ProjectDataLine {
  const ProjectDataLine(
    this.label,
    this.value, {
    this.unit,
    this.missing = false,
    this.target,
  });

  /// The name in the reader's language, already translated.
  final String label;

  /// The value as it will be printed. A missing value prints the word for
  /// missing, never a zero.
  final String value;

  final String? unit;

  /// True when the project holds no value for this line.
  final bool missing;

  /// The screen that edits it. Null only for a line nothing can edit.
  final WidgetBuilder? target;
}

/// A titled block of lines.
class ProjectDataSection {
  const ProjectDataSection(this.title, this.lines, {this.trailing, this.note});

  final String title;
  final List<ProjectDataLine> lines;
  final String? trailing;
  final String? note;
}

/// Reads the project and lays out every number it holds.
///
/// Kept as a function rather than inline in build() so a test can ask what the
/// sheet will say without pumping a widget, and so the same reading can feed a
/// PDF page later without a second copy of these rules.
List<ProjectDataSection> projectDataSections() {
  final a = AppState.instance;
  final p = a.project;

  double? number(String module, String key) {
    if (p == null || !p.has(module, key)) return null;
    final v = p.value<num>(module, key);
    return v?.toDouble();
  }

  String? text(String module, String key) {
    if (p == null || !p.has(module, key)) return null;
    final v = p.value<Object>(module, key);
    if (v == null) return null;
    final s = '$v'.trim();
    return s.isEmpty ? null : s;
  }

  List<double> spans(String key) {
    if (p == null || !p.has('model', key)) return const [];
    return p.numbers('model', key, const []);
  }

  ProjectDataLine line(
    String en,
    String? value, {
    String? unit,
    WidgetBuilder? target,
    String? shown,
  }) => ProjectDataLine(
    tr(en),
    value ?? shown ?? tr('missing'),
    unit: value == null ? null : unit,
    missing: value == null,
    target: target,
  );

  ProjectDataLine mm(String en, double? v, WidgetBuilder? target) =>
      line(en, v == null ? null : _mm(v), unit: 'mm', target: target);

  ProjectDataLine m(String en, double? v, WidgetBuilder? target) =>
      line(en, v == null ? null : _m(v), unit: 'm', target: target);

  ProjectDataLine plain(String en, double? v, WidgetBuilder? target) =>
      line(en, v == null ? null : _num(v), target: target);

  final xSpans = spans('xSpans');
  final ySpans = spans('ySpans');
  final floors = number('model', 'floors');

  final sections = <ProjectDataSection>[
    ProjectDataSection(tr('THE BUILDING'), [
      line(
        'Spans in X',
        xSpans.isEmpty ? null : xSpans.map(_m).join(' · '),
        unit: 'm',
        target: (_) => const BuildingScreen(),
      ),
      line(
        'Spans in Y',
        ySpans.isEmpty ? null : ySpans.map(_m).join(' · '),
        unit: 'm',
        target: (_) => const BuildingScreen(),
      ),
      line(
        'Storeys',
        floors == null ? null : _num(floors),
        target: (_) => const BuildingScreen(),
      ),
      m(
        'Storey height',
        number('model', 'storeyHeightM'),
        (_) => const BuildingScreen(),
      ),
      mm(
        'Column side',
        number('model', 'columnSideM') == null
            ? null
            : number('model', 'columnSideM')! * 1000,
        (_) => const BuildingScreen(),
      ),
      mm(
        'Beam width',
        number('model', 'beamWidthM') == null
            ? null
            : number('model', 'beamWidthM')! * 1000,
        (_) => const BuildingScreen(),
      ),
      mm(
        'Slab thickness',
        number('model', 'slabThicknessM') == null
            ? null
            : number('model', 'slabThicknessM')! * 1000,
        (_) => const BuildingScreen(),
      ),
      line(
        'The plan',
        null,
        shown: tr('drawn on the grid'),
        target: (_) => const PlanScreen(),
      ),
    ], trailing: tr('the building the modules design')),

    ProjectDataSection(tr('LEVELS'), [
      line(
        'Benchmark',
        text('levels', 'bmLabel'),
        target: (_) => const LevelsScreen(),
      ),
      m(
        'Benchmark level',
        number('levels', 'bmLevel'),
        (_) => const LevelsScreen(),
      ),
      m(
        'Backsight',
        number('levels', 'backsight'),
        (_) => const LevelsScreen(),
      ),
      m(
        'Founding depth',
        number('levels', 'foundingDepth'),
        (_) => const LevelsScreen(),
      ),
      m(
        'Ground slope in X',
        number('levels', 'slopeX'),
        (_) => const LevelsScreen(),
      ),
      m(
        'Ground slope in Y',
        number('levels', 'slopeY'),
        (_) => const LevelsScreen(),
      ),
    ]),

    ProjectDataSection(tr('MATERIALS AND COVER'), [
      plain(
        'Concrete f_cu',
        number('slab', 'fcu'),
        (_) => const InputsScreen(),
      ),
      plain('Steel f_y', number('slab', 'fy'), (_) => const InputsScreen()),
      mm('Slab cover', number('cover', 'slab'), (_) => const InputsScreen()),
      mm('Beam cover', number('cover', 'beam'), (_) => const InputsScreen()),
      mm(
        'Column cover',
        number('cover', 'column'),
        (_) => const InputsScreen(),
      ),
      mm(
        'Footing cover',
        number('cover', 'footing'),
        (_) => const InputsScreen(),
      ),
      line(
        'Fire period',
        number('cover', 'fireHours') == null
            ? null
            : _num(number('cover', 'fireHours')!),
        unit: 'h',
        target: (_) => const InputsScreen(),
      ),
      line(
        'Exposure class',
        text('cover', 'exposure'),
        target: (_) => const InputsScreen(),
      ),
      line(
        'Aggregate',
        text('cover', 'aggregate'),
        target: (_) => const InputsScreen(),
      ),
      mm(
        'Nominal maximum size',
        number('cover', 'aggregateSize'),
        (_) => const InputsScreen(),
      ),
    ], trailing: tr('the project’s own')),

    ProjectDataSection(tr('LOADS'), [
      plain(
        'Floor live load',
        number('loads', 'live'),
        (_) => const LoadsScreen(),
      ),
      plain(
        'Roof live load',
        number('loads', 'roofLive'),
        (_) => const LoadsScreen(),
      ),
      plain(
        'Finishes',
        number('loads', 'finishes'),
        (_) => const LoadsScreen(),
      ),
      plain('Plaster', number('loads', 'plaster'), (_) => const LoadsScreen()),
      plain(
        'Partitions',
        number('loads', 'partitions'),
        (_) => const LoadsScreen(),
      ),
      plain('Extra dead', number('loads', 'extra'), (_) => const LoadsScreen()),
      plain(
        'Roof finishes',
        number('loads', 'roofFinishes'),
        (_) => const LoadsScreen(),
      ),
      plain(
        'Concrete unit weight',
        number('loads', 'gConc'),
        (_) => const LoadsScreen(),
      ),
      m(
        'Slab thickness on the loads page',
        number('loads', 'tSlab'),
        (_) => const LoadsScreen(),
      ),
    ]),

    ProjectDataSection(tr('THE PLACE'), [
      line(
        'The governorate',
        null,
        shown: tr('from the place screen'),
        target: (_) => const ClimateScreen(),
      ),
      line(
        'Wind',
        null,
        shown: tr('V, q, the pressure'),
        target: (_) => const WindScreen(),
      ),
      line(
        'Seismic',
        null,
        shown: tr('zone to the base shear'),
        target: (_) => const SeismicScreen(),
      ),
    ]),

    ProjectDataSection(tr('THE SOIL'), [
      line(
        'The ground',
        text('geotech', 'state'),
        target: (_) => const GeotechScreen(),
      ),
      line(
        'Foundations on piles',
        AppState.instance.foundationOnPiles ? tr('yes') : tr('no'),
        target: (_) => const GeotechScreen(),
      ),
    ]),
  ];
  return sections;
}

String _num(double v) {
  if (v == v.roundToDouble()) return v.toStringAsFixed(0);
  return v
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

String _mm(double mm) => _num(mm);
String _m(double m) => m.toStringAsFixed(2);

/// The sheet.
class ProjectDataScreen extends StatelessWidget {
  const ProjectDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.valueRevision,
      builder: (context, _, _) {
        final sections = projectDataSections();
        final missing = [
          for (final s in sections)
            for (final l in s.lines)
              if (l.missing) l.label,
        ];
        return SheetScaffold(
          currentDestination: 'project-data',
          title: tr('Project data'),
          subtitle: tr('PROJECT DATA / EVERY NUMBER THE PROJECT HOLDS'),
          tabs: const [],
          tabIndex: 0,
          onTab: (_) {},
          children: [
            ProjectDashboard(facts: DashboardFacts.of()),
            const SizedBox(height: Space.lg),
            _Header(
              name: AppState.instance.project?.name ?? tr('no project open'),
              missing: missing.length,
              total: sections.fold<int>(0, (n, s) => n + s.lines.length),
            ),
            const SizedBox(height: Space.md),
            const ProjectReportButton(),
            const SizedBox(height: Space.md),
            const MaterialCostCard(),
            const SizedBox(height: Space.md),
            for (final s in sections) ...[
              _Section(section: s),
              const SizedBox(height: Space.md),
            ],
            const SizedBox(height: Space.sm),
            Text(
              tr(
                'Every line above is read from the project, not typed here: a value with a door '
                'opens the screen that owns it, and an empty line says it is missing rather than '
                'printing a zero nobody entered.',
              ),
              style: Type.caption(p),
            ),
          ],
        );
      },
    );
  }
}

/// The project's own header: what it is called, when it last changed, and how
/// much of it is still empty. The count is the only number on this sheet that
/// the sheet itself computes, and it is a count of lines, not of anything
/// engineering.
class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.missing,
    required this.total,
  });

  final String name;
  final int missing;
  final int total;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final modified = AppState.instance.project?.modified;
    return AstructCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: Type.title(p)),
          const SizedBox(height: Space.xs),
          Text(
            modified == null
                ? tr('not saved yet')
                : trf('last changed {0}', [_stamp(modified)]),
            style: Type.caption(p),
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              AstructStatusChip(
                word: missing == 0
                    ? tr('COMPLETE')
                    : trf('{0} MISSING', [_num(missing.toDouble())]),
                tone: missing == 0 ? p.success : p.warning,
              ),
              const SizedBox(width: Space.sm),
              Text(
                trf('{0} of {1} lines have a value', [
                  _num((total - missing).toDouble()),
                  _num(total.toDouble()),
                ]),
                style: Type.caption(p),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _stamp(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  // A date written as 2026-12-25 inside an Arabic line comes out as
  // 25-12-2026, because the hyphens are neutral and the run reverses with the
  // paragraph. He would read a wrong date on his own project. The day, the
  // month and the year in that order with the month spelled out cannot reverse
  // into another date, so the line is written the way Arabic writes a date.
  const months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  final time = '${two(d.hour)}:${two(d.minute)}';
  if (!isArabic) {
    return '${d.year}-${two(d.month)}-${two(d.day)} $time';
  }
  // The digits stay the sheet's own, the way every value on it is printed: one
  // screen with two kinds of digit in it reads as two screens. It is the month
  // spelled out that keeps the date from reversing, not the shape of the digit.
  return '${d.day} ${months[d.month - 1]} ${d.year}، $time';
}

/// One block: its label, then a card of lines.
class _Section extends StatelessWidget {
  const _Section({required this.section});

  final ProjectDataSection section;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AstructSectionLabel(text: section.title, trailing: section.trailing),
        const SizedBox(height: Space.sm),
        AstructCard(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < section.lines.length; i++) ...[
                _LineTile(
                  line: section.lines[i],
                  last: i == section.lines.length - 1,
                ),
                if (i != section.lines.length - 1)
                  Divider(height: 1, color: p.border),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A line, and the door on it.
class _LineTile extends StatelessWidget {
  const _LineTile({required this.line, required this.last});

  final ProjectDataLine line;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm + 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              line.label,
              style: Type.body(p).copyWith(color: p.textSecondary),
            ),
          ),
          const SizedBox(width: Space.sm),
          Flexible(
            child: Text(
              line.value,
              textAlign: TextAlign.end,
              style: line.missing
                  ? Type.value(p).copyWith(color: p.textSecondary)
                  : Type.value(p),
            ),
          ),
          if (line.unit != null) ...[
            const SizedBox(width: Space.xs),
            Text(line.unit!, style: Type.unit(p)),
          ],
          if (line.target != null) ...[
            const SizedBox(width: Space.xs),
            Icon(Icons.chevron_right, size: 16, color: p.textSecondary),
          ],
        ],
      ),
    );
    if (line.target == null) return body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(appRoute(line.target!)),
      child: body,
    );
  }
}
