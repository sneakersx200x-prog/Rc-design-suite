import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/set_for_app.dart';

// With a project open, the page is that project's. The app's demo building is
// fifteen metres by twelve, five storeys at 3.1 m, a 500 mm column, a 250 mm
// beam and a 140 mm slab; none of those may appear on a page made for a project
// whose own numbers are different.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AppState.instance.project = null);

  test(
    'the page of a real project carries its numbers and no demo number',
    () async {
      final p = Project(name: 'Villa');
      p.setValue('model', 'xSpans', <double>[6.4]);
      p.setValue('model', 'ySpans', <double>[5.3, 5.3]);
      p.setValue('model', 'floors', 7);
      p.setValue('model', 'storeyHeightM', 3.5);
      p.setValue('model', 'storeyHeights', <double>[
        3.5,
        3.5,
        3.5,
        3.5,
        3.5,
        3.5,
        3.5,
      ]);
      p.setValue('model', 'columnSideM', 0.40);
      p.setValue('model', 'beamWidthM', 0.20);
      p.setValue('model', 'slabThicknessM', 0.16);
      AppState.instance.project = p;

      final set = appSet(date: DateTime(2026, 12, 23));
      final bytes = await set.build();
      final pdf = File(
        '${Directory.systemTemp.createTempSync('page').path}/villa.pdf',
      )..writeAsBytesSync(bytes);
      final text = _pdfText(pdf.path);
      pdf.parent.deleteSync(recursive: true);
      if (text == null) {
        markTestSkipped(
          'pdftotext is not on this machine, so the page is not '
          'read here; the page itself is built and checked above',
        );
        return;
      }

      // The project's own numbers are on it.
      expect(text, contains('7 storeys'));
      expect(text, contains('24.5 m overall'));
      // And the demo building's are not.
      for (final demo in [
        '15.00 x 12.00',
        '5 storeys',
        '3.10 m',
        '500 x 500',
      ]) {
        expect(
          text,
          isNot(contains(demo)),
          reason:
              'the demo building\'s "$demo" is on a page made for his project',
        );
      }
      expect(text, isNot(contains('Default model (demo)')));
    },
  );
}

/// The page's own text, read with the PDF tools on the box. A missing tool is
/// not a wrong page, and the build server has no pdftotext: the test asks for
/// the tool first and skips with the reason rather than failing the build over
/// something the page did not do.
String? _pdfText(String path) {
  if (Process.runSync('which', ['pdftotext']).exitCode != 0) return null;
  final r = Process.runSync('pdftotext', [path, '-']);
  if (r.exitCode != 0) {
    fail('pdftotext could not read the page: ${r.stderr}');
  }
  return r.stdout as String;
}
