// The pile cap inputs come from the open workbook, not from the sample. These
// pin the read against b498's own cells: C7 5200, C8 5200, C9 1500, C10 75,
// C11 30, C12 400, C15/C16 600, C17/C18 1500, C19 6000, C22 600, C23 1500,
// C24 9.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/eval/workbook_service.dart';
import 'package:astruct/pile_cap_workbook.dart';

const _file = '/downloads/b498-153735a0-353aeb56.xlsx';

void main() {
  tearDown(() {
    WorkbookService.clear();
    WorkbookService.filePath = null;
  });

  test('the cap comes out of b498 cell for cell', () async {
    WorkbookService.filePath = _file;
    final fromFile = await pileCapFromWorkbook();
    expect(fromFile, isNotNull);
    final i = fromFile!.input;
    expect(i, isNotNull);
    expect(i!.lengthMm, 5200);
    expect(i.widthMm, 5200);
    expect(i.thicknessMm, 1500);
    expect(i.coverMm, 75);
    expect(i.fcu, 30);
    expect(i.fy, 400);
    expect(i.columnXMm, 600);
    expect(i.columnYMm, 600);
    expect(i.columnCentreXMm, 1500);
    expect(i.columnCentreYMm, 1500);
    expect(i.puKn, 6000);
    expect(i.pileDiameterMm, 600);
    expect(i.pileCapacityKn, 1500);
    expect(i.pileCount, 9);
  });

  test('with no workbook open there is no cap and no numbers', () async {
    WorkbookService.clear();
    WorkbookService.filePath = null;
    expect(await pileCapFromWorkbook(), isNull);
  });
}
