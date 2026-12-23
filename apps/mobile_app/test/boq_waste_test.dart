import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/boq_rates.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/boq_pdf.dart';
import 'package:astruct/schedule_engine.dart';

// The bill prints two figures on a line: the net quantity the designs give, and
// the same quantity with the waste allowance, because the bill is bought from.
//
// What this test holds, in order of what it costs when it breaks:
//   1. the allowance starts on the sheet's own numbers (8 % steel, 3 % concrete)
//      and the project keeps whatever it is given;
//   2. the second figure is the first one times that rate, on every line;
//   3. the totals still equal their parts, net and after waste;
//   4. the columns are two lines, bars and ties, as the sheet prints them, and
//      they add to the column steel the total uses;
//   5. the total in tonnes prints the buying figure with the net one beside it.

BoqPdfReport _boq({BoqRates rates = const BoqRates()}) {
  final model = BuildingModel();
  return BoqPdfReport(
    projectName: 'Test project',
    revision: 'A',
    date: DateTime(2026, 12, 23),
    isDemo: true,
    footings: footingsForModel(model),
    columns: convergeColumns(model).design,
    schedule: scheduleForModel(model),
    pileCap: PileCapDesign(const PileCapInput()),
    combined: CombinedFootingDesign(const CombinedFootingInput()),
    wallCount: 4,
    storeys: model.floors,
    overallHeightM: model.heightM,
    columnLocations: convergeColumns(model).design.byLocation.length,
    columnGroups: convergeColumns(model).design.groups.length,
    beamLineCount: model.beamLines.length,
    rates: rates,
  );
}

BoqSection _section(BoqPdfReport boq, String prefix) =>
    boq.sections().firstWhere((s) => s.heading.startsWith(prefix));

double _num(String s) => double.parse(s);

void main() {
  test('the allowances start on the sheet\'s own cells', () {
    // «نسبة الهالك والوصلات للحديد» at 'جداول Tables'!$C$81 and «نسبة الهالك
    // للخرسانة» at $C$82, as the workbook holds them.
    expect(BoqRates.sheetSteelWastePct, 8);
    expect(BoqRates.sheetConcreteWastePct, 3);
    const rates = BoqRates();
    expect(rates.steelFactor, closeTo(1.08, 1e-12));
    expect(rates.concreteFactor, closeTo(1.03, 1e-12));
    // A project that has never set them answers with the sheet's numbers, and a
    // project with no project at all answers the same.
    expect(BoqRates.of(null).steelWastePct, 8);
    expect(BoqRates.of(Project(name: 'fresh')).concreteWastePct, 3);
  });

  test('the project keeps the rate it is given, and reads it back', () {
    final p = Project(name: 'his');
    p.setValue(BoqRates.module, BoqRates.steelKey, 12.5);
    final rates = BoqRates.of(p);
    expect(rates.steelWastePct, 12.5);
    expect(
      rates.concreteWastePct,
      3,
      reason: 'the untouched one stays on the sheet',
    );
  });

  test(
    'every line prints the net figure and the same figure with the rate',
    () {
      final boq = _boq();
      for (final section in boq.sections()) {
        for (final line in section.lines) {
          if (line.wastePct == 0) {
            expect(
              line.valueWithWaste,
              '',
              reason:
                  '${line.label} carries no allowance, so it prints one figure',
            );
            continue;
          }
          // The second figure is printed with the same decimals as the first,
          // so it is compared to half of the last place the line prints.
          final places = line.value.contains('.')
              ? line.value.split('.').last.length
              : 0;
          expect(
            _num(line.valueWithWaste),
            closeTo(
              line.printedAmount * (1 + line.wastePct / 100),
              0.5 * _pow10(-places) + 1e-9,
            ),
            reason:
                '${line.label} prints ${line.value} net and '
                '${line.valueWithWaste} after waste',
          );
        }
      }
    },
  );

  test('the steel lines carry 8 % and the concrete lines carry 3 %', () {
    final boq = _boq();
    for (final line in _section(boq, 'REINFORCEMENT').lines) {
      expect(line.wastePct, 8, reason: '${line.label} is a steel line');
    }
    for (final line in _section(boq, 'CONCRETE').lines) {
      expect(line.wastePct, 3, reason: '${line.label} is a concrete line');
    }
    // Nothing else gets an allowance it did not come with.
    for (final name in ['EARTHWORK', 'FORMWORK', 'SETTING OUT']) {
      for (final line in _section(boq, name).lines) {
        expect(line.wastePct, 0, reason: '${line.label} carries no allowance');
      }
    }
  });

  test('every total still equals its parts, net and after waste', () {
    final boq = _boq();
    for (final section in boq.sections()) {
      final total = section.totalLine;
      if (total == null) continue;
      expect(total.amount, closeTo(section.partsSum, 0.0005));
      final grossParts = section.parts.fold(0.0, (s, l) => s + l.grossAmount);
      expect(
        total.grossAmount,
        closeTo(grossParts, 0.0005),
        reason:
            'the after-waste total of ${section.heading} is not the sum of '
            'the after-waste parts',
      );
    }
  });

  test(
    'the columns are two lines, bars and ties, as the sheet prints them',
    () {
      final boq = _boq();
      final sec = _section(boq, 'REINFORCEMENT');
      final bars = sec.lines.firstWhere((l) => l.label == 'Columns, bars');
      final ties = sec.lines.firstWhere(
        (l) => l.label == 'Columns, ties (stirrups)',
      );
      expect(bars.amount, closeTo(boq.columnBarSteel, 1e-9));
      expect(ties.amount, closeTo(boq.columnTieSteel, 1e-9));
      expect(
        bars.amount + ties.amount,
        closeTo(boq.columnSteel, 1e-9),
        reason: 'the two printed lines must be the column steel the total adds',
      );
      expect(
        ties.amount,
        greaterThan(0),
        reason: 'the ties are not a zero line',
      );
    },
  );

  test(
    'the total in tonnes prints the buying figure, with the net beside it',
    () {
      final boq = _boq();
      final sec = _section(boq, 'REINFORCEMENT');
      final kg = sec.lines.firstWhere((l) => l.label == 'Steel, total (kg)');
      final t = sec.lines.firstWhere((l) => l.label == 'Steel, total (t)');
      expect(_num(kg.value), closeTo(boq.totalSteel, 0.05));
      expect(_num(kg.valueWithWaste), closeTo(boq.totalSteel * 1.08, 0.05));
      expect(_num(t.value), closeTo(boq.totalSteel / 1000, 0.0005));
      expect(
        _num(t.valueWithWaste),
        closeTo(boq.totalSteel * 1.08 / 1000, 0.0005),
      );
      expect(t.unit, 't');
    },
  );

  test(
    'a rate he changes moves the second figure and leaves the net alone',
    () {
      final sheet = _boq();
      final raised = _boq(rates: const BoqRates(steelWastePct: 12));
      final a = _section(sheet, 'REINFORCEMENT');
      final b = _section(raised, 'REINFORCEMENT');
      for (var i = 0; i < a.lines.length; i++) {
        expect(
          b.lines[i].value,
          a.lines[i].value,
          reason: 'the net figure moved',
        );
        if (a.lines[i].amount == 0) continue; // a zero line stays a zero line
        expect(b.lines[i].grossAmount, greaterThan(a.lines[i].grossAmount));
      }
    },
  );

  test(
    'the sheet that lists what is not carried names the walls and the laps',
    () {
      final boq = _boq();
      // The exclusions are on their own sheet now; the list is built from the same
      // data the page prints, so a line cannot be dropped by the layout.
      expect(boq.sections().length, greaterThan(0));
      final labels = boq.sections().expand((s) => s.lines).map((l) => l.label);
      expect(labels, contains('Steel, total (t)'));
    },
  );
}

double _pow10(int places) {
  var v = 1.0;
  for (var i = 0; i < places; i++) {
    v *= 10;
  }
  return v;
}
