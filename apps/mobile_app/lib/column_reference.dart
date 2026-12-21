// His columns, as his reference file prints them.
//
// Twenty-four live rows from build374, one per column and storey group, with
// the numbers his Columns sheet prints. They are stored here so the app can
// show his value beside its own without his workbook open: the workbook is the
// yardstick, not a dependency.
//
// Nothing here is computed. It is his print, kept verbatim, and the columns
// test file holds eight of these rows against the engine's own arithmetic.
//
// The rows are NOT matched to the app's own columns by code. His C8 and the
// app's C8 are different columns: his numbering runs across his 5 by 5 site
// grid and the app's across its 4 by 3 grid, so a name match pairs a 300 x 300
// column with a 500 x 500 one. Until the two numbering schemes are mapped cell
// by cell, these rows are for the tests and for a reference screen, never for a
// side-by-side beside a row they do not belong to.

class ColumnReferenceRow {
  const ColumnReferenceRow({
    required this.code,
    required this.b,
    required this.h,
    required this.pu,
    required this.mx,
    required this.my,
    required this.axialUtil,
    required this.bendingUtil,
    required this.rebar,
    required this.asProvided,
    required this.tieMiddle,
    required this.tieEnd,
    required this.status,
  });
  final String code;
  final double b, h, pu, mx, my, axialUtil, bendingUtil, asProvided;
  final String rebar;
  final int tieMiddle, tieEnd;
  final String status;

  /// His equivalent moments, after the slenderness amplification. The raw
  /// moment columns in his file are zero on some columns where these are not,
  /// so the design moment is the one compared against.

  /// The larger of the two printed ratios. His sheet prints them separately and
  /// never combines them; this is the same derived number his reference labels
  /// DERIVED.
  double get governing => axialUtil > bendingUtil ? axialUtil : bendingUtil;
}

/// His beam-end moment, per column code: build399 Columns V and W, which are
/// the frame block's envelope over its four pattern cases (Calc rows 14913 and
/// on). It is the beam's own end moment at that support, computed by a
/// continuous-beam three-moment solution, and his design hands it to the
/// column whole. It is a different method from ours, not a different answer to
/// the same question, so it is shown beside our joint moment and never in
/// place of it.
const hisBeamEndMoments = <String, ({double mx, double my})>{
  'C1-G1': (mx: 54.2, my: 80.4),
  'C1-G2': (mx: 86.5, my: 125.1),
  'C2-G1': (mx: 63.1, my: 36.8),
  'C2-G2': (mx: 95.8, my: 50.2),
  'C3-G1': (mx: 53.8, my: 80.4),
  'C3-G2': (mx: 85.8, my: 125.1),
  'C4-G1': (mx: 35.2, my: 100.7),
  'C4-G2': (mx: 51.5, my: 153.0),
  'C5-G1': (mx: 36.2, my: 34.0),
  'C5-G2': (mx: 41.4, my: 35.8),
  'C6-G1': (mx: 26.8, my: 100.7),
  'C6-G2': (mx: 39.1, my: 153.0),
};

/// His section per column code in build399, Columns AP and AQ, which is his
/// current file. The reference table below is a frozen transcription of
/// build374 and its sections are not these, so the card has to show both and
/// say which is which: a block headed "his reference" that prints a section his
/// sheet no longer has is a stale claim, not a fixture.
const hisBuild399Sections = <String, ({double b, double h})>{
  'C1-G1': (b: 500, h: 500),
  'C1-G2': (b: 500, h: 500),
  'C2-G1': (b: 450, h: 450),
  'C2-G2': (b: 450, h: 450),
  'C3-G1': (b: 500, h: 500),
  'C3-G2': (b: 500, h: 500),
  'C4-G1': (b: 500, h: 500),
  'C4-G2': (b: 500, h: 500),
  'C5-G1': (b: 500, h: 500),
  'C5-G2': (b: 400, h: 400),
  'C6-G1': (b: 500, h: 500),
  'C6-G2': (b: 500, h: 500),
};

const columnReference = <ColumnReferenceRow>[
  ColumnReferenceRow(code: 'C1-G1', b: 450.0, h: 450.0, pu: 1041.1, mx: 31.3, my: 75.2, axialUtil: 0.5912, bendingUtil: 0.3691,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C1-G2', b: 450.0, h: 450.0, pu: 403.6, mx: 62.5, my: 150.3, axialUtil: 0.9182, bendingUtil: 0.9893,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C2-G1', b: 450.0, h: 450.0, pu: 1879.9, mx: 42.3, my: 73.8, axialUtil: 0.925, bendingUtil: 0.4709,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C2-G2', b: 400.0, h: 400.0, pu: 723.4, mx: 84.1, my: 14.5, axialUtil: 0.801, bendingUtil: 0.5776,
      rebar: '6Φ16', asProvided: 1206.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C3-G1', b: 450.0, h: 450.0, pu: 1041.1, mx: 31.3, my: 75.2, axialUtil: 0.5912, bendingUtil: 0.3691,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C3-G2', b: 450.0, h: 450.0, pu: 403.6, mx: 62.5, my: 150.3, axialUtil: 0.9182, bendingUtil: 0.9893,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C4-G1', b: 450.0, h: 450.0, pu: 1648.1, mx: 37.1, my: 89.4, axialUtil: 0.8109, bendingUtil: 0.4879,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C4-G2', b: 450.0, h: 450.0, pu: 639.0, mx: 14.4, my: 133.7, axialUtil: 0.8172, bendingUtil: 0.8634,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C5-G1', b: 500.0, h: 500.0, pu: 2633.8, mx: 65.8, my: 113.5, axialUtil: 0.9218, bendingUtil: 0.6808,
      rebar: '10Φ16', asProvided: 2011.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C5-G2', b: 300.0, h: 300.0, pu: 1000.6, mx: 20.0, my: 34.3, axialUtil: 0.9553, bendingUtil: 0.914,
      rebar: '4Φ16', asProvided: 804.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C6-G1', b: 450.0, h: 450.0, pu: 1648.1, mx: 37.1, my: 89.4, axialUtil: 0.8109, bendingUtil: 0.4879,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C6-G2', b: 450.0, h: 450.0, pu: 639.0, mx: 14.4, my: 133.7, axialUtil: 0.8172, bendingUtil: 0.8634,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C7-G1', b: 450.0, h: 450.0, pu: 1648.1, mx: 37.1, my: 89.4, axialUtil: 0.8109, bendingUtil: 0.4879,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C7-G2', b: 450.0, h: 450.0, pu: 639.0, mx: 14.4, my: 133.7, axialUtil: 0.8172, bendingUtil: 0.8634,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C8-G1', b: 500.0, h: 500.0, pu: 2633.8, mx: 65.8, my: 113.5, axialUtil: 0.9218, bendingUtil: 0.6808,
      rebar: '10Φ16', asProvided: 2011.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C8-G2', b: 300.0, h: 300.0, pu: 1000.6, mx: 20.0, my: 34.3, axialUtil: 0.9553, bendingUtil: 0.914,
      rebar: '4Φ16', asProvided: 804.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C9-G1', b: 450.0, h: 450.0, pu: 1648.1, mx: 37.1, my: 89.4, axialUtil: 0.8109, bendingUtil: 0.4879,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C9-G2', b: 450.0, h: 450.0, pu: 639.0, mx: 14.4, my: 133.7, axialUtil: 0.8172, bendingUtil: 0.8634,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C10-G1', b: 450.0, h: 450.0, pu: 1041.1, mx: 31.3, my: 75.2, axialUtil: 0.5912, bendingUtil: 0.3691,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C10-G2', b: 450.0, h: 450.0, pu: 403.6, mx: 62.5, my: 150.3, axialUtil: 0.9182, bendingUtil: 0.9893,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C11-G1', b: 450.0, h: 450.0, pu: 1879.9, mx: 42.3, my: 73.8, axialUtil: 0.925, bendingUtil: 0.4709,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C11-G2', b: 400.0, h: 400.0, pu: 723.4, mx: 84.1, my: 14.5, axialUtil: 0.801, bendingUtil: 0.5776,
      rebar: '6Φ16', asProvided: 1206.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C12-G1', b: 450.0, h: 450.0, pu: 1041.1, mx: 31.3, my: 75.2, axialUtil: 0.5912, bendingUtil: 0.3691,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
  ColumnReferenceRow(code: 'C12-G2', b: 450.0, h: 450.0, pu: 403.6, mx: 62.5, my: 150.3, axialUtil: 0.9182, bendingUtil: 0.9893,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h, جدول ٢-٢٨'),
];
