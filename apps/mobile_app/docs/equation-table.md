# The equation table the sheet exporter takes

Every chart in the Charts tab prints the arithmetic behind it: the symbol, the
equation, the same equation with the project's numbers in it, the result, the
unit and where the equation comes from. The same rows are exposed as data so the
app's A4 sheet exporter can print them without re-deriving anything.

`lib/equation_rows.dart`

```dart
class EquationRow {
  final String symbol;        // 'M_u'
  final String equation;      // 'f_cd b_f x (d − x/2)'
  final String substitution;  // '13.40 × 650 × 18.5 × (455 − 9.3) / 10⁶'
  final String result;        // '80.0'
  final String unit;          // 'kN·m'   ('' on a ratio)
  final String source;        // 'ECP 203 cl. 6-4-7-b, p.6-55'
  String get line;            // the whole row as one string
  Map<String, String> toMap();// the six columns, in the exporter's order
}

List<Map<String, String>> equationTable(List<EquationRow> rows);
String equationTableCsv(List<EquationRow> rows);  // header + one line per row
```

Builders, one per chart:

| builder | rows |
| --- | --- |
| `columnDiagramRows(curve:, mKNm:, nKN:)` | f_cd, f_yd, A_s, p_cap, c, N(c), M_cap(N), u_N, u_M |
| `biaxialRows(contour:, bMm:, hMm:, fcu:)` | β, M_0x, M_0y, M_eq,x, M_eq,y, u |
| `beamFlexureRows(curve:, point:)` | f_cd, f_yd, x, M_u, A_s,min, A_s,max, u_M |
| `beamShearRows(curve:, demandKN:, spacingMm:)` | q_cu, V_c, q_umax, V_umax, A_sv, V_s, V, q_u |
| `wallDiagramRows(wall:, config:, interaction:, design:)` | A_c, A_s, k, P_u (6-56), then the column rows |
| `steelCeilingRow(steelPct:, maxPct:)` | ρ_max |

## What the source column says

A citation is written only where the clause was read. Everything else says so
on the page rather than leaving the reader to assume the code was checked:

- `ECP 203 cl. 6-4-7-b, p.6-55` — the steel ceiling, read verbatim.
- `ECP 203 Eq 6-56, p.6-61` — the wall's axial capacity, from the wall engine.
- `ECP 203 Eq 4-29 / 4-30, p.4-19 / p.4-21` — q_cu, from the beam guide.
- `ECP 203 Eq 4-27; page UNVERIFIED` — the shear ceiling.
- `ECP 203 flexure; clause number UNVERIFIED` — the flexural relation.
- `UNVERIFIED: 0.67 f_cu/1.5 and f_y/1.15, clause not checked` — the factors.
- `office rule: his sheet` / `office rule: the sheet's DG-DL section model, swept`.

## Two rules the rows keep

1. **One state, one number.** Every result is read off the object the chart was
   drawn from. The column's moment is printed once, as the diagram's own read at
   that axial, because a second closed form at the solved depth came to a
   different last digit. `test/equation_rows_test.dart` holds that.
2. **No infinity, no NaN.** A point past the axial capacity prints words
   (`nothing to divide by`), not a division.

## Not this branch's job

Building the PDF. The exporter owns the page; these are the rows it prints.
