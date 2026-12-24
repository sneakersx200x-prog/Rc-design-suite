import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/set_for_app.dart';

import 'schedule_materials_fixture.dart';

/// The two fields the pdf writer takes from the clock, and nothing else.
///
/// `/CreationDate(D:20261223091445Z)` is a fixed-width date, and the trailer's
/// `/ID[<hex><hex>]` is a document id the writer derives from the same clock.
/// The package exposes no setter for either: PdfInfo is deprecated and no
/// longer read by the writer, and PdfString is not exported. So the comparison
/// is normalised over exactly those two fields - their digits zeroed, their
/// lengths untouched - and every other byte must match exactly. A difference
/// anywhere else is a real one.
Uint8List _normalised(List<int> bytes) {
  final out = Uint8List.fromList(bytes);
  void zeroFrom(String tag, int count) {
    for (var i = 0; i + tag.length + count <= out.length; i++) {
      var hit = true;
      for (var k = 0; k < tag.length; k++) {
        if (out[i + k] != tag.codeUnitAt(k)) {
          hit = false;
          break;
        }
      }
      if (!hit) continue;
      for (var k = 0; k < count; k++) {
        out[i + tag.length + k] = 0x30;
      }
    }
  }

  zeroFrom('/CreationDate(D:', 16);
  // The id is hex up to the closing '>'.
  for (var i = 0; i + 5 < out.length; i++) {
    if (out[i] == 0x2f &&
        out[i + 1] == 0x49 &&
        out[i + 2] == 0x44 &&
        out[i + 3] == 0x5b &&
        out[i + 4] == 0x3c) {
      // Both halves of the pair, up to the closing ']'.
      var k = i + 5;
      while (k < out.length && out[k] != 0x5d) {
        if (out[k] != 0x3c && out[k] != 0x3e) out[k] = 0x30;
        k++;
      }
    }
  }
  return out;
}

void _expectSame(List<int> a, List<int> b, String why) {
  expect(b.length, a.length, reason: '$why: same page count, same bytes');
  final x = _normalised(a);
  final y = _normalised(b);
  var same = true;
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) {
      same = false;
      break;
    }
  }
  if (!same) {
    final offs = <int>[];
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) offs.add(i);
    }
    print(
      'DIFFCOUNT ${offs.length} first=${offs.take(6).toList()} last=${offs.isEmpty ? -1 : offs.last}',
    );
    if (offs.isNotEmpty) {
      final i = offs.first;
      final from = i - 40 < 0 ? 0 : i - 40;
      String seg(List<int> v) => String.fromCharCodes(
        v
            .sublist(from, i + 60 > v.length ? v.length : i + 60)
            .map((c) => c < 32 || c > 126 ? 46 : c),
      );
      print('SEGA ${seg(x)}');
      print('SEGB ${seg(y)}');
    }
  }
  expect(same, isTrue, reason: '$why: identical apart from the creation stamp');
  expect(a.length, greaterThan(100000), reason: 'a real set, not an empty one');
}

void main() {
  // The grades and the loads the schedule designs from: the engines refuse a
  // building whose grade is not entered rather than designing it on their own
  // 30/400, so a test that walks the rows hands the project what the app hands
  // it. Without this every row is a refusal and the schedule is empty.
  setUp(projectWithMaterials);

  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the same fixed-date set builds the same twice on the main isolate',
    () async {
      // The project stays. It used to be cleared here so the set was the demo
      // one, which was deterministic - and empty, once the engines stopped
      // falling back to 30/400: every member printed its refusal page and the
      // set came to 56848 bytes. What the comparison needs is a fixed date, not
      // an empty project, and a set with the project's own grades in it is the
      // set the button makes.
      await ReportFonts.load();
      final fixed = DateTime(2026, 1, 1, 9, 30);
      final a = await appSet(date: fixed).build();
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      final b = await appSet(date: fixed).build();
      _expectSame(a, b, 'two builds a second apart');
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'the set built on an isolate is the set built on the main isolate',
    () async {
      // The project stays. It used to be cleared here so the set was the demo
      // one, which was deterministic - and empty, once the engines stopped
      // falling back to 30/400: every member printed its refusal page and the
      // set came to 56848 bytes. What the comparison needs is a fixed date, not
      // an empty project, and a set with the project's own grades in it is the
      // set the button makes.
      final fixed = DateTime(2026, 1, 1, 9, 30);

      // The faces are read on the main isolate, the only one with an asset
      // bundle, and handed to the build that runs off it.
      await ReportFonts.load();
      final man = await rootBundle.load(ReportFonts.latinAsset);
      final ar = await rootBundle.load(ReportFonts.arabicAsset);

      final onMain = await appSet(date: fixed).build();
      final onIsolate = await Isolate.run(() {
        // A fresh isolate has its own AppState, so the project the set is built
        // for has to be handed to it: the same fixture the main isolate holds.
        // Without this the isolate built the no-project set and the two files
        // were a real set against a page of refusals.
        projectWithMaterials();
        ReportFonts.preload(man, ar);
        return appSet(date: fixed).build();
      });
      _expectSame(onMain, onIsolate, 'main against isolate');
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
