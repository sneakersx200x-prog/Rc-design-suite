import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/element_status.dart';
import 'design/sheet_scaffold.dart';
import 'design/slab_drawings.dart';
import 'design/tokens.dart';
import 'panel_screen.dart';
import 'slabs_screen.dart';
import 'slab_engine.dart';
import 'l10n.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';
import 'number_input.dart';
import 'app_route.dart';

// ---- solid slab -----------------------------------------------------------
// The numbers are the slab engine's, which is rebuilt in the app and checked
// against the Slabs sheet's cached cells; it is not the evaluator. Every value
// carries the state word the engine gave it and the cell it came from.
class SlabScreen extends StatefulWidget {
  const SlabScreen({super.key});

  @override
  State<SlabScreen> createState() => _SlabScreenState();
}

class _SlabScreenState extends State<SlabScreen> {
  final _fcu = TextEditingController(
    text: AppState.instance.text('slab', 'fcu', 30),
  );
  final _fy = TextEditingController(
    text: AppState.instance.text('slab', 'fy', 400),
  );
  // The cover module's key, not a second key of the slab screen's own: the
  // cover card writes 'cover'/'slab' and every other element reads it there.
  final _cover = TextEditingController(
    text: AppState.instance.text(
      'cover',
      'slab',
      AppState.instance.number('slab', 'cover', 20),
    ),
  );
  final _db = TextEditingController(
    text: AppState.instance.text('slab', 'barDia', 10),
  );
  final _t = TextEditingController(
    text: AppState.instance.slabThicknessTextMm ?? '140',
  );

  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // The thickness is also editable on the slab list. When that value changes
    // while this screen is alive, this screen shows the stored one instead of
    // the number it was built with, which is what made an edit look reverted.
    AppState.instance.valueRevision.addListener(_syncThickness);
  }

  void _syncThickness() {
    if (!mounted) return;
    final stored = AppState.instance.slabThicknessTextMm;
    // Nothing stored is not a number to put in the field: a field he is
    // halfway through typing, or one he emptied, must not be snapped to the
    // app's 140 under his fingers.
    if (stored == null) return;
    // Only when the stored number differs from what this field says. Rewriting
    // the controller on every change meant the field fought the typist: each
    // keystroke was stored, the store bumped, the text was replaced from the
    // store, and a number typed in Arabic-Indic digits came out as 0 with the
    // whole floor INVALID. The comparison is on the numbers, not the text, so
    // "140" and "140.0" and "140" are the same value and nothing is replaced.
    if (parseNumber(_t.text) == parseNumber(stored)) return;
    setState(() => _t.text = stored);
  }

  @override
  void deactivate() {
    // Leaving the screen writes the debounce out, so a value he typed is on
    // disk before he can kill the app.
    AppState.instance.flush();
    super.deactivate();
  }

  @override
  void dispose() {
    AppState.instance.valueRevision.removeListener(_syncThickness);
    for (final c in [_fcu, _fy, _cover, _db, _t]) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => parseNumber(c.text) ?? 0;

  SlabInputs get _inputs => SlabInputs(
    fcu: _v(_fcu),
    fy: _v(_fy),
    cover: _v(_cover),
    barDiameter: _v(_db),
    thickness: _v(_t),
    // The durability leg of cov_s = MAX(durability, fire) comes from the cover
    // card; zero there means the project has not set it, which is not a value.
    durabilityCoverMm: coverInputsFromAppState().durabilityCoverMm > 0
        ? coverInputsFromAppState().durabilityCoverMm
        : null,
  );

  void _touch(String key, String v) {
    // The thickness is the model's one number, not this module's own: the loads
    // compute the slab's self weight from it, and every element under the slab
    // reads it. Written to a key of this screen's own it designed the slab at
    // his number and left the beams, the columns and the footings on 140.
    if (key == 'thickness') {
      AppState.instance.setSlabThicknessMm(parseNumber(v));
      setState(() {});
      return;
    }
    AppState.instance.touch('slab', key, parseNumber(v));
    setState(() {});
  }

  Color _stateColor(Verification v) {
    switch (v) {
      case Verification.codeVerified:
        return MColors.blue500;
      case Verification.definition:
        return MColors.muted;
      case Verification.arithmeticOnly:
        return const Color(0xFF8CA0B8);
      case Verification.review:
        return context.palette.review;
      case Verification.invalid:
        return context.palette.fail;
    }
  }

  /// The word this screen has earned: the worst of what its own numbers say.
  ///
  /// A computed row that says FAIL is a failure of the element, not a note about
  /// where the formula came from, so it outranks a REVIEW. The slab fire cover
  /// is the case that made this necessary: 20 mm against the 25 mm the table
  /// requires at two hours was computed, printed in a row, and read by no
  /// verdict at all.
  /// What the panel list says about itself, once it has been built. On the
  /// PANELS tab the badge is the list's verdict over every bay; on the design
  /// tabs it is the design's own rows. One screen, two subjects, and the badge
  /// names the one in front of the reader instead of averaging them.
  String? _panelWord;
  ElementStatus? _panelStatus;

  ElementStatus get _status => _tab == 0 && _panelStatus != null
      ? _panelStatus!
      : ElementStatus.fromRows(_inputs.results);

  String get _statusWord =>
      _tab == 0 && _panelWord != null ? _panelWord! : _status.label();

  /// The sentence behind the chip: what the word means here, and how many
  /// panels are asking.
  String get _statusHint {
    final full = _statusWord;
    final parts = full.split(' · ');
    final count = parts.length > 1 ? parts[1] : null;
    final word = parts.first;
    if (count == null) {
      return '$word: what a panel asks is written on its own row.';
    }
    return '$word: $count panels still ask something, and what each one asks '
        'is written on its row.';
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      // A value the project has not set is not a design: the strip names it
      // and the state chip reads INVALID INPUT.
      unsetInputs: coverReadinessFromAppState().unset,
      title: tr('Slabs'),
      subtitle: tr('PANELS, THEN THE ONE-WAY DESIGN'),
      // The chip carries one word. The count that used to ride with it
      // ('PARTIAL · 6 of 6') widened the chip until the eyebrow beside it
      // clipped, and an eyebrow that reads 'PANELS, THEN THE ONE-WAY DES…' is
      // worse than a count the reader can find one line down.
      stateWord: _statusWord.split(' · ').first,
      stateHint: _statusHint,
      stateColor: _status.colour(context),
      // One screen for the slabs. The first tab is every bay in the model, with
      // the one thickness the floor is built to; the three after it are the
      // solid-slab design for the panel being designed. There used to be two
      // screens here, and two ways to reach a slab number.
      tabs: [
        tr('PANELS'),
        tr('GEOMETRY'),
        tr('MATERIALS'),
        tr('RESULTS'),
        tr('CHECKS AND TESTS'),
      ],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        ...switch (_tab) {
          0 => [
            SlabPanelList(
              onStatus: (String word, ElementStatus status) {
                if (!mounted) return;
                if (_panelWord == word && _panelStatus == status) return;
                setState(() {
                  _panelWord = word;
                  _panelStatus = status;
                });
              },
            ),
          ],
          1 => _geometry(),
          2 => _materials(),
          3 => _results(),
          _ => [VerificationTab(sheet: slabVerification(_inputs))],
        },
      ],
    );
  }

  List<Widget> _geometry() {
    final i = _inputs;
    return [
      SectionLabel(tr('SECTION'), trailing: 'Slabs!I17'),
      const SizedBox(height: 10),
      // A drawing needs dimensions, and the honest dimensions of an invalid
      // input do not exist. The sketch used to be drawn at a substitute 140 mm
      // whatever was typed, so a floor with no thickness in it still had a
      // section on screen. Now the section is absent and the sentence says
      // which value is missing.
      if (i.isValid)
        Container(
          height: 190,
          decoration: sheetCard(context.palette),
          padding: const EdgeInsets.all(6),
          child: SlabSectionDrawing(
            thicknessMm: i.thickness,
            coverMm: i.cover,
            barDiaMm: i.barDiameter,
            spacingMm: null,
          ),
        )
      else
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: sheetCard(context.palette),
          child: Text(
            tr(
              'No section is drawn until every input is a positive number: the thickness, fcu, fy and the bar diameter.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              height: lineHeight(1.5),
              color: context.palette.muted,
            ),
          ),
        ),
      const SizedBox(height: 6),
      Text(
        tr(
          'Spacing is not calculated on this screen, so the drawing shows the bars without one.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: context.palette.muted,
        ),
      ),
      const SizedBox(height: 18),
      SectionLabel(
        tr('INPUTS'),
        trailing: tr('written to the sheet\'s cells on run'),
      ),
      const SizedBox(height: 10),
      SheetField(
        label: tr('Thickness  t'),
        unit: 'mm',
        controller: _t,
        onChanged: (v) => _touch('thickness', v),
      ),
      SheetField(
        label: tr('Clear cover'),
        unit: 'mm',
        controller: _cover,
        onChanged: (v) {
          AppState.instance.touch('cover', 'slab', parseNumber(v));
          setState(() {});
        },
      ),
      SheetField(
        label: tr('Main bar  db'),
        unit: 'mm',
        controller: _db,
        onChanged: (v) => _touch('barDia', v),
      ),
    ];
  }

  List<Widget> _materials() {
    return [
      SectionLabel(tr('MATERIALS'), trailing: tr('saved with the project')),
      const SizedBox(height: 10),
      SheetField(
        label: tr('Concrete  fcu'),
        unit: 'MPa',
        controller: _fcu,
        onChanged: (v) => _touch('fcu', v),
      ),
      SheetField(
        label: tr('Steel  fy'),
        unit: 'MPa',
        controller: _fy,
        onChanged: (v) => _touch('fy', v),
      ),
      const SizedBox(height: 18),
      SectionLabel(tr('FIXED BY THE SHEET'), trailing: tr('not an input here')),
      const SizedBox(height: 12),
      SheetFixed(label: 'Fire period', value: '2 h', source: 'Inputs!C1877'),
      SheetFixed(label: 'Slab type', value: '1', source: 'Inputs!D1877'),
      SheetFixed(label: 'Aggregate', value: '2', source: 'Inputs!E1877'),
      const SizedBox(height: 8),
      Text(
        tr(
          'These three drive the cover table and are carried from the workbook as they stand, not chosen on this screen.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: context.palette.muted,
        ),
      ),
    ];
  }

  List<Widget> _results() {
    final results = _inputs.results;
    return [
      SectionLabel(tr('RESULTS'), trailing: tr('each with its own cell')),
      const SizedBox(height: 6),
      for (final r in results)
        SheetValue(
          label: englishOnly(r.label),
          value: r.value,
          unit: r.unit,
          source: englishOnly(r.note),
          state: r.state.label,
          stateColor: _stateColor(r.state),
          // A check the engine reports as failing is red; a pass stays neutral,
          // because green is kept for the sheet saying pass itself.
          valueColor: r.value.startsWith('FAIL') ? context.palette.fail : null,
        ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: _inputs.isValid
              ? () => Navigator.of(context).push(
                  appRoute<void>(
                    (_) => Directionality(
                      textDirection: TextDirection.rtl,
                      child: PanelScreen(inputs: _inputs),
                    ),
                  ),
                )
              : null,
          style: OutlinedButton.styleFrom(
            foregroundColor: context.palette.ink,
            side: BorderSide(
              color: context.palette.fill.withValues(alpha: 0.25),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            tr('Panel table'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 12,
              letterSpacing: track(1.4),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ];
  }
}
