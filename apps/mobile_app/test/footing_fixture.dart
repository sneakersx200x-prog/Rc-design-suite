// The workbook's own footing case, for tests only.
//
// It used to live in the footing engine as a const with 250 kPa and 30/400 in
// it, named as the sample's rather than as a default - and it was still a
// building in lib that every test designed against. The engine takes its config
// from the project now, so the sample belongs to the tests that need it.

import 'package:astruct/footing_engine.dart';

import 'footing_fixture.dart';

/// The reference case's own config, named so nothing can mistake it for a
/// default: 250 kPa and 30/400 are what his workbook's project carried, and the
/// ratio is the division its loads gave. A project reads its own; this is the
/// parity sample's, and it says so.
const FootingsConfig sampleFootingsConfig = FootingsConfig(
  qAllow: 250,
  // The sheet's own founding depth, named here as the sample's: the parity
  // numbers (F1 at 714) are computed at it, and it is not a default the app
  // falls back to.
  foundingDepth: 1.5,
  fcu: 30,
  fy: 400,
  serviceRatio: 1.44496908375492,
);

FootingsDesign sampleFootings([FootingsConfig config = sampleFootingsConfig]) =>
    FootingsDesign(config, [
      FootingInput(
        code: 'F1',
        type: FootingType.of(3),
        puKN: 1041.055854985,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 31.254114583,
        myKNm: 50.164336458,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F2',
        type: FootingType.of(2),
        puKN: 1879.864863386,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 42.296959426,
        myKNm: 42.296959426,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F3',
        type: FootingType.of(3),
        puKN: 1041.055854985,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 31.254114583,
        myKNm: 50.164336458,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F4',
        type: FootingType.of(2),
        puKN: 1648.087902612,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 37.081977809,
        myKNm: 61.074947917,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F5',
        type: FootingType.of(1),
        puKN: 2633.752911597,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 65.843822790,
        myKNm: 65.843822790,
        dowelCount: 10,
      ),
      FootingInput(
        code: 'F6',
        type: FootingType.of(2),
        puKN: 1648.087902612,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 37.081977809,
        myKNm: 61.074947917,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F7',
        type: FootingType.of(2),
        puKN: 1648.087902612,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 37.081977809,
        myKNm: 61.074947917,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F8',
        type: FootingType.of(1),
        puKN: 2633.752911597,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 65.843822790,
        myKNm: 65.843822790,
        dowelCount: 10,
      ),
      FootingInput(
        code: 'F9',
        type: FootingType.of(2),
        puKN: 1648.087902612,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 37.081977809,
        myKNm: 61.074947917,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F10',
        type: FootingType.of(3),
        puKN: 1041.055854985,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 31.254114583,
        myKNm: 50.164336458,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F11',
        type: FootingType.of(2),
        puKN: 1879.864863386,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 42.296959426,
        myKNm: 42.296959426,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F12',
        type: FootingType.of(3),
        puKN: 1041.055854985,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 31.254114583,
        myKNm: 50.164336458,
        dowelCount: 8,
      ),
    ]);

/// His twelve footings, exactly as his Footings sheet carries them (rows 11 to
/// 34 of build b432: columns E, F, G, H, I and AP).
///
/// These are the reference case, not the model's footings. The axial the app
/// hands a column today is not his axial, so a footing sized from the model
/// comes out at about half his area, and a sheet of those would be worse than no
/// sheet. This set is what the engine reproduces his summary from: 79.56 m2,
/// 56.806 m3 reinforced, 9.228 m3 plain, 1.749 t, 180.9 m3 excavation,
/// 112.873 m3 backfill, 87.394 m2 formwork, 0.442 of the plan.
FootingsDesign hisFootings([FootingsConfig config = sampleFootingsConfig]) =>
    FootingsDesign(config, [
      FootingInput(
        code: 'F1',
        type: FootingType.of(3),
        puKN: 949.7414,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 54.2347,
        myKNm: 80.3542,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F2',
        type: FootingType.of(2),
        puKN: 1997.8182,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 63.1329,
        myKNm: 44.9509,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F3',
        type: FootingType.of(3),
        puKN: 949.7414,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 53.8278,
        myKNm: 80.3542,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F4',
        type: FootingType.of(2),
        puKN: 1632.8653,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 40.8216,
        myKNm: 100.683,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F5',
        type: FootingType.of(1),
        puKN: 2872.9026,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 71.8226,
        myKNm: 71.8226,
        dowelCount: 12,
      ),
      FootingInput(
        code: 'F6',
        type: FootingType.of(2),
        puKN: 1632.8653,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 40.8216,
        myKNm: 100.683,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F7',
        type: FootingType.of(2),
        puKN: 1632.8653,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 40.8216,
        myKNm: 100.496,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F8',
        type: FootingType.of(1),
        puKN: 2865.0276,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 71.6257,
        myKNm: 71.6257,
        dowelCount: 12,
      ),
      FootingInput(
        code: 'F9',
        type: FootingType.of(2),
        puKN: 1632.8653,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 40.8216,
        myKNm: 100.496,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F10',
        type: FootingType.of(3),
        puKN: 949.7414,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 54.2347,
        myKNm: 80.3274,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F11',
        type: FootingType.of(2),
        puKN: 1988.8932,
        columnBMm: 450.0,
        columnHMm: 450.0,
        mxKNm: 64.0633,
        myKNm: 44.7501,
        dowelCount: 8,
      ),
      FootingInput(
        code: 'F12',
        type: FootingType.of(3),
        puKN: 949.7414,
        columnBMm: 500.0,
        columnHMm: 500.0,
        mxKNm: 53.8278,
        myKNm: 80.3274,
        dowelCount: 8,
      ),
    ]);
