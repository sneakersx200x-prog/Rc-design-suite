import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../bar_schedules_screen.dart' show elementsFromProject;
import '../footing_engine.dart';
import '../l10n.dart';
import '../materials/project_materials.dart';
import '../project_store.dart';
import 'dashboard_palette.dart';
import 'element_status.dart';
import 'home_project_plan.dart';
import 'material_tokens.dart';
import 'sheet_scaffold.dart';
import 'system/tokens.dart' show Space;
import 'tokens.dart';

/// One figure on the dashboard: the number the engines computed, or the input
/// that is missing. A card never prints a zero nobody computed.
class DashboardFigure {
  const DashboardFigure({
    required this.name,
    required this.unit,
    required this.value,
    required this.source,
    this.missing,
    this.parts = const [],
  });

  final String name, unit;

  /// Null when the project holds no design behind it yet.
  final double? value;

  /// What computed it, in the reader's words: the sheet row or the engine.
  final String source;

  /// The input the number is waiting for, when there is no number.
  final String? missing;

  final List<double> parts;
}

/// The dashboard's own reading of the open project.
///
/// Every number here is an engine call on the project: the footings design for
/// the concrete, the bar schedules for the steel, and the material takeoff for
/// the cement, sand, gravel and bricks. Nothing is typed and nothing is a
/// sample: a project with no design behind a figure leaves it null and the card
/// says which input it is waiting for.
class DashboardFacts {
  const DashboardFacts({
    required this.project,
    required this.figures,
    required this.checks,
    required this.floors,
    required this.widthM,
    required this.depthM,
    required this.planAreaM2,
    required this.slabThicknessMm,
    required this.columnSideMm,
  });

  final Project? project;
  final List<DashboardFigure> figures;
  final List<DashboardCheck> checks;
  final int floors;
  final double widthM, depthM, planAreaM2;
  final double slabThicknessMm, columnSideMm;

  static DashboardFacts of() {
    final state = AppState.instance;
    final project = state.project;
    final model = state.model;
    final width = model.widthM, depth = model.depthM;
    final area = model.planAreaM2;

    final footings = footingsForModel(
      model,
      config: footingsConfigFromAppState(),
    ).results;
    final concrete = footings.isEmpty
        ? null
        : footings.fold<double>(0, (a, r) => a + r.concreteM3);

    final schedules = project == null ? const [] : elementsFromProject();
    final scheduledKg = schedules.fold<double>(
      0,
      (a, e) => a + e.totalKg * e.elements,
    );
    // A project with rows but no designed bar carries no steel: that is a
    // missing design, not a quantity of zero.
    final steelKg = scheduledKg > 0 ? scheduledKg : null;

    final beamLength =
        (model.ySpans.length + 1) * width + (model.xSpans.length + 1) * depth;
    final soffit =
        2 *
        (model.beamDepthM - model.slabThicknessM) *
        beamLength *
        model.floors;
    final materials = projectMaterialsFor(
      project: project,
      rcConcreteM3: concrete ?? 0,
      pileCapM3: 0,
      perimeterM: 2 * (width + depth),
      planAreaM2: area,
      floors: model.floors,
      beamSoffitAreaM2: soffit,
    );
    final takeoff = materials.takeoff;

    String? noConcrete = concrete == null
        ? tr('No footing has been designed yet')
        : materials.missingReason == null
        ? null
        : tr(materials.missingReason!);
    String? noSteel = steelKg == null
        ? tr('No bar schedule has been built yet')
        : null;
    String? noMaterials = takeoff == null
        ? (materials.missingReason == null
              ? tr('the material takeoff did not run')
              : tr(materials.missingReason!))
        : null;

    return DashboardFacts(
      project: project,
      floors: model.floors,
      widthM: width,
      depthM: depth,
      planAreaM2: area,
      slabThicknessMm: model.slabThicknessM * 1000,
      columnSideMm: model.columnSideM * 1000,
      figures: [
        DashboardFigure(
          name: 'RC concrete',
          unit: 'm³',
          value: concrete,
          source: tr('footing design, this project'),
          missing: noConcrete,
        ),
        DashboardFigure(
          name: 'Reinforcing steel',
          unit: 't',
          value: steelKg == null ? null : steelKg / 1000,
          source: tr('bar schedules, this project'),
          missing: noSteel,
        ),
        DashboardFigure(
          name: 'Cement',
          unit: tr('bags'),
          value: takeoff?.cementBags,
          source: tr('material takeoff'),
          missing: noMaterials,
        ),
        DashboardFigure(
          name: 'Sand',
          unit: 'm³',
          value: takeoff?.sandTotalM3,
          source: tr('material takeoff'),
          missing: noMaterials,
        ),
        DashboardFigure(
          name: 'Gravel / dolomite',
          unit: 'm³',
          value: takeoff?.gravelM3,
          source: tr('material takeoff'),
          missing: noMaterials,
        ),
        DashboardFigure(
          name: 'Bricks',
          unit: tr('pcs'),
          value: takeoff?.bricksTotal,
          source: tr('material takeoff'),
          missing: noMaterials,
        ),
      ],
      checks: [
        for (final r in footings)
          DashboardCheck(
            name: '${tr('Footing')} ${r.code}',
            detail:
                '${r.puKN.toStringAsFixed(0)} kN / ${(r.sizeBM * r.sizeLM).toStringAsFixed(2)} m²',
            value: r.utilisation,
            limit: 1.0,
          ),
      ],
    );
  }

  /// The figures the material cards read, in the deck's own order.
  List<(MaterialFigure, DashboardFigure)> get materialOrder => [
    for (final name in const [
      'RC concrete',
      'Reinforcing steel',
      'Cement',
      'Sand',
      'Gravel / dolomite',
      'Bricks',
    ])
      (
        MaterialFigure.values.firstWhere((f) => f.name == name),
        figures.firstWhere((f) => f.name == name),
      ),
  ];
}

enum MaterialFigure {
  concrete('RC concrete', DeckLight.blue),
  steel('Reinforcing steel', DeckLight.violet),
  cement('Cement', DeckLight.amber),
  sand('Sand', DeckLight.orange),
  gravel('Gravel / dolomite', DeckLight.teal),
  bricks('Bricks', DeckLight.rose);

  const MaterialFigure(this.name, this.ink);
  final String name;
  final Color ink;
}

/// One row of the design checks: the number the engine printed, the limit it is
/// measured against, and the state that follows from them.
class DashboardCheck {
  const DashboardCheck({
    required this.name,
    required this.detail,
    required this.value,
    required this.limit,
  });

  final String name, detail;
  final double value, limit;

  /// 1.00 is the limit itself.
  double get utilisation => limit == 0 ? 0 : value / limit;

  ElementStatus get state => utilisation > 1.0
      ? ElementStatus.fail
      : utilisation > 0.95
      ? ElementStatus.review
      : ElementStatus.working;
}

/// The dashboard that sits at the head of the project data sheet.
class ProjectDashboard extends StatelessWidget {
  const ProjectDashboard({super.key, required this.facts});

  final DashboardFacts facts;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Headline(facts: facts),
        const SizedBox(height: Space.md),
        for (final (material, figure) in facts.materialOrder) ...[
          MaterialCard(
            name: tr(figure.name),
            colour: material.ink,
            icon: Icons.square_outlined,
            value: figure.value,
            unit: figure.unit,
            note: figure.value == null
                ? (figure.missing == null
                      ? tr('not computed')
                      : '${tr('not computed')} · ${figure.missing!}')
                : figure.source,
          ),
          const SizedBox(height: Space.sm),
        ],
        const SizedBox(height: Space.sm),
        _PlanCard(facts: facts),
        const SizedBox(height: Space.md),
        _ChecksCard(checks: facts.checks),
        const SizedBox(height: Space.sm),
        Text(
          tr(
            'Every figure above is computed from this project: the footings design, the bar schedules and the material takeoff. '
            'A card with no number names the input it is waiting for.',
          ),
          style: TextStyle(fontSize: 11, height: 1.4, color: p.muted),
        ),
      ],
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.facts});
  final DashboardFacts facts;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fails = facts.checks
        .where((c) => c.state == ElementStatus.fail)
        .length;
    final reviews = facts.checks
        .where((c) => c.state == ElementStatus.review)
        .length;
    return Row(
      children: [
        Expanded(
          child: Text(
            facts.project?.name ?? tr('no project open'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
        ),
        if (fails > 0)
          StateChip(word: 'FAIL · $fails', color: p.fail)
        else if (reviews > 0)
          StateChip(word: 'REVIEW · $reviews', color: p.review)
        else if (facts.checks.isEmpty)
          StateChip(word: tr('NOT COMPUTED'), color: p.muted)
        else
          StateChip(word: 'OK', color: p.pass),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.facts});
  final DashboardFacts facts;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final project = facts.project;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Structural plan'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${facts.floors} ${tr('storeys')} · '
            '${facts.widthM.toStringAsFixed(1)} × ${facts.depthM.toStringAsFixed(1)} m · '
            '${facts.planAreaM2.toStringAsFixed(1)} m² · ${tr('slab')} '
            '${facts.slabThicknessMm.toStringAsFixed(0)} mm · ${tr('column')} '
            '${facts.columnSideMm.toStringAsFixed(0)} mm',
            style: TextStyle(fontSize: 11, color: p.muted),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 190,
            child: project == null
                ? Center(
                    child: Text(
                      tr('No saved plan'),
                      style: TextStyle(fontSize: 11, color: p.muted),
                    ),
                  )
                : HomeProjectPlan(project: project),
          ),
        ],
      ),
    );
  }
}

class _ChecksCard extends StatelessWidget {
  const _ChecksCard({required this.checks});
  final List<DashboardCheck> checks;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Design checks'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (checks.isEmpty)
            Text(
              tr('not computed'),
              style: TextStyle(fontSize: 12, color: p.muted),
            )
          else
            for (final c in checks) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      c.name,
                      style: TextStyle(fontSize: 12.5, color: p.ink),
                    ),
                  ),
                  Text(
                    c.utilisation.toStringAsFixed(2),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StateChip(word: c.state.en, color: c.state.colour(context)),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 2, bottom: 6),
                child: Text(
                  c.detail,
                  style: TextStyle(fontSize: 10.5, color: p.muted),
                ),
              ),
            ],
        ],
      ),
    );
  }
}
