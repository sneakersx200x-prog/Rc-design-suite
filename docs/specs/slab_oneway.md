# Module spec: solid one-way slab

Status: **DRAFT, incomplete.** Written from `build280-c9e52218.xlsx`, sheet `البلاطات Slabs`.
Nothing here is implemented yet except the summary chain shown in the app's first screen.
Every equation is transcribed from the workbook formula text and its label from column A of
the same row. Where a clause has not been checked against the printed code, the spec says so.

## 1. Purpose

Design one-way solid slab panels: thickness, load, effective depth, minimum and required
reinforcement, bar selection, and the durability (cover) verdict.

## 2. Code basis

ECP 203-2025. The sheet cites Table 4-10 (span/depth ratio) in `I13` and the durability
tables behind `Inputs!C1886`. Clause-level verification per equation is **not done**, so
every output in the engine carries `codeVerified: false` until it is.

## 3. Inputs

| Input | Workbook source | Value in build280 | Unit |
|---|---|---|---|
| Slab system | `sys_sel` (`Inputs!C133` = 1) | Solid (مصمتة) | enum |
| fcu | `Inputs!C27` | 30 | MPa |
| fy | `Inputs!C28` | 400 | MPa |
| Clear cover, slab | `cov_s` = `Inputs!C32` | 20 | mm |
| Main bar diameter | `d_s` = `Inputs!C37` | 12 | mm |
| Secondary bar diameter | `d_rb` = `Inputs!C38` | 8 | mm |
| Fire period | `Inputs!C1877` | 2 | h |
| Slab type for durability | `Inputs!D1877` | 1 | enum |
| Aggregate type for durability | `Inputs!E1877` | 2 | enum |
| Required cover for that period | `Inputs!C1886` | 25 in build283; blank in build280 | mm |
| Thickness override | `t_ovr` | 0 | mm |
| Span, per panel | `G24`, `H24` | 5, 6 | m |

## 4. Design summary chain (labels read from column A, formulas from column I)

| Cell | Label as written in the sheet | Formula as found | Value |
|---|---|---|---|
| I5 | النظام المختار \| Selected system | `sys_sel` | Solid |
| I6 | أقصى سمك مطلوب من البحور (مم) \| Max thickness required (mm) | `MAX(Slabs!$U$24:$U$59)` | 134.5287 mm |
| I7 | سمك فلات مبدئي (مم) \| Preliminary flat thickness | `CEILING(MAX(t_fs_min,t_req_max),t_round)` | 180 mm |
| I8 | حمل مبدئي للاختراق kN/m² (×1.10) \| Preliminary load for punching | `1.1*(lf_D*(g_conc*t0_flat/1000 + fs_drop_i*fs_dt/1000*g_conc/9 + MAX(sdl_f,sdl_r)) + lf_L*MAX(ll_val,roof_ll))` | 15.6783 kN/m² |
| I9 | أكبر مساحة بلاطة m² \| Max panel area | `MAX(Slabs!$L$24:$L$59)` | 30 m² |
| I10 | سمك مطلوب للاختراق (مم) \| Thickness required for punching | `MAX(0,(-fs_c+SQRT(fs_c^2+beta_int*w0_flat*A_pan_max*1000/(qcup*...` | 182.7281 mm |
| I11 | السمك المعتمد للبلاطة / الارتفاع الكلي للهوردي (مم) \| Adopted slab thickness | `CHOOSE(sys_i, IF(t_ovr>0,t_ovr,CEILING(MAX(t_s_min,t_req_max),t_round)), ...)` | 140 mm |
| I12 | ارتفاع بلوك هوردي موصى به (مم) \| Recommended block height | `CEILING(MAX(0,t_req_max-hb_t),20)` | 80 mm |
| I13 | فحص السمك \| Thickness check | REVIEW guard on Table 4-10 span/depth domain, then OK | ✓ OK |
| M13 | cover verdict (no label; result string) | `IF(NOT(ISNUMBER(Inputs!C1877)),"غير محددة", IF(NOT(ISNUMBER(Inputs!C1886)),"⚠ t"&t_slab, IF(cov_s<Inputs!C1886,"FAIL "&cov_s&"<"&Inputs!C1886&" "&Inputs!C1877&"h","✓")))` | "FAIL 20<25 2h" |
| I14..I16 | design strip width, t | `CHOOSE(sys_i,1000,hb_W+hb_r,1000,wf_sp)` etc. | 1000, 1000, 140 |
| I17 | (effective depth) | `t_slab-cov_s-d_s/2` | 115 mm |
| I18 | (d_u1) | `d_u1-CHOOSE(sys_i,d_s,d_rb,d_s,d_rb)` | 105 mm |
| I19 | (minimum steel) | `MAX(0.6*1000*d_u1/fy, 0.0015*1000*t_slab, sl_k*1000*d_u1/fy, rho_s*1000*t_slab)` | 210 mm²/m |
| I20, I21 | bar areas | `PI()*d_s^2/4` = 78.54, `PI()*d_rb^2/4` = 113.10 | mm² |

**Correction recorded after review.** An earlier draft of this spec labelled `I6` as the
largest panel dimension and `I7` as the required thickness. Both labels were invented. The
sheet's own labels are *max thickness required* and *preliminary flat thickness*. The chain
is coherent as it stands: required 134.53 mm from the spans, adopted 140 mm from `CEILING` of
it, and the flat system's 180 mm sitting beside it as a separate branch. A careless port
would have put 180 mm or the punching load 15.6783 kN/m² into a solid slab design.

## 5. Panel table (rows 24..59)

Per panel: spans `G`, `H`; `I24 = IF(D24=1,MIN(G24,H24),0)`; `J24 = MAX(G,H)`;
`K24 = J24/I24` (aspect); `L24 = G24*H24` (area); `M24` short/long direction;
`N24`,`O24` edge-continuity counts; `P24 = CHOOSE(N24*3+O24+1,1,2,5,3,4,7,6,8,9)` panel type;
`Q24 = 4-N24-O24`.

**Not yet extracted:** the moment coefficient block and the reinforcement selection for each
panel (columns R..U, rows 25..59). The spec is not complete without it.

## 6. Outputs

Thickness (mm), the punching load and punching thickness as separate quantities, `d` (mm),
`d1` (mm), `As,min` (mm²/m), `As,req` (mm²/m), bar spacing (mm), bar count, cover verdict,
and a per-panel table.

## 7. Failure and warning states

- `⚠ t<t_slab>` when the required cover cell is not a number (the D1 defect shape).
- `FAIL <cov_s><<required> <period>h` when cover is short, as in M13 today.
- `⚠ REVIEW | Table 4-10 span/depth ratio outside domain` when span > 6 m (`I13`).
- `غير محددة` when the fire period is not numeric.
- `REVIEW` in the engine wherever a branch is not transcribed (fy ≤ 280 in `rho_s`, slab
  type 2 in the durability table). Never a silent number.

## 8. Limitations to state in the UI

- One-way solid only. Two-way, flat and hollow-block live behind `sys_i` in the same sheet
  and are not part of this module.
- The slab has no crack-width check, while the pile cap does. That asymmetry is in the
  workbook and must not be silently "fixed" during migration.
- The punching check reads as dashes on a solid slab because it is only live for the flat
  system. A system change must invalidate the previous verdict, not re-render it. Showing a
  stale verdict from the previous system is the same class of defect as the Beams pass
  switch (D6).
- `As,min` uses the sheet's `d_u1` (d less one bar diameter), not `d`. That is what the
  formula does and it must not be "tidied" to `d`.

## 9. Golden cases (to be read in Excel, not yet captured)

| # | Set | Read |
|---|---|---|
| 1 nominal | nothing (build280 defaults) | Slabs!I5, I6, I7, I8, I9, I10, I11, I12, I13, I17, I18, I19, I20, I21, M13, and rows 24..29 of I..U |
| 2 minimum | Inputs!C27 = 20 | same cells |
| 3 maximum | Inputs!C27 = 45 | same cells |
| 4 boundary | first panel long span = 6.00 m | Slabs!I13 plus the same cells |
| 5 invalid | clear Inputs!C1877 | Slabs!M13, Slabs!I13 |
| 6 failure | cov_s = 15 | Slabs!M13, Slabs!I17 |

Per-output tolerances: thickness 0 mm, loads 1e-6 kN/m², areas 0.1 mm²/m, verdicts exact
string. No global tolerance.
