import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// The two faces the app bundles, loaded once for the document writer.
///
/// Every style names both: Manrope for the Latin and the figures, Noto Arabic
/// behind it, and behind that again for the two marks that neither carries. A
/// missing glyph is a box on a page he signs, so the fallback is part of the
/// style and not a hope.
class ReportFonts {
  ReportFonts._(this.latin, this.arabic);

  final pw.Font latin;
  final pw.Font arabic;

  static ReportFonts? _cached;

  static ReportFonts load() {
    if (_cached != null) return _cached!;
    final man = pw.Font.ttf(ByteData.sublistView(File('assets/fonts/Manrope.ttf').readAsBytesSync()));
    final ar = pw.Font.ttf(
        ByteData.sublistView(File('assets/fonts/NotoSansArabic-Regular.ttf').readAsBytesSync()));
    _cached = ReportFonts._(man, ar);
    return _cached!;
  }

  /// A style for Latin text, with the Arabic face behind it for the marks
  /// Manrope does not carry.
  pw.TextStyle t(double size,
          {PdfColor? color, pw.FontWeight? weight, double? lineSpacing}) =>
      pw.TextStyle(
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
        lineSpacing: 1.7,
      );
}
