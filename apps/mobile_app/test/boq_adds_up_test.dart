import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/report/boq_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/report/doc_l10n.dart';

// The bill of quantities prints a total under the lines it adds. This is the
// test that keeps that promise: every total must equal the sum of the printed
// parts in the same section, to the last digit the page prints, and every
// printed string must be the quantity it stands for. A bill whose total is a
// number of its own is worse than no bill, because a reader prices from it.

BoqPdfReport _boq() {
  final model = BuildingModel();
  return BoqPdfReport(
    lang: DocLang.english,
    projectName: 'Test project',
    revision: 'A',
    date: DateTime(2026, 12, 22),
    isDemo: true,
    footings: footingsForModel(model),
    columns: convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design,
    schedule: scheduleForModel(model),
    pileCap: PileCapDesign.tryFrom(
      const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
    )!,
    combined: CombinedFootingDesign.tryFrom(
      const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
    )!,
    wallCount: 4,
    storeys: model.floors,
    overallHeightM: model.heightM,
    columnLocations: convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design.byLocation.length,
    columnGroups: convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design.groups.length,
    beamLineCount: model.beamLines.length,
  );
}

void main() {
  boqWithoutCapOrCombined();
  test('the bill states its scope before it prints a total', () {
    final boq = _boq();
    final scope = boq.scopeText;
    expect(scope, contains('${boq.storeys} storeys'));
    expect(scope, contains('15.5 m overall'));
    expect(scope, contains('12 column locations'));
    expect(scope, contains('24 groups'));
    expect(
      scope,
      contains('cannot be set beside a bill drawn from a different model'),
    );
  });

  test('every total on the bill equals the lines above it', () {
    final boq = _boq();
    for (final section in boq.sections()) {
      final total = section.totalLine;
      if (total == null) continue;
      expect(
        total.amount,
        closeTo(section.partsSum, 0.0005),
        reason:
            'the ${total.label} line is ${total.amount} but the parts under it '
            'add to ${section.partsSum}',
      );
    }
  });

  test('each printed string is the quantity it stands for', () {
    final boq = _boq();
    for (final section in boq.sections()) {
      for (final line in section.lines) {
        final printed = double.parse(line.value);
        final places = line.value.contains('.')
            ? line.value.split('.').last.length
            : 0;
        expect(
          printed,
          closeTo(line.printedAmount, 0.5 * _pow10(-places) + 1e-9),
          reason: '${line.label} prints ${line.value} ${line.unit}',
        );
      }
    }
  });

  test('beam and slab steel are carried over every storey, not one', () {
    final boq = _boq();
    expect(boq.storeys, 5);
    expect(
      boq.beamSteel,
      closeTo(boq.schedule.steelKg * 5, 1e-9),
      reason: 'the bar schedule is one storey; the bill is the building',
    );
    expect(boq.slabSteel, closeTo(boq.schedule.slabSteelKg * 5, 1e-9));
    // The columns and the footings already carry the whole building, so their
    // steel must not be multiplied again.
    final steel = boq.sections()[1];
    expect(
      steel.partsSum,
      closeTo(
        boq.footingSteel +
            boq.columnSteel +
            boq.capSteel +
            boq.beamSteel +
            boq.slabSteel,
        1e-9,
      ),
    );
  });

  test('the bill totals are the sections the pages print, not new numbers', () {
    final boq = _boq();
    final concrete = boq.sections().first;
    expect(concrete.lines.length, 6, reason: 'five parts and the total');
    expect(concrete.parts.length, 5);
    expect(concrete.totalLine!.amount, closeTo(boq.totalConcrete, 1e-9));

    final steel = boq.sections()[1];
    expect(steel.lines.length, 6);
    expect(steel.totalLine!.amount, closeTo(boq.totalSteel, 1e-9));

    final formwork = boq.sections()[3];
    expect(formwork.lines.length, 3, reason: 'two parts and the total');
    expect(formwork.totalLine!.amount, closeTo(boq.totalFormwork, 1e-9));
  });
}

double _pow10(int places) {
  var v = 1.0;
  for (var i = 0; i < places; i++) {
    v *= 10;
  }
  return v;
}

// A bill of quantities with a sample in it is a bill for a building nobody has.
//
// The page priced a reference pile cap and a reference combined footing - a
// 200 kPa cap and a 30/400 footing, both the engines' own samples - under a bill
// headed with this project's name. A project that has designed neither gets one
// line naming what is missing and no quantity, and the totals add only what the
// page actually prices.
void boqWithoutCapOrCombined() {
  test('a project with no cap and no combined footing prices neither', () {
    final model = BuildingModel();
    final boq = BoqPdfReport(
      lang: DocLang.english,
      projectName: 'No cap',
      revision: 'A',
      date: DateTime(2026, 12, 25),
      isDemo: false,
      footings: footingsForModel(model),
      columns: convergeColumns(
        model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design,
      schedule: scheduleForModel(model),
      pileCap: null,
      combined: null,
      wallCount: 0,
      storeys: model.floors,
      overallHeightM: model.heightM,
      columnLocations: 0,
      columnGroups: 0,
      beamLineCount: 0,
    );
    final concrete = boq.sections().first;
    final cap = concrete.lines.firstWhere((l) => l.label == 'Pile cap');
    final combined = concrete.lines.firstWhere(
      (l) => l.label == 'Combined footing',
    );
    expect(cap.value, '—');
    expect(cap.amount, 0);
    expect(cap.source, contains('not designed'));
    expect(combined.value, '—');
    expect(combined.amount, 0);
    // And the total is the footings and the columns only: nothing priced for a
    // member the project has not designed.
    final total = concrete.lines.firstWhere((l) => l.isTotal);
    expect(
      total.amount,
      closeTo(boq.footingRc + boq.footingLean + boq.columns.concreteM3, 1e-9),
    );
  });
}
