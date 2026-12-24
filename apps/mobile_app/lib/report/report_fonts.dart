import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// The two faces the app bundles, loaded once for the document writer.
///
/// Every style names both: Manrope for the Latin and the figures, Noto Arabic
/// behind it, and behind that again for the two marks that neither carries. A
/// missing glyph is a box on a page he signs, so the fallback is part of the
/// style and not a hope.
class ReportFonts {
  ReportFonts._(this.latin, this.arabic, this.latinBytes);

  final pw.Font latin;
  final pw.Font arabic;

  /// The Latin face's own bytes, for a drawing that sets its numbers on a
  /// canvas rather than in a widget and needs a font bound to its document.
  final ByteData latinBytes;

  static const String latinAsset = 'assets/fonts/Manrope.ttf';
  static const String arabicAsset = 'assets/fonts/NotoSansArabic-Regular.ttf';

  static ReportFonts? _cached;

  /// Loaded from the app's own asset bundle, which is the only place the files
  /// exist on a phone. Reading them as paths worked in a test run and in a
  /// desktop run and died on the phone with PathNotFoundException, which is
  /// how the PDF button came to fail for him five times.
  static Future<ReportFonts> load() async {
    if (_cached != null) return _cached!;
    final man = await rootBundle.load(latinAsset);
    final ar = await rootBundle.load(arabicAsset);
    _cached = ReportFonts._(pw.Font.ttf(man), pw.Font.ttf(ar), man);
    return _cached!;
  }

  /// Seed the cache from bytes that were read on another isolate. A build that
  /// runs off the main isolate has no asset bundle, so the caller reads the two
  /// faces first and hands them over.
  static void preload(ByteData man, ByteData ar) {
    _cached = ReportFonts._(pw.Font.ttf(man), pw.Font.ttf(ar), man);
  }

  /// The instance once [load] has run, for code that draws after it.
  static ReportFonts? get current => _cached;

  /// A style for Latin text, with the Arabic face behind it for the marks
  /// Manrope does not carry.
  pw.TextStyle t(
    double size, {
    PdfColor? color,
    pw.FontWeight? weight,
    double? lineSpacing,
  }) => pw.TextStyle(
    font: latin,
    fontFallback: [arabic],
    fontSize: size,
    color: color,
    fontWeight: weight,
    lineSpacing: lineSpacing ?? 1.6,
  );

  /// A style for his Arabic, with the Latin face behind it so © and the dash
  /// resolve instead of printing as boxes on his own credit line.
  pw.TextStyle ar(double size, {PdfColor? color}) => pw.TextStyle(
    font: arabic,
    fontFallback: [latin],
    fontSize: size,
    color: color,
    // Arabic sits taller than Latin at the same point size, but 1.7 was set
    // for a name and a credit line and it overflows a table row: a sheet of
    // forty Arabic rows ran out of page and threw. 1.45 is still airier than
    // the Latin 1.6 because the script needs it.
    lineSpacing: 1.3,
  );
}
