import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/report_shell.dart';
import 'package:astruct/report/set_for_app.dart';

/// The user's choice, end to end: he picks the report's language in the app's
/// settings, and the file he exports is that paper, under a name that says
/// which paper it is.
///
/// The defect this guards is not in the sheets. Every builder took a language
/// and every screen passed `AppState.documentLanguage`; what was missing was the
/// tap that sets it, so the only way to change the report was to change the
/// interface - which is the opposite of what he asked for.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('report-language-choice');
    AppSettings.instance.overrideDir = tmp;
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
  });

  tearDown(() {
    AppSettings.instance.overrideDir = null;
    tmp.deleteSync(recursive: true);
  });

  /// The set as the app exports it, in whichever language is chosen.
  Future<void> export() async {
    ReportShell.paper.clear();
    await appSet(date: DateTime(2026, 12, 25)).build();
  }

  test('Arabic chosen: the paper is Arabic and the name says ar', () async {
    AppState.instance.setDocumentLanguage('ar');
    await export();
    expect(appSetFileName(), endsWith(' - ar.pdf'));
    final arabic = ReportShell.paper.where(
      (t) => RegExp(r'[\u0600-\u06FF]').hasMatch(t),
    );
    expect(arabic, isNotEmpty, reason: 'no Arabic reached the paper');
  });

  test('English chosen: the paper is English and the name says en', () async {
    AppState.instance.setDocumentLanguage('en');
    await export();
    expect(appSetFileName(), endsWith(' - en.pdf'));
    // The clause letter ج is the one Arabic character an English sheet prints:
    // the code numbers its items by it (4-2-5-1-ج), and report_latin_style_test
    // owns that exemption.
    final arabic = ReportShell.paper.where((t) {
      final withoutClauseLetters = t.replaceAll(
        RegExp(r'(?<=[\d-])[جأإبدهـ](?=[\s,.·)]|$)'),
        '',
      );
      return RegExp(r'[\u0600-\u06FF]').hasMatch(withoutClauseLetters);
    });
    expect(
      arabic,
      isEmpty,
      reason: 'Arabic reached an English sheet: ${arabic.take(3).join(", ")}',
    );
  });

  test('the choice is his, not the interface language', () async {
    AppState.instance.setLanguage('ar');
    AppState.instance.setDocumentLanguage('en');
    expect(AppState.instance.language, 'ar');
    expect(AppState.instance.documentLanguage, 'en');
    await export();
    expect(appSetFileName(), endsWith(' - en.pdf'));
  });

  test('the choice outlives the session', () async {
    AppState.instance.setDocumentLanguage('ar');
    await AppState.instance.flush();
    // A fresh read of the settings file, the way the next launch reads it.
    expect(AppSettings.instance['documentLanguage'], 'ar');
    AppState.instance.adoptStoredDocumentLanguage();
    expect(AppState.instance.documentLanguage, 'ar');
  });
}
