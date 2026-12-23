// The pile cap engine's inputs, read from the workbook the app has open.
//
// The screen used to design from PileCapInput.sampleCap(), whose numbers happen to
// be his cap's today - 5200 square, 1500 thick, 75 cover, nine piles - which
// made a hardcoded copy look like a design of his file. These inputs come from
// the input block of the Pile Cap sheet, C7 to C25, and a cell that is not
// there is named rather than filled in.

import 'eval/graph.dart';
import 'eval/value.dart';
import 'eval/workbook_service.dart';
import 'pile_cap_engine.dart';

/// The sheet, exactly as his workbook names it.
const String pileCapSheet = 'كاب خوازيق Pile Cap';

class PileCapFromFile {
  const PileCapFromFile({required this.input, required this.missing});

  /// Null when a required cell is missing; [missing] then names them.
  final PileCapInput? input;
  final List<String> missing;
}

/// The cap the open workbook describes, or null when no workbook is open.
Future<PileCapFromFile?> pileCapFromWorkbook() async {
  final Workbook wb;
  try {
    wb = await WorkbookService.load(only: {pileCapSheet});
  } on WorkbookMissing {
    return null;
  }
  final cells = wb.sheet(pileCapSheet);
  double? num(String ref) {
    final v = cells[ref]?.cached;
    return v != null && v.k == VK.num ? v.n : null;
  }

  const required = {
    'C7': 'length',
    'C8': 'width',
    'C9': 'thickness',
    'C10': 'cover',
    'C11': 'fcu',
    'C12': 'fy',
    'C15': 'column x',
    'C16': 'column y',
    'C17': 'column centre x',
    'C18': 'column centre y',
    'C19': 'axial',
    'C22': 'pile diameter',
    'C23': 'pile capacity',
    'C24': 'pile count',
  };
  final missing = [
    for (final ref in required.keys)
      if (num(ref) == null) ref,
  ];
  if (missing.isNotEmpty) return PileCapFromFile(input: null, missing: missing);

  return PileCapFromFile(
    input: PileCapInput(
      lengthMm: num('C7')!,
      widthMm: num('C8')!,
      thicknessMm: num('C9')!,
      coverMm: num('C10')!,
      fcu: num('C11')!,
      fy: num('C12')!,
      gammaC: num('C13') ?? 1.5,
      gammaS: num('C14') ?? 1.15,
      columnXMm: num('C15')!,
      columnYMm: num('C16')!,
      columnCentreXMm: num('C17')!,
      columnCentreYMm: num('C18')!,
      puKn: num('C19')!,
      mxKnm: num('C20') ?? 0,
      myKnm: num('C21') ?? 0,
      pileDiameterMm: num('C22')!,
      pileCapacityKn: num('C23')!,
      pileCount: num('C24')!.round(),
    ),
    missing: const [],
  );
}
