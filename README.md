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

## Release build

The APK is built by GitHub Actions (`.github/workflows/apk2.yml`) with
`flutter build apk --release`: one universal APK, `app-release.apk`, no ABI
split, so there is a single file to install.

Signing uses the project key `apps/mobile_app/android/app/rc-release.jks`
(alias `rc`), so every build has the same signing identity and an update
installs over the previous build. Android refuses an update signed with a
different key, which is why the key is fixed rather than regenerated per build.

**This key is a development key.** Its password sits in
`apps/mobile_app/android/app/build.gradle.kts`, and the keystore is committed
with the project. That is acceptable only while this repository is private. If
the repository is ever made public, or the app is ever published to Google Play,
both the keystore and its password must be replaced, and a Play release needs
its own upload key with Play App Signing.

## Non-negotiable rules

1. The reference workbook is never modified.
2. No code value is invented. Where a clause is not verified the function
   returns `REVIEW` with the reason, and the UI shows it.
3. A calculation is never reported as PASS unless it was computed and checked.
4. Units are SI internally; display units are converted at the edge.
