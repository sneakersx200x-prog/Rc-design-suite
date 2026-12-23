// His cap, read from his file when he asks for it.
//
// The cap is the app's own design from an input the engineer edits. This is the
// one deliberate door from his file into that input: a button on the cap screen
// reads these cells once, fills the cap project, and from then on the screen
// owns the numbers. Nothing here runs by itself and nothing reads the workbook
// compiled into the build.
//
// Every cell below was pinned by opening the workbook and reading the sheet's
// own label in column E beside it:
//
//   C7 cap length  C8 cap width  C9 cap thickness  C10 cover
//   C11 fcu  C12 fy  C13 gamma_c  C14 gamma_s
//   C15 column size along X  C16 column size along Y
//   C17 column centre from the cap edge, X  C18 the same in Y
//   C19 ultimate column load Pu  C20 Mx  C21 My
//   C22 pile diameter  C23 pile capacity Qall  C24 pile count
//
// C25 is the pile pattern, a text preset. The pile positions it fills are not
// read here: the cap's own nine-pile layout is used and the row says so.

import 'eval/value.dart';
import 'eval/workbook_service.dart';
import 'pile_cap_engine.dart';

/// The sheet, by the name it carries in his file.
const String pileCapSheetName = 'كاب خوازيق Pile Cap';

/// The cells this reads, with the sheet's own English label beside each.
const Map<String, String> pileCapCells = {
  'C7': 'cap length along X',
  'C8': 'cap width along Y',
  'C9': 'cap thickness',
  'C10': 'side/bottom cover',
  'C11': 'fcu',
  'C12': 'fy',
  'C13': 'gamma_c',
  'C14': 'gamma_s',
  'C15': 'column size along X',
  'C16': 'column size along Y',
  'C17': 'column centre from cap edge, X',
  'C18': 'column centre from cap edge, Y',
  'C19': 'ultimate column load',
  'C20': 'moment about X',
  'C21': 'moment about Y',
  'C22': 'pile diameter',
  'C23': 'pile capacity',
  'C24': 'pile count',
};

/// The date and sheet a cap was imported from, as the row prints it.
String pileCapImportLabel(DateTime when) =>
    'sheet «$pileCapSheetName», cells C7 to C24, '
    '${when.year}-${when.month.toString().padLeft(2, '0')}-'
    '${when.day.toString().padLeft(2, '0')}';

/// His cap's input, or null when there is no file open or a cell is empty.
/// Null leaves the cap as it is: a cap half filled from his file is worse than
/// one that says it could not read.
Future<PileCapInput?> pileCapInputFromFile() async {
  if (WorkbookService.filePath == null) return null;
  final wb = await WorkbookService.load(only: {pileCapSheetName});
  final cells = wb.sheet(pileCapSheetName);

  double? n(String ref) {
    final v = cells[ref]?.cached;
    if (v == null) return null;
    if (v.k == VK.num) return v.n;
    if (v.k == VK.str) return double.tryParse((v.s ?? '').trim());
    return null;
  }

  for (final ref in pileCapCells.keys) {
    if (n(ref) == null) return null;
  }

  final current = const PileCapInput();
  return PileCapInput(
    lengthMm: n('C7')!,
    widthMm: n('C8')!,
    thicknessMm: n('C9')!,
    coverMm: n('C10')!,
    fcu: n('C11')!,
    fy: n('C12')!,
    gammaC: n('C13')!,
    gammaS: n('C14')!,
    columnXMm: n('C15')!,
    columnYMm: n('C16')!,
    columnCentreXMm: n('C17')!,
    columnCentreYMm: n('C18')!,
    puKn: n('C19')!,
    mxKnm: n('C20')!,
    myKnm: n('C21')!,
    pileDiameterMm: n('C22')!,
    pileCapacityKn: n('C23')!,
    pileCount: n('C24')!.round(),
    // His sheet carries no bar diameters for the cap; the app's own stay.
    bottomBarMm: current.bottomBarMm,
    topBarMm: current.topBarMm,
  );
}
