// His building, read out of his workbook cell by cell.
//
// This is not the demo model. Every value here comes from a named cell of his
// own book, and the table below says which cell. Nothing is defaulted: a value
// his book does not state is listed in [missing] instead, so a reader can see
// what the comparison could not be made on.
//
// The point of the project is comparison. His sheet and this set are put side
// by side on his own grid, his own floors, his own loads and his own footing
// loads, so the differences that show up are the engines' and not the models'.
//
// Pure Dart: no Flutter, no file, no workbook reader.

import 'package:astruct/building_model.dart';
import 'package:astruct/load_model.dart';

/// One value, the cell it came from, and what it is.
class HisCell {
  const HisCell(this.field, this.value, this.cell, [this.note = '']);

  final String field;
  final String value;
  final String cell;
  final String note;

  @override
  String toString() => '$field = $value  [$cell]';
}

/// One of his twelve footings: the loads and column his Footings sheet states,
/// and the size his sheet designs for it.
class HisFooting {
  const HisFooting({
    required this.code,
    required this.type,
    required this.puKN,
    required this.psKN,
    required this.columnBMm,
    required this.columnHMm,
    required this.mxKNm,
    required this.myKNm,
    required this.sizeBM,
    required this.sizeLM,
    required this.row,
  });

  final String code;

  /// His type column: 1 interior, 2 edge, 3 corner.
  final int type;
  final double puKN;
  final double psKN;
  final double columnBMm;
  final double columnHMm;
  final double mxKNm;
  final double myKNm;

  /// The footing his sheet designs: B and L in metres.
  final double sizeBM;
  final double sizeLM;

  /// The sheet row these came from, so the trail runs back to the cell.
  final int row;
}

/// His building as a project: the model to run, the values behind it, and the
/// gaps his book does not fill.
class HisProject {
  const HisProject({
    required this.name,
    required this.model,
    required this.footings,
    required this.provenance,
    required this.missing,
    required this.hisSummary,
    required this.staleSummaryCells,
  });

  final String name;
  final BuildingModel model;
  final List<HisFooting> footings;
  final List<HisCell> provenance;

  /// What his book does not state, so the comparison cannot be made on it.
  final List<String> missing;

  /// The numbers his own sheets print, to be put beside ours.
  final List<HisCell> hisSummary;

  /// Summary cells of his book that disagree with the rows under them.
  final List<String> staleSummaryCells;
}

/// Which workbook this was read from, so a page built from it can say so and a
/// month from now neither of us has to guess what it was compared against.
const String hisWorkbookBuild = 'b432';
const String hisWorkbookFile = 'b432-0d12b7f2.xlsx';
const String hisWorkbookSha =
    '2994825fbc156fbc37ddba98a0826989a76cebe34c971712f1f9ea54eca9ea70';
const String hisWorkbookReadOn = '22 December 2026';

/// The name his project carries on the screens. It says whose it is and where
/// it came from, so it cannot be mistaken for the demo.
const String hisProjectName = 'His building - from his workbook';

/// His building: three X bays of 5 m, two Y bays of 6 m, twelve columns at the
/// intersections, five storeys of 15.5 m, his loads, his materials.
HisProject hisProject() {
  const loads = LoadModel(
    slabThicknessM: 0.140, // Slabs I11: 140 mm, Loads C27 = 3.500 kN/m2
    sdlKnm2: 3.395, // Loads C25
    liveKnm2: 2.000, // Loads C30
    deadFactor: 1.400, // Tables C9
    liveFactor: 1.600, // Tables C9
    // Loads C43 prints 11.024 kN/m. The app now holds the wall as a weight per
    // square metre and a height, so this is that line load divided by the clear
    // height his levels give: 11.024 / 2.96 = 3.7243 kN/m2.
    wallKnm2: 11.024 / 2.96,
    wallHeightM: 2.96,
  );
  final model = BuildingModel(
    xSpans: const [5, 5, 5], // Layout B19:B21
    ySpans: const [6, 6], // Layout D19:D20
    loads: loads,
    floors: 5, // Layout A12/A13 used bays, Loads C45 overall 15.5 m
    storeyHeightM: 3.1, // 15.5 m over 5 storeys
  );
  return HisProject(
    name: hisProjectName,
    model: model,
    footings: const [
      HisFooting(
        code: 'F1',
        type: 3,
        puKN: 949.741366013742,
        psKN: 657.274523511417,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 54.2347,
        myKNm: 80.3542,
        sizeBM: 2.15,
        sizeLM: 2.15,
        row: 11,
      ),
      HisFooting(
        code: 'F2',
        type: 2,
        puKN: 1997.81822037051,
        psKN: 1382.60274412166,
        columnBMm: 450,
        columnHMm: 450,
        mxKNm: 63.1329,
        myKNm: 44.9509099583365,
        sizeBM: 2.70,
        sizeLM: 2.70,
        row: 12,
      ),
      HisFooting(
        code: 'F3',
        type: 3,
        puKN: 949.741366013742,
        psKN: 657.274523511417,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 53.8278,
        myKNm: 80.3542,
        sizeBM: 2.15,
        sizeLM: 2.15,
        row: 13,
      ),
      HisFooting(
        code: 'F4',
        type: 2,
        puKN: 1632.86531637089,
        psKN: 1130.0347770263,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 40.8216329092722,
        myKNm: 100.683,
        sizeBM: 2.55,
        sizeLM: 2.55,
        row: 18,
      ),
      HisFooting(
        code: 'F5',
        type: 1,
        puKN: 2872.90259074102,
        psKN: 1988.21042127452,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 71.8225647685256,
        myKNm: 71.8225647685256,
        sizeBM: 3.20,
        sizeLM: 3.20,
        row: 19,
      ),
      HisFooting(
        code: 'F6',
        type: 2,
        puKN: 1632.86531637089,
        psKN: 1130.0347770263,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 40.8216329092722,
        myKNm: 100.683,
        sizeBM: 2.55,
        sizeLM: 2.55,
        row: 20,
      ),
      HisFooting(
        code: 'F7',
        type: 2,
        puKN: 1632.86531637089,
        psKN: 1130.0347770263,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 40.8216329092722,
        myKNm: 100.496,
        sizeBM: 2.55,
        sizeLM: 2.55,
        row: 25,
      ),
      HisFooting(
        code: 'F8',
        type: 1,
        puKN: 2865.02759074102,
        psKN: 1982.76047768158,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 71.6256897685255,
        myKNm: 71.6256897685255,
        sizeBM: 3.20,
        sizeLM: 3.20,
        row: 26,
      ),
      HisFooting(
        code: 'F9',
        type: 2,
        puKN: 1632.86531637089,
        psKN: 1130.0347770263,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 40.8216329092722,
        myKNm: 100.496,
        sizeBM: 2.55,
        sizeLM: 2.55,
        row: 27,
      ),
      HisFooting(
        code: 'F10',
        type: 3,
        puKN: 949.741366013742,
        psKN: 657.274523511417,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 54.2347,
        myKNm: 80.3274,
        sizeBM: 2.15,
        sizeLM: 2.15,
        row: 32,
      ),
      HisFooting(
        code: 'F11',
        type: 2,
        puKN: 1988.89322037051,
        psKN: 1376.426141383,
        columnBMm: 450,
        columnHMm: 450,
        mxKNm: 64.0633,
        myKNm: 44.7500974583365,
        sizeBM: 2.70,
        sizeLM: 2.70,
        row: 33,
      ),
      HisFooting(
        code: 'F12',
        type: 3,
        puKN: 949.741366013742,
        psKN: 657.274523511417,
        columnBMm: 500,
        columnHMm: 500,
        mxKNm: 53.8278,
        myKNm: 80.3274,
        sizeBM: 2.15,
        sizeLM: 2.15,
        row: 34,
      ),
    ],
    provenance: const [
      HisCell('X bays', '3 bays of 5.00 m', 'Layout B19:B21'),
      HisCell('Y bays', '2 bays of 6.00 m', 'Layout D19:D20'),
      HisCell('Plan size', '15.00 x 12.00 m', 'Layout B25/C25'),
      HisCell('Plan area', '180 m2', 'Layout E25'),
      HisCell('Columns', '12 at the grid intersections', 'Layout A30:M45'),
      HisCell('Storeys', '5', 'Layout A13 / Warnings C7'),
      HisCell('Overall height', '15.50 m', 'Loads C45'),
      HisCell('Ground storey', '3.50 m', 'Columns M10 (9.5 m for 3 floors)'),
      HisCell('Typical storey', '3.00 m', 'Columns M11 (6.0 m for 2 floors)'),
      HisCell(
        'Column groups',
        '2: floors 1-3 and floors 4-5',
        'Columns L10/L11',
      ),
      HisCell('Slab self weight', '3.500 kN/m2', 'Loads C27'),
      HisCell('Superimposed dead', '3.395 kN/m2', 'Loads C25'),
      HisCell('Live', '2.000 kN/m2', 'Loads C30'),
      HisCell('Dead factor / live factor', '1.40 / 1.60', 'Tables C9'),
      HisCell('Factored floor load', '12.853 kN/m2', 'Loads C32'),
      HisCell('Wall line load', '11.024 kN/m', 'Loads C43'),
      HisCell('fcu', '30 N/mm2', 'Inputs C27'),
      HisCell('fy', '400 N/mm2', 'Inputs C28'),
      HisCell('fys', '240 N/mm2', 'Inputs C29'),
      HisCell('Concrete density', '25 kN/m3', 'Inputs C30'),
      HisCell('Slab cover', '20 mm', 'Inputs C32'),
      HisCell('Beam cover', '25 mm', 'Inputs C33'),
      HisCell('Column cover', '25 mm', 'Inputs C34'),
      HisCell('Footing cover', '50 mm', 'Inputs C35'),
      HisCell('Footings', '12, F1 to F12', 'Footings C11:C34'),
    ],
    missing: const [
      'The section of each of the twelve columns above the ground group: his '
          'Columns sheet designs three representative positions only (500 x 500, '
          '450 x 450, 500 x 500) and applies each to four columns of its type, so '
          'a per-column upper-group section is not stated anywhere in his book.',
      'The footing sizes are his design, not an input: they are carried so his '
          'quantity can be compared with his own pages, and are not used to size '
          'anything here.',
    ],
    hisSummary: const [
      HisCell('Columns concrete', '43.4675 m3', 'Columns E6'),
      HisCell('Columns steel', '4.55165159062885 t', 'Columns G6'),
      HisCell('Footings RC', '56.80584 m3', 'Footings G6'),
      HisCell('Footings plain', '9.228 m3', 'Footings J6'),
      HisCell('Footings steel', '1.74948695437731 t', 'Footings M6'),
      HisCell('Footing plan area', '79.56 m2', 'Footings D6'),
      HisCell('Excavation', '180.9 m3', 'Footings A8'),
      HisCell('Backfill', '112.87333 m3', 'Footings D8'),
      HisCell('Footing formwork', '87.3936 m2', 'Footings G8'),
      HisCell('Reinforced concrete, net', '285.58584 m3', 'BOQ D15'),
      HisCell('Steel, net', '25.7047976835617 t', 'BOQ D32'),
      HisCell('Steel, with wastage', '27.7611814982466 t', 'BOQ D33'),
    ],
    staleSummaryCells: const [
      'Columns K5/K6 prints 24 numeric failures; his own status column gives 6, '
          'the six active blocks, and all six say the numerical checks pass and '
          'only the fire cover fails. The count is cached from an earlier state.',
      'Columns O6 prints "18 x 500 | 3 x 450 | 2 x 400 | 1 x 350"; it counts the '
          'eighteen inactive rows of the table, so it is not a description of his '
          'twelve columns. The six active blocks are four at 500 and two at 450.',
      'Footings A6 prints 12 footings and the sheet carries twelve active rows, '
          'F1 to F12, so that one agrees with its rows.',
    ],
  );
}
