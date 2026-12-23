import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/system/tokens.dart';
import 'project_store.dart';
import 'l10n.dart';
import 'number_input.dart';

// A project, from nothing, with no workbook anywhere in the path.
//
// The numbers it opens on are his own building: three bays of 5 m one way, two
// of 6 m the other, five floors, 3.1 m storey, and the 12.853 kN/m2 the Loads
// screen computes. They are a starting point, labelled as one, and every field
// is his to change before he saves.
class NewProjectScreen extends StatefulWidget {
  const NewProjectScreen({super.key, this.store});

  /// The store the project is written to. The Projects screen passes its own;
  /// everywhere else the app's store is used.
  final ProjectStore? store;

  @override
  State<NewProjectScreen> createState() => _NewProjectScreenState();
}

class _NewProjectScreenState extends State<NewProjectScreen> {
  // Empty, not pre-filled: typing into a field that already says
  // "مشروع جديد" appended to it and the project came out as
  // "فيلا٢٠٢٦مشروع جديد". A hint says what the field is for; the value is his.
  final _name = TextEditingController();
  final _xSpans = TextEditingController(text: '5, 5, 5');
  final _ySpans = TextEditingController(text: '6, 6');
  final _floors = TextEditingController(text: '5');
  final _storey = TextEditingController(text: '3.1');
  final _load = TextEditingController(text: '12.853');
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _xSpans, _ySpans, _floors, _storey, _load]) {
      c.dispose();
    }
    super.dispose();
  }

  List<double> _spans(String text) => text
      .split(RegExp(r'[,\s]+'))
      .where((s) => s.trim().isNotEmpty)
      .map((s) => parseNumber(s) ?? 0)
      .where((v) => v > 0)
      .toList();

  Future<void> _create() async {
    final name = _name.text.trim();
    final xs = _spans(_xSpans.text);
    final ys = _spans(_ySpans.text);
    final floors = parseNumber(_floors.text);
    final storey = parseNumber(_storey.text);
    final load = parseNumber(_load.text);
    if (name.isEmpty) {
      setState(() => _error = 'The project needs a name.');
      return;
    }
    if (xs.isEmpty || ys.isEmpty) {
      setState(
        () => _error = 'The grid needs at least one span in each direction.',
      );
      return;
    }
    if (floors == null || floors < 1 || storey == null || storey <= 0) {
      setState(
        () => _error =
            'Floors and the storey height are needed, and both are positive.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final store = widget.store;
    final Project p;
    try {
      p = store == null
          ? await AppState.instance.createProject(
              name: name,
              xSpans: xs,
              ySpans: ys,
              floors: floors.round(),
              storeyHeightM: storey,
              designLoadKnm2: load ?? 12.853,
            )
          : await store.createWithGeometry(
              name: name,
              xSpans: xs,
              ySpans: ys,
              floors: floors.round(),
              storeyHeightM: storey,
              designLoadKnm2: load ?? 12.853,
            );
    } catch (e) {
      // A write that fails must say so and give the button back. Without this
      // the screen sat on 'Saving...' with no message and no way forward, which
      // is what "I cannot add a project" looks like from the outside.
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = trf('Could not save the project: {0}', ['$e']);
      });
      return;
    }
    if (store != null) AppState.instance.project = p;
    if (!mounted) return;
    Navigator.of(context).pop<Project>(p);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        title: Text(tr('New project')),
      ),
      // The button is pinned under the list, not the last item in it: with the
      // keyboard up and the font large the form is taller than the screen, and
      // a create button at the end of the scroll is a button he never sees. "I
      // cannot add a project" is what that reads as.
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(Space.lg),
              children: [
                Text(
                  tr('A project with no file behind it'),
                  style: Type.body(p),
                ),
                const SizedBox(height: Space.xs),
                Text(
                  tr(
                    // The values are not repeated here. They are in the fields right
                    // below, and a sentence that lists them goes false the moment he
                    // edits one: it said "three bays of 5 m" over a field he had just
                    // changed to four.
                    'These are his building\'s own numbers, filled in below: the bays he measured, the floors, the storey height, and the areal load the Loads screen computes. They are a starting point, not a claim about your building. Change any of them.',
                  ),
                  style: Type.caption(p),
                ),
                const SizedBox(height: Space.lg),
                _field(p, tr('Project name'), _name, 'text'),
                _field(p, tr('Bays along X, metres'), _xSpans, 'spans'),
                _field(p, tr('Bays along Y, metres'), _ySpans, 'spans'),
                _field(p, tr('Floors'), _floors, 'number'),
                _field(p, tr('Storey height, metres'), _storey, 'decimal'),
                _field(p, tr('Design load, kN/m²'), _load, 'decimal'),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: Text(
                      _error!,
                      style: Type.caption(p).copyWith(color: p.error),
                    ),
                  ),
                const SizedBox(height: Space.md),
                Text(
                  tr(
                    'Nothing here is sent anywhere and no workbook is read. The project is a JSON file in the app\'s own folder, named after the project.',
                  ),
                  style: Type.caption(p),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
            child: FilledButton(
              onPressed: _saving ? null : _create,
              style: FilledButton.styleFrom(
                backgroundColor: p.brand,
                foregroundColor: p.background,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                _saving ? tr('Saving…') : tr('Create the project'),
                style: Type.body(p)
                    .copyWith(fontWeight: FontWeight.w700, color: p.background),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(Palette p, String label, TextEditingController c, String kind) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Type.caption(p)),
          const SizedBox(height: 4),
          TextField(
            controller: c,
            keyboardType: kind == 'text' || kind == 'spans'
                ? TextInputType.text
                : const TextInputType.numberWithOptions(decimal: true),
            style: Type.value(p).copyWith(fontSize: 15),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: Space.sm,
                vertical: Space.sm,
              ),
              filled: true,
              fillColor: p.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.control),
                borderSide: BorderSide(color: p.border),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
