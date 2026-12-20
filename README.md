# RC Design Suite — Professional Edition

Cross-platform structural design application, rebuilt from the Excel workbook
`build280-c9e52218.xlsx` (RC Design Suite). Egyptian code only: **ECP 203-2025**,
with the previous edition as fallback where 2025 is silent. No ACI, no AISC.

Status: **Milestone 1 complete, Milestone 2 in progress.** Nothing here is
verified for final design.

## Layout

```
packages/engineering_units   dimension-safe quantities, SI internally
packages/engineering_core    ECP 203-2025 material properties, anchorage, result model
packages/validation          input validation that refuses rather than clamps
packages/rc_engine           member design engines (interface + not-migrated stub)
packages/foundation_engine   footings and pile caps (interface)
packages/structural_analysis continuous beams (interface)
packages/formula_library     code formula registry (interface)
packages/visualization       diagram geometry (interface)
packages/reporting           PDF/XLSX output (interface)
packages/local_database      offline project store (interface)
packages/licensing           offline licence verification (interface)
docs/analysis                Milestone 1 workbook inventory
```

## Run the tests

```
dart pub get
cd packages/engineering_units && dart test
cd ../engineering_core && dart test
```

## Non-negotiable rules

1. The reference workbook is never modified.
2. No code value is invented. Where a clause is not verified the function
   returns `REVIEW` with the reason, and the UI shows it.
3. A calculation is never reported as PASS unless it was computed and checked.
4. Units are SI internally; display units are converted at the edge.
