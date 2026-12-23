// The combined footing, from his file's own cells.
//
// The footing screen shows these cells as stored values. This reads the same
// ones into the engine's input, so the bar schedule designs HIS footing instead
// of a default one. Every cell below was pinned by opening the workbook and
// reading the sheet's own label in column E beside it, not by counting rows:
//
//   C7 P1  C8 P2  C9 Lc  C10 column 1 along  C11 column 1 across
//   C12 column 2 along  C13 column 2 across  C14 gamma_f
//   C16 q_all  C17 E_soil  C18 K  C19 fcu  C20 fy  C21 gamma_c  C22 gamma_s
//   C23 E_c  C24 unit weight  C26 t  C27 B  C28 a1,max  C29 cover
//   C30 bottom bar  C31 top bar  C32 strap  C33 b_s  C34 h_s  C35 t_min
//
// Nothing here reads the workbook compiled into the build. A number that came
// from the asset is not his, and the row must say SAMPLE INPUT instead: the
// difference between the two has to be visible without opening a tab.

import 'combined_footing_engine.dart';
import 'eval/value.dart';
import 'eval/workbook_service.dart';

/// The sheet, by the name it carries in his file.
const String combinedFootingSheetName = 'قاعدة مشتركة Combined Footing';

/// The cells this reads, in the order the sheet prints them, with the sheet's
/// own English label beside each.
const Map<String, String> combinedFootingCells = {
  'C7': 'service load, column 1',
  'C8': 'service load, column 2',
  'C9': 'centre to centre along the length',
  'C10': 'column 1 size along the long direction',
  'C11': 'column 1 size across the width',
  'C12': 'column 2 size along the long direction',
  'C13': 'column 2 size across the width',
  'C14': 'ultimate / service',
  'C16': 'q_all',
  'C17': 'E_soil',
  'C18': 'K',
  'C19': 'fcu',
  'C20': 'fy',
  'C21': 'gamma_c',
  'C22': 'gamma_s',
  'C23': 'E_c',
  'C24': 'unit weight',
  'C26': 't',
  'C27': 'B',
  'C28': 'a1,max',
  'C29': 'cover',
  'C30': 'bottom bars',
  'C31': 'top bars',
  'C33': 'b_s',
  'C34': 'h_s',
  'C35': 't_min',
};

/// His footing's input, or null when there is no file open or a required cell is
/// empty. Null is the schedule's SAMPLE INPUT: a footing designed on half his
/// numbers, or on a number left over from another file, is worse than one that
/// says it has no file.
Future<CombinedFootingInput?> combinedFootingInputFromFile() async {
  if (WorkbookService.filePath == null) return null;
  final wb = await WorkbookService.load(only: {combinedFootingSheetName});
  final cells = wb.sheet(combinedFootingSheetName);

  double? n(String ref) {
    final v = cells[ref]?.cached;
    if (v == null) return null;
    if (v.k == VK.num) return v.n;
    if (v.k == VK.str) return double.tryParse((v.s ?? '').trim());
    return null;
  }

  bool? b(String ref) {
    final v = cells[ref]?.cached;
    if (v == null) return null;
    if (v.k == VK.str) {
      final s = (v.s ?? '').trim();
      if (s.isEmpty) return null;
      return s == 'نعم' || s.toLowerCase() == 'yes' || s == '1';
    }
    if (v.k == VK.num) return (v.n ?? 0) > 0;
    if (v.k == VK.boolean) return v.b;
    return null;
  }

  for (final ref in combinedFootingCells.keys) {
    if (n(ref) == null) return null;
  }
  final strap = b('C32');
  if (strap == null) return null;

  return CombinedFootingInput(
    p1Kn: n('C7')!,
    p2Kn: n('C8')!,
    spacingMm: n('C9')!,
    c1xMm: n('C10')!,
    c1yMm: n('C11')!,
    c2xMm: n('C12')!,
    c2yMm: n('C13')!,
    gammaF: n('C14')!,
    qAllKnm2: n('C16')!,
    eSoilKnm2: n('C17')!,
    kSoilKnm3: n('C18')!,
    fcu: n('C19')!,
    fy: n('C20')!,
    gammaC: n('C21')!,
    thicknessMm: n('C26')!,
    widthMm: n('C27')!,
    a1MaxMm: n('C28')!,
    coverMm: n('C29')!,
    bottomBarMm: n('C30')!,
    topBarMm: n('C31')!,
    strap: strap,
    strapWidthMm: n('C33')!,
    strapDepthMm: n('C34')!,
    minThicknessMm: n('C35')!,
    ecKnm2: n('C23')!,
    concreteDensity: n('C24')!,
  );
}
