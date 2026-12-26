// A measurement harness, not a test of behaviour: it renders every report
// sheet the app can print and writes down where the last row of each page
// sits, so the distance to the foot of the page can be read off as a number.
//
// Run it alone:
//   flutter test test/zz_margin_sweep_test.dart

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/stairs_project.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/seismic_project.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/report_shell.dart';
import 'package:astruct/report/schedule_pdf.dart';
import 'package:astruct/report/set_for_app.dart';
import 'package:astruct/report/set_pdf.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/report/geotech_pdf.dart';
import 'package:astruct/report/doc_l10n.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';

import 'report_position.dart' show textOrigins;
import 'schedule_materials_fixture.dart' show putHisLoads;

SeismicInput _cairo() => SeismicInput(
  place: 'القاهرة',
  spectralType: SpectralType.type1,
  soil: SoilClass.c,
  importance: ImportanceGroup.iii,
  use: BuildingUse.residential,
  system: StructuralSystem.momentFrames,
  ductility: DuctilityLevel.limited,
  storeys: [
    for (var k = 0; k < 5; k++)
      const SeismicStorey(
        heightM: 3,
        deadKN: 1000,
        liveKN: 0,
        elasticDriftM: 0.0018,
      ),
  ],
  planLengthM: 20,
  planWidthM: 20,
  regularInPlan: true,
  regularInElevation: true,
  periodSource: PeriodSource.codeFormula,
  frictionCoefficient: 0.5,
  requiredOverturningFactor: 1.5,
  requiredSlidingFactor: 1.5,
);

void enterProjectValues() {
  final project = AppState.instance.startProjectIfNone('margin sweep');
  putHisLoads(project);
  project.setValue('slab', 'fcu', 30.0);
  project.setValue('slab', 'fy', 400.0);
  project.setValue('cover', 'aggregateSize', 20.0);
  AppState.instance.reseedFootingsFromChain();
  FootingsProject.shared
    ..setAllowableBearing(250)
    ..setFoundingDepth(1.5);
  FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
  FootingsProject.shared.setServiceRatio(serviceRatioFromAppState());
  AppState.instance.saveFootings();
}

class _Item {
  _Item(this.kind, this.index, this.y, this.height);
  final String kind;
  final int index;
  final double y;
  final double height;
  double get bottom => y + height;
}

class _Page {
  _Page(this.member, this.sheet, this.pageCount);
  final String member;
  final int sheet;
  final int pageCount;
  final List<_Item> items = [];
  final List<double> rowHeights = [];
  List<double> baselines = [];
  double? drawingHeight;

  double get contentHeight =>
      ReportShell.pageHeight - ReportShell.topMargin - ReportShell.bottomMargin;

  double get flowBottom {
    final flow = items.where((i) => i.kind == 'flow').toList();
    if (flow.isEmpty) return 0;
    return flow.map((i) => i.bottom).reduce((a, b) => a > b ? a : b);
  }

  double get flowTop {
    final flow = items.where((i) => i.kind == 'flow').toList();
    if (flow.isEmpty) return 0;
    return flow.map((i) => i.y).reduce((a, b) => a < b ? a : b);
  }

  int get flowCount => items.where((i) => i.kind == 'flow').length;

  /// The space left under the last row before the footer's reserve.
  double get marginReserve =>
      contentHeight - ReportShell.footerReserve - flowBottom;

  /// The space left under the last row before the page's own bottom margin.
  double get marginClip => contentHeight - flowBottom;

  /// The row pitch, from the table's own text lines: the most common gap
  /// between consecutive baselines inside the flow.
  double get pitch {
    final lo = ReportShell.pageHeight -
        ReportShell.topMargin -
        flowBottom +
        1;
    final hi = ReportShell.pageHeight - ReportShell.topMargin - flowTop - 1;
    final ys = baselines.where((y) => y >= lo && y <= hi).toList()..sort();
    if (ys.length < 3) return 12.5;
    final counts = <String, int>{};
    final values = <String, double>{};
    for (var i = 1; i < ys.length; i++) {
      final d = ys[i] - ys[i - 1];
      if (d < 5 || d > 30) continue;
      final key = (d * 2).round().toString();
      counts[key] = (counts[key] ?? 0) + 1;
      values[key] = d;
    }
    if (counts.isEmpty) return 12.5;
    final best = counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return values[best.key]!;
  }

  double get headroomRows => pitch <= 0 ? 0 : marginReserve / pitch;

  Map<String, Object?> toJson(String lang) => {
    'lang': lang,
    'member': member,
    'sheet': sheet,
    'pageCount': pageCount,
    'flowItems': flowCount,
    'flowTop': flowTop,
    'flowBottom': flowBottom,
    'flowUsed': flowBottom - flowTop,
    'pitch': pitch,
    'marginReserve': marginReserve,
    'marginClip': marginClip,
    'headroomRows': headroomRows,
    'drawingHeight': drawingHeight,
    'items': [for (final i in items) {'k': i.kind, 'i': i.index, 'y': i.y, 'h': i.height}],
    'rowHeights': [for (final h in rowHeights) double.parse(h.toStringAsFixed(2))],
  };
}

_Page? _current;

void _collect(String kind, int index, String title, int sheetNo, PdfRect box) {
  final p = _current;
  if (p == null) return;
  if (kind == 'drawing') {
    p.drawingHeight = box.height;
    return;
  }
  if (kind == 'row') {
    p.rowHeights.add(box.height);
    return;
  }
  p.items.add(_Item(kind, index, box.y, box.height));
}

Future<_Page> _readPage(
  pw.Page page,
  String member,
  int sheet,
  int pageCount,
) async {
  final doc = pw.Document();
  doc.addPage(page);
  final p = _Page(member, sheet, pageCount);
  _current = p;
  final bytes = await doc.save();
  p.baselines = textOrigins(bytes).map((o) => o.$2).toList();
  return p;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  final readings = <Map<String, Object?>>[];

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-margin');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    FootingsProject.resetShared();
    PileCapProject.resetShared();
    CombinedFootingProject.resetShared();
    StairsProject.resetShared();
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) tmp.deleteSync(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  test('every sheet, measured', () async {
    ReportFonts.preload(
      ByteData.sublistView(
        File('assets/fonts/Manrope-w400.ttf').readAsBytesSync(),
      ),
      ByteData.sublistView(
        File('assets/fonts/NotoSansArabic-Regular.ttf').readAsBytesSync(),
      ),
      ByteData.sublistView(
        File('assets/fonts/Manrope-w700.ttf').readAsBytesSync(),
      ),
    );
    final fonts = await ReportFonts.load();
    ReportShell.measure = _collect;

    enterProjectValues();
    PileCapProject.shared.update(
      PileCapProject.shared.input.copyWith(thicknessMm: 900, fcu: 30, fy: 400),
    );
    CombinedFootingProject.shared.update(
      CombinedFootingProject.shared.input.copyWith(
        qAllKnm2: 200,
        fcu: 30,
        fy: 400,
        p1Kn: 1400,
      ),
    );
    StairsProject.shared.setBase(
      StairsProject.shared.base.copyWith(fcu: 30, fy: 400, coverMm: 20),
    );
    StairsProject.shared.setBase(
      StairsProject.shared.base.copyWith(thicknessMm: 180),
    );
    AppState.instance.touch(
      kSeismicModule,
      kSeismicInputKey,
      encodeSeismicInput(_cairo()),
    );

    for (final lang in ['en', 'ar']) {
      AppState.instance.setDocumentLanguage(lang);
      final set = appSet(date: DateTime(2026, 12, 26));
      var sheet = 1;
      for (final m in set.members) {
        final build = m.page;
        if (m.absent || build == null) continue;
        final probe = pw.Document();
        final pages = build(fonts, probe, sheet, set.sheetCount);
        for (var i = 0; i < pages.length; i++) {
          final r = await _readPage(pages[i], m.title, sheet + i, pages.length);
          readings.add(r.toJson(lang));
        }
        sheet += pages.length;
      }
    }

    // The bar schedule at the most rows a page is ever given, twice: with one
    // ld line under the table (every row the same) and with one under each row
    // (the shape his own sheet prints), which is the taller of the two.
    for (final lang in ['en', 'ar']) {
      for (final varyLd in [false, true]) {
      final rows = [
        for (var i = 1; i <= SchedulePdfReport.rowsPerPage; i++)
          ScheduleRow(
            mark: 'B$i',
            member: 'Beam B$i, 2 spans',
            section: '300 x 600',
            bottomBars: '4T16',
            topBars: '2T16',
            topLayers: 1,
            stirrups: 'T8@200',
            steelKg: 120.0 + i,
            status: 'PASS',
            ldBottomMm: 600,
            ldTopMm: 600,
            availableMm: 700,
            ldCodeMm: 600,
            ldRequiredMm: varyLd ? 600.0 + i * 5 : 620,
            ldLeftMm: 80,
            anchorage: '90 degree hook',
          ),
      ];
      final report = SchedulePdfReport(
        lang: lang,
        projectName: 'full page',
        revision: 'A',
        date: DateTime(2026, 12, 26),
        schedule: BarSchedule(rows: rows, note: scheduleNote),
        isDemo: false,
      );
      final pages = report.pages(fonts, pw.Document(), first: 1, total: 1);
        final r = await _readPage(
          pages.first,
          varyLd ? 'Bar schedule (18 rows, ld per row)' : 'Bar schedule (18 rows)',
          1,
          1,
        );
        readings.add(r.toJson(lang));
      }
    }

    final out = File('/tmp/margins.json')
      ..writeAsStringSync(const JsonEncoder.withIndent(' ').convert(readings));
    // ignore: avoid_print
    print('wrote ${out.path} with ${readings.length} pages');
  }, timeout: const Timeout(Duration(minutes: 10)));

  // Where the Sections sheet breaks: the same page with a growing table of
  // beam lines, until the last line stops being printed.
  test('sections page one, grown until it drops a row', () async {
    final fonts = await ReportFonts.load();
    ReportShell.measure = _collect;
    enterProjectValues();
    final model = BuildingModel();
    final columns = convergeColumns(
      model,
      config: const ColumnsConfig(fcu: 30, fy: 400),
    ).design;
    final footings = footingsForModel(
      model,
      config: footingsConfigFromAppState(),
    );
    final out = <Map<String, Object?>>[];
    for (final lang in ['en', 'ar']) {
      for (final n in [20, 24, 26, 28, 30, 32, 34, 36, 38, 40]) {
        final rows = [
          for (var i = 1; i <= n; i++)
            ScheduleRow(
              mark: 'B$i',
              member: 'Beam B$i, 2 spans',
              section: '300 x 600',
              bottomBars: '4T16',
              topBars: '2T16',
              topLayers: 1,
              stirrups: 'T8@200',
              steelKg: 120.0 + i,
              status: 'PASS',
              ldBottomMm: 600,
              ldTopMm: 600,
              availableMm: 700,
              ldCodeMm: 600,
              ldRequiredMm: 620,
              ldLeftMm: 80,
              anchorage: '90 degree hook',
            ),
        ];
        final report = SectionsPdfReport(
          lang: lang,
          projectName: 'grown',
          revision: 'A',
          date: DateTime(2026, 12, 26),
          isDemo: false,
          columns: columns,
          schedule: BarSchedule(rows: rows, note: ''),
          footings: footings,
          walls: const [],
          slabMarkCount: 0,
        );
        final page = report.beamsOnTheirOwn
            ? report.beamsPage(fonts, pw.Document())
            : report.pageOne(fonts, pw.Document());
        final p = _Page('Sections page one, $n lines', 1, 1);
        _current = p;
        final doc = pw.Document();
        doc.addPage(page);
        final bytes = await doc.save();
        final file = File('/tmp/grown-$lang-$n.pdf')..writeAsBytesSync(bytes);
        final text = Process.runSync('pdftotext', [
          '-layout',
          file.path,
          '-',
        ]).stdout.toString();
        final flow = [for (final i in p.items) if (i.kind == 'flow') i];
        final low = flow.isEmpty
            ? 0.0
            : flow.map((i) => i.y).reduce((a, b) => a < b ? a : b);
        out.add({
          'lang': lang,
          'lines': n,
          'marginReserve': low - 56,
          'lastLinePrinted': RegExp('\\bB$n\\b').hasMatch(text),
          'flowLaidOut': flow.length,
          'chars': text.length,
        });
      }
    }
    File('/tmp/grown.json').writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert(out),
    );
    // ignore: avoid_print
    print('grown: $out');
  }, timeout: const Timeout(Duration(minutes: 10)));

  // The geotech sheet: not in the set because the fixture project has no
  // borehole, so it is built here from a hole of his, at three layers and at
  // twelve, which is the list that grows on it.
  test('geotech sheet, three layers and twelve', () async {
    final fonts = await ReportFonts.load();
    ReportShell.measure = _collect;
    final out = <Map<String, Object?>>[];
    for (final lang in ['en', 'ar']) {
      for (final layers in [3, 6, 12]) {
        final project = AppState.instance.startProjectIfNone('geotech $layers');
        project.setValue('slab', 'fcu', 35.0);
        project.setValue('slab', 'fy', 460.0);
        final body = [
          for (var i = 0; i < layers; i++)
            '{"from":${i * 3},"to":${(i + 1) * 3},"kind":1,"spt":${10 + i},'
                '"phi":32,"gamma":19}',
        ].join(',');
        AppState.instance.touch(
          'geotech',
          'state',
          '{"holes":[{"id":"BH-1","x":0,"y":0,"gwt":4,"groundLevel":12,'
              '"layers":[$body]}],'
              '"founding":2,"qAll":150,"pileDiameterMm":600,"pileLengthM":15}',
        );
        final report = GeotechPdfReport.fromProject(
          lang: lang,
          projectName: 'geotech',
          revision: 'A',
          date: DateTime(2026, 12, 26),
          isDemo: false,
        );
        if (report == null) {
          out.add({'lang': lang, 'layers': layers, 'error': 'no sheet'});
          continue;
        }
        final split = report.soilOnItsOwn;
        final p = await _readPage(
          report.page(fonts, pw.Document(), sheetCount: split ? 2 : 1),
          split ? 'Geotech (main)' : 'Geotech',
          1,
          1,
        );
        if (split) {
          final q = await _readPage(
            report.soilPage(fonts, pw.Document()),
            'Geotech (soil profile)',
            2,
            2,
          );
          final qf = [for (final i in q.items) if (i.kind == 'flow') i];
          out.add({
            'lang': lang,
            'layers': layers,
            'sheet': 'soil',
            'marginReserve': qf.isEmpty
                ? 0.0
                : qf.map((i) => i.y).reduce((a, b) => a < b ? a : b) - 56,
            'rows': q.rowHeights.length,
            'flowLaidOut': qf.length,
          });
        }
        final flow = [for (final i in p.items) if (i.kind == 'flow') i];
        final low = flow.isEmpty
            ? 0.0
            : flow.map((i) => i.y).reduce((a, b) => a < b ? a : b);
        final rh = [for (final h in p.rowHeights) if (h >= 6 && h <= 40) h]
          ..sort();
        out.add({
          'lang': lang,
          'layers': layers,
          'marginReserve': low - 56,
          'rows': p.rowHeights.length,
          'medianRow': rh.isEmpty ? null : rh[rh.length ~/ 2],
          'flowLaidOut': flow.length,
        });
      }
    }
    File('/tmp/geotech.json').writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert(out),
    );
    // ignore: avoid_print
    print('geotech: $out');
  }, timeout: const Timeout(Duration(minutes: 10)));



  // The instrumentation must not change the paper: the same data rendered
  // with the measure hook on and off has to carry the same text. Sections
  // takes every number as an argument, so two pages built from one report
  // hold the same data and the only difference between them is the hook.
  test('the hook does not change the page', () async {
    final fonts = await ReportFonts.load();
    enterProjectValues();
    final model = BuildingModel();
    final columns = convergeColumns(
      model,
      config: const ColumnsConfig(fcu: 30, fy: 400),
    ).design;
    final footings = footingsForModel(
      model,
      config: footingsConfigFromAppState(),
    );
    final schedule = scheduleForModel(model);
    final out = <Map<String, Object?>>[];
    for (final lang in ['en', 'ar']) {
      final report = SectionsPdfReport(
        lang: lang,
        projectName: 'hook',
        revision: 'A',
        date: DateTime(2026, 12, 26),
        isDemo: false,
        columns: columns,
        schedule: schedule,
        footings: footings,
        walls: const [],
        slabMarkCount: 0,
      );
      final plain = pw.Document();
      ReportShell.measure = null;
      plain.addPage(report.pageOne(fonts, plain));
      final a = await plain.save();
      final hooked = pw.Document();
      ReportShell.measure = _collect;
      hooked.addPage(report.pageOne(fonts, hooked));
      final b = await hooked.save();
      ReportShell.measure = null;
      String text(List<int> bytes) {
        final f = File('/tmp/t-$lang.pdf')..writeAsBytesSync(bytes);
        return Process.runSync('pdftotext', ['-layout', f.path, '-'])
            .stdout
            .toString();
      }

      File('/tmp/p-$lang.pdf').writeAsBytesSync(a);
      File('/tmp/h-$lang.pdf').writeAsBytesSync(b);
      final ta = text(a), tb = text(b);
      out.add({
        'lang': lang,
        'sameText': ta == tb,
        'lenPlain': ta.length,
        'lenHooked': tb.length,
      });
    }
    // ignore: avoid_print
    print('hook: $out');
  }, timeout: const Timeout(Duration(minutes: 10)));

  // The floor a writer hands in must reach the page: with the shell's own 90 it
  // refused the Column C1-G2 sheet at 87 pt, and the writer's computed 83 let
  // the same sheet print. This proves the parameter travels, on a page whose
  // drawing space is known exactly.
  test('the writer floor travels with the page', () async {
    final fonts = await ReportFonts.load();
    ReportShell.measure = null;

    pw.Page probe({double? floor}) => ReportShell.page(
      f: fonts,
      lang: 'en',
      member: 'Probe',
      subtitle: 'Probe',
      projectName: 'probe',
      revision: 'A',
      date: DateTime(2026, 12, 26),
      isDemo: false,
      meta: const [],
      documentTitle: 'Probe',
      flow: [
        for (var i = 0; i < 36; i++)
          ReportShell.row(fonts, 'en', 'Row $i', '1', '', '', ''),
      ],
      drawing: (h) => pw.SizedBox(height: h),
      note: 'probe',
      minDrawingHeight: floor ?? 90,
    );

    // How much the drawing gets with no floor at all.
    double? left;
    ReportShell.measure = (kind, index, title, sheetNo, box) {
      if (kind == 'drawing') left = box.height;
    };
    final d0 = pw.Document()..addPage(probe(floor: 0));
    await d0.save();
    ReportShell.measure = null;
    expect(left, isNotNull);
    final available = left!;
    expect(available, greaterThan(20), reason: 'the probe must leave a drawing');

    // A floor above the space throws, and says both numbers.
    final doc = pw.Document()..addPage(probe(floor: available + 5));
    Object? thrown;
    try {
      await doc.save();
    } catch (e) {
      thrown = e;
    }
    expect(thrown, isNotNull, reason: 'a floor above the space must refuse');
    expect(
      '$thrown',
      contains((available + 5).toStringAsFixed(1)),
      reason: 'the message must print the floor the writer handed in',
    );

    // The same page with a floor under the space prints.
    final ok = pw.Document()..addPage(probe(floor: available - 5));
    await ok.save();
    // ignore: avoid_print
    print('probe: drawing space ${available.toStringAsFixed(1)} pt, '
        'floor above it refused, floor below it printed');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
