// Arabic for the PDF writer.
//
// The pdf package lays text out left to right and does not shape Arabic: it
// draws the letters in their isolated forms in the order they are stored, so a
// word comes out with its letters unjoined and its order reversed. A font
// cannot fix that; the shaping has to happen before layout. This module does
// the two things the writer does not:
//
//   1. joins each letter to its neighbours, replacing it with the contextual
//      form the script asks for (isolated, initial, medial or final), including
//      the four lam-alef ligatures;
//   2. puts the result in visual order for a left-to-right writer, reversing
//      the letters while keeping a run of Latin letters or digits in its own
//      order, so a number or a code inside an Arabic line still reads.
//
// What it does not do: it is not a full bidi implementation. A line that mixes
// Arabic and Latin is laid out as the Arabic run first, which is what the
// sheets print: an Arabic name on its own line, an English sentence under it.

/// base letter -> (isolated, final, initial, medial); 0 where the letter has no
/// such form.
const Map<int, List<int>> _forms = {
  0x0621: [0xFE80, 0xFE80, 0, 0],
  0x0622: [0xFE81, 0xFE82, 0, 0],
  0x0623: [0xFE83, 0xFE84, 0, 0],
  0x0624: [0xFE85, 0xFE86, 0, 0],
  0x0625: [0xFE87, 0xFE88, 0, 0],
  0x0626: [0xFE89, 0xFE8A, 0xFE8B, 0xFE8C],
  0x0627: [0xFE8D, 0xFE8E, 0, 0],
  0x0628: [0xFE8F, 0xFE90, 0xFE91, 0xFE92],
  0x0629: [0xFE93, 0xFE94, 0, 0],
  0x062A: [0xFE95, 0xFE96, 0xFE97, 0xFE98],
  0x062B: [0xFE99, 0xFE9A, 0xFE9B, 0xFE9C],
  0x062C: [0xFE9D, 0xFE9E, 0xFE9F, 0xFEA0],
  0x062D: [0xFEA1, 0xFEA2, 0xFEA3, 0xFEA4],
  0x062E: [0xFEA5, 0xFEA6, 0xFEA7, 0xFEA8],
  0x062F: [0xFEA9, 0xFEAA, 0, 0],
  0x0630: [0xFEAB, 0xFEAC, 0, 0],
  0x0631: [0xFEAD, 0xFEAE, 0, 0],
  0x0632: [0xFEAF, 0xFEB0, 0, 0],
  0x0633: [0xFEB1, 0xFEB2, 0xFEB3, 0xFEB4],
  0x0634: [0xFEB5, 0xFEB6, 0xFEB7, 0xFEB8],
  0x0635: [0xFEB9, 0xFEBA, 0xFEBB, 0xFEBC],
  0x0636: [0xFEBD, 0xFEBE, 0xFEBF, 0xFEC0],
  0x0637: [0xFEC1, 0xFEC2, 0xFEC3, 0xFEC4],
  0x0638: [0xFEC5, 0xFEC6, 0xFEC7, 0xFEC8],
  0x0639: [0xFEC9, 0xFECA, 0xFECB, 0xFECC],
  0x063A: [0xFECD, 0xFECE, 0xFECF, 0xFED0],
  0x0641: [0xFED1, 0xFED2, 0xFED3, 0xFED4],
  0x0642: [0xFED5, 0xFED6, 0xFED7, 0xFED8],
  0x0643: [0xFED9, 0xFEDA, 0xFEDB, 0xFEDC],
  0x0644: [0xFEDD, 0xFEDE, 0xFEDF, 0xFEE0],
  0x0645: [0xFEE1, 0xFEE2, 0xFEE3, 0xFEE4],
  0x0646: [0xFEE5, 0xFEE6, 0xFEE7, 0xFEE8],
  0x0647: [0xFEE9, 0xFEEA, 0xFEEB, 0xFEEC],
  0x0648: [0xFEED, 0xFEEE, 0, 0],
  0x0649: [0xFEEF, 0xFEF0, 0, 0],
  0x064A: [0xFEF1, 0xFEF2, 0xFEF3, 0xFEF4],
};

/// lam followed by an alef: the two collapse into one glyph.
const Map<int, List<int>> _lamAlef = {
  0x0622: [0xFEF5, 0xFEF6],
  0x0623: [0xFEF7, 0xFEF8],
  0x0625: [0xFEF9, 0xFEFA],
  0x0627: [0xFEFB, 0xFEFC],
};

/// Diacritics and marks that ride on the previous letter and are dropped by the
/// writer's font: keeping them would break the joining decision.
bool _isMark(int c) =>
    (c >= 0x064B && c <= 0x065F) || c == 0x0670 || (c >= 0x06D6 && c <= 0x06ED);

bool _isArabicLetter(int c) => _forms.containsKey(c);

/// Whether this letter joins to the one on its left (i.e. it has an initial or
/// medial form).
bool _joinsForward(int c) {
  final f = _forms[c];
  return f != null && f[2] != 0;
}

/// Whether this letter accepts a join from the one on its right (it has a final
/// form).
bool _joinsBackward(int c) {
  final f = _forms[c];
  return f != null && f[1] != 0;
}

/// The Arabic in [input], shaped and in visual order, ready for a left-to-right
/// writer. Text with no Arabic comes back unchanged.
String shapeArabic(String input) {
  if (!input.runes.any((c) => c >= 0x0600 && c <= 0x06FF)) return input;

  final chars = <int>[
    for (final c in input.runes)
      if (!_isMark(c)) c,
  ];

  // 1. Shape, right to left in the logical order.
  final shaped = <int>[];
  for (var i = 0; i < chars.length; i++) {
    final c = chars[i];
    if (!_isArabicLetter(c)) {
      shaped.add(c);
      continue;
    }
    final prev = i > 0 ? chars[i - 1] : null;
    final next = i + 1 < chars.length ? chars[i + 1] : null;
    final joinsPrev =
        prev != null && _isArabicLetter(prev) && _joinsForward(prev);
    final joinsNext =
        next != null && _isArabicLetter(next) && _joinsBackward(next);

    // lam + alef is one glyph.
    if (c == 0x0644 && next != null && _lamAlef.containsKey(next)) {
      final pair = _lamAlef[next]!;
      shaped.add(joinsPrev ? pair[1] : pair[0]);
      i++; // the alef is consumed
      continue;
    }

    final f = _forms[c]!;
    final int form;
    if (joinsPrev && joinsNext && f[3] != 0) {
      form = f[3];
    } else if (joinsPrev && f[1] != 0) {
      form = f[1];
    } else if (joinsNext && f[2] != 0) {
      form = f[2];
    } else {
      form = f[0];
    }
    shaped.add(form);
  }

  // 2. Visual order: the sequence is reversed, but a run of Latin text keeps
  // its own order so an English sentence or a number inside the line still
  // reads. A run is letters, digits and the punctuation that rides with them,
  // and the spaces between two Latin words belong to the run: without that an
  // English sentence came out with its words reversed, "sagging the design the
  // gives", because only the letters of each word were held together.
  final out = <int>[];
  var i = shaped.length - 1;
  while (i >= 0) {
    if (!_isLatin(shaped[i])) {
      out.add(shaped[i]);
      i--;
      continue;
    }
    var j = i;
    while (j >= 0) {
      if (_isLatin(shaped[j])) {
        j--;
        continue;
      }
      final between =
          _isNeutral(shaped[j]) && j - 1 >= 0 && _isLatin(shaped[j - 1]);
      if (between) {
        j--;
        continue;
      }
      break;
    }
    for (var k = j + 1; k <= i; k++) {
      out.add(shaped[k]);
    }
    i = j;
  }
  return String.fromCharCodes(out);
}

/// A letter, a digit or a mark that rides with a Latin run.
bool _isLatin(int c) =>
    (c >= 0x30 && c <= 0x39) ||
    (c >= 0x41 && c <= 0x5A) ||
    (c >= 0x61 && c <= 0x7A) ||
    c == 0x2E ||
    c == 0x2D ||
    c == 0x25;

/// Space and the punctuation that sits inside an English sentence.
bool _isNeutral(int c) =>
    c == 0x20 ||
    c == 0x2C ||
    c == 0x3B ||
    c == 0x3A ||
    c == 0x28 ||
    c == 0x29 ||
    c == 0x2F ||
    c == 0x3D;
