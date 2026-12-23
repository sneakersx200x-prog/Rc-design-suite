import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_scaffold.dart';
import 'design/sheet_stored_values.dart';
import 'design/slab_drawings.dart';
import 'design/tokens.dart';
import 'design/widgets.dart';
import 'panel_screen.dart';
import 'slabs_screen.dart';
import 'slab_engine.dart';
import 'l10n.dart';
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
  final _cover = TextEditingController(
    text: AppState.instance.text('slab', 'cover', 20),
  );
  final _db = TextEditingController(
    text: AppState.instance.text('slab', 'barDia', 10),
  );
  final _t = TextEditingController(
    text: AppState.instance.text('slab', 'thickness', 140),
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
    final stored = AppState.instance.text('slab', 'thickness', 140);
    // Only when the stored number differs from what this field says. Rewriting
    // the controller on every change meant the field fought the typist: each
    // keystroke was stored, the store bumped, the text was replaced from the
    // store, and a number typed in Arabic-Indic digits came out as 0 with the
    // whole floor INVALID. The comparison is on the numbers, not the text, so
    // "140" and "140.0" and "١٤٠" are the same value and nothing is replaced.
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
  String get _word {
    final r = _inputs.results;
    if (r.any((e) => e.state == Verification.invalid)) return 'INVALID';
    if (r.any((e) => statusKindOf(e.value) == MStatusKind.fail)) return 'FAIL';
    if (r.any((e) => e.state == Verification.review)) return tr('REVIEW');
    return tr('NUMERIC');
  }

  Color get _wordColor {
    final r = _inputs.results;
    if (r.any((e) => e.state == Verification.invalid)) return context.palette.fail;
    if (r.any((e) => statusKindOf(e.value) == MStatusKind.fail)) {
      return context.palette.fail;
    }
    if (r.any((e) => e.state == Verification.review)) return context.palette.review;
    return const Color(0xFF8CA0B8);
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: tr('Slabs'),
      subtitle: tr('PANELS, THEN THE ONE-WAY DESIGN'),
      stateWord: _word,
      stateColor: _wordColor,
      // One screen for the slabs. The first tab is every bay in the model, with
      // the one thickness the floor is built to; the three after it are the
      // solid-slab design for the panel being designed. There used to be two
      // screens here, and two ways to reach a slab number.
      tabs: [tr('PANELS'), tr('GEOMETRY'), tr('MATERIALS'), tr('RESULTS')],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        ...switch (_tab) {
          0 => const [SlabPanelList()],
          1 => _geometry(),
          2 => _materials(),
          _ => _results(),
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
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11,
              height: 1.5,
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
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          height: 1.4,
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
        onChanged: (v) => _touch('cover', v),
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
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          height: 1.4,
          color: context.palette.muted,
        ),
      ),
    ];
  }

  List<Widget> _results() {
    final results = _inputs.results;
    return [
      // The panel's own row in his workbook, read as stored. Shown above the
      // engine's numbers so the sheet's words are never mistaken for the app's.
      const SheetStoredValues(
        sheet: 'البلاطات Slabs',
        row: 24,
        refs: ['F', 'G', 'H', 'L', 'AL', 'AQ', 'AR', 'AS', 'AT', 'BL'],
        labels: {
          'F': 'Panel',
          'G': 'Lx',
          'H': 'Ly',
          'L': 'fcu',
          'AL': 'Status',
          'AQ': 'Mark 1',
          'AR': 'Mark 2',
          'AS': 'Mark 3',
          'AT': 'Mark 4',
          'BL': 'Review sentence',
        },
      ),
      const SizedBox(height: 18),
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
            side: BorderSide(color: context.palette.fill.withValues(alpha: 0.25)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            tr('Panel table'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 12,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    ];
  }
}
