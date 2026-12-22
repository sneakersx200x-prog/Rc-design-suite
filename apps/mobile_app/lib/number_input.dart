// Numbers as he types them.
//
// His phone is Arabic, so the keyboard offers ٠١٢٣٤٥٦٧٨٩ and the Arabic decimal
// separator ٫, not 0-9 and a full stop. `double.tryParse` returns null for
// every one of those, and a field that quietly rejects what he types reads as
// "the app does not save" or "adding a project does nothing". Every number the
// app reads from a text field goes through here.

const String _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
const String _extendedIndic = '۰۱۲۳۴۵۶۷۸۹';

/// The ASCII form of a number typed in any of the digit sets an Arabic keyboard
/// can produce, with the separators it can produce mapped to the ones Dart
/// understands.
String normalizeNumberText(String raw) {
  final out = StringBuffer();
  for (final rune in raw.runes) {
    final ch = String.fromCharCode(rune);
    final a = _arabicIndic.indexOf(ch);
    if (a >= 0) {
      out.write(a);
      continue;
    }
    final e = _extendedIndic.indexOf(ch);
    if (e >= 0) {
      out.write(e);
      continue;
    }
    switch (rune) {
      case 0x066B: // ٫ Arabic decimal separator
      case 0x060C: // ، Arabic comma
      case 0x061B: // ؛ Arabic semicolon
      case 0x066C: // ٬ Arabic thousands separator
        out.write(rune == 0x066B ? '.' : ',');
      case 0x200F: // right-to-left mark
      case 0x200E: // left-to-right mark
      case 0x00A0: // no-break space
      case 0x202F: // narrow no-break space
      case 0x066A: // ٪ percent sign, never part of a number here
        break;
      default:
        out.write(ch);
    }
  }
  return out.toString();
}

/// One number, or null if what he typed is not one. A decimal comma is
/// accepted as well as a point, because a numeric keypad set to Arabic often
/// produces one.
double? parseNumber(String? raw) {
  if (raw == null) return null;
  final text = normalizeNumberText(raw).trim();
  if (text.isEmpty) return null;
  final direct = double.tryParse(text);
  if (direct != null) return direct;
  if (text.contains(',') && !text.contains('.')) {
    final parts = text.split(',');
    if (parts.length == 2) {
      // Three digits after the comma is a thousands separator, not a decimal
      // comma: 1,250 is twelve hundred and fifty, 6,5 is six and a half.
      if (parts[1].length == 3) {
        return double.tryParse(parts.join());
      }
      return double.tryParse('${parts[0]}.${parts[1]}');
    }
  }
  // Several commas are all thousands separators: 1,250,000.
  if (text.contains(',')) {
    return double.tryParse(text.replaceAll(',', ''));
  }
  return null;
}

/// A list of numbers from one field, split on anything that separates them in
/// either script. Zeros and negatives are dropped: a span of zero is not a
/// span, and the screens that call this treat the rest as the grid.
List<double> parseNumberList(String? raw) {
  if (raw == null) return const [];
  final text = normalizeNumberText(raw);
  return text
      .split(RegExp(r'[,\s;]+'))
      .where((s) => s.trim().isNotEmpty)
      .map(parseNumber)
      .whereType<double>()
      .where((v) => v > 0)
      .toList();
}
