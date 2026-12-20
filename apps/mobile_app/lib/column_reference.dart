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

  /// The larger of the two printed ratios. His sheet prints them separately and
  /// never combines them; this is the same derived number his reference labels
  /// DERIVED.
  double get governing => axialUtil > bendingUtil ? axialUtil : bendingUtil;
}

const columnReference = <ColumnReferenceRow>[
  ColumnReferenceRow(code: 'C1-G1', b: 450.0, h: 450.0, pu: 1041.1, mx: 62.5, my: 100.3, axialUtil: 0.5912, bendingUtil: 0.3691,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C1-G2', b: 450.0, h: 450.0, pu: 403.6, mx: 62.5, my: 100.3, axialUtil: 0.9182, bendingUtil: 0.9893,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C2-G1', b: 450.0, h: 450.0, pu: 1879.9, mx: 72.5, my: 0.0, axialUtil: 0.925, bendingUtil: 0.4709,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C2-G2', b: 400.0, h: 400.0, pu: 723.4, mx: 72.5, my: 0.0, axialUtil: 0.801, bendingUtil: 0.5776,
      rebar: '6Φ16', asProvided: 1206.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C3-G1', b: 450.0, h: 450.0, pu: 1041.1, mx: 62.5, my: 100.3, axialUtil: 0.5912, bendingUtil: 0.3691,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C3-G2', b: 450.0, h: 450.0, pu: 403.6, mx: 62.5, my: 100.3, axialUtil: 0.9182, bendingUtil: 0.9893,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C4-G1', b: 450.0, h: 450.0, pu: 1648.1, mx: 0.0, my: 122.1, axialUtil: 0.8109, bendingUtil: 0.4879,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C4-G2', b: 450.0, h: 450.0, pu: 639.0, mx: 0.0, my: 122.1, axialUtil: 0.8172, bendingUtil: 0.8634,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C5-G1', b: 500.0, h: 500.0, pu: 2633.8, mx: 0.0, my: 0.0, axialUtil: 0.9218, bendingUtil: 0.6808,
      rebar: '10Φ16', asProvided: 2011.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C5-G2', b: 300.0, h: 300.0, pu: 1000.6, mx: 0.0, my: 0.0, axialUtil: 0.9553, bendingUtil: 0.914,
      rebar: '4Φ16', asProvided: 804.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C6-G1', b: 450.0, h: 450.0, pu: 1648.1, mx: 0.0, my: 122.1, axialUtil: 0.8109, bendingUtil: 0.4879,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C6-G2', b: 450.0, h: 450.0, pu: 639.0, mx: 0.0, my: 122.1, axialUtil: 0.8172, bendingUtil: 0.8634,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C7-G1', b: 450.0, h: 450.0, pu: 1648.1, mx: 0.0, my: 122.1, axialUtil: 0.8109, bendingUtil: 0.4879,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C7-G2', b: 450.0, h: 450.0, pu: 639.0, mx: 0.0, my: 122.1, axialUtil: 0.8172, bendingUtil: 0.8634,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C8-G1', b: 500.0, h: 500.0, pu: 2633.8, mx: 0.0, my: 0.0, axialUtil: 0.9218, bendingUtil: 0.6808,
      rebar: '10Φ16', asProvided: 2011.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C8-G2', b: 300.0, h: 300.0, pu: 1000.6, mx: 0.0, my: 0.0, axialUtil: 0.9553, bendingUtil: 0.914,
      rebar: '4Φ16', asProvided: 804.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C9-G1', b: 450.0, h: 450.0, pu: 1648.1, mx: 0.0, my: 122.1, axialUtil: 0.8109, bendingUtil: 0.4879,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C9-G2', b: 450.0, h: 450.0, pu: 639.0, mx: 0.0, my: 122.1, axialUtil: 0.8172, bendingUtil: 0.8634,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C10-G1', b: 450.0, h: 450.0, pu: 1041.1, mx: 62.5, my: 100.3, axialUtil: 0.5912, bendingUtil: 0.3691,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C10-G2', b: 450.0, h: 450.0, pu: 403.6, mx: 62.5, my: 100.3, axialUtil: 0.9182, bendingUtil: 0.9893,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C11-G1', b: 450.0, h: 450.0, pu: 1879.9, mx: 72.5, my: 0.0, axialUtil: 0.925, bendingUtil: 0.4709,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C11-G2', b: 400.0, h: 400.0, pu: 723.4, mx: 72.5, my: 0.0, axialUtil: 0.801, bendingUtil: 0.5776,
      rebar: '6Φ16', asProvided: 1206.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C12-G1', b: 450.0, h: 450.0, pu: 1041.1, mx: 62.5, my: 100.3, axialUtil: 0.5912, bendingUtil: 0.3691,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
  ColumnReferenceRow(code: 'C12-G2', b: 450.0, h: 450.0, pu: 403.6, mx: 62.5, my: 100.3, axialUtil: 0.9182, bendingUtil: 0.9893,
      rebar: '8Φ16', asProvided: 1608.0, tieMiddle: 200, tieEnd: 100, status: 'REVIEW: cover 25 < 40 mm for 2 h (Table 2-28, p 2-41)'),
];
