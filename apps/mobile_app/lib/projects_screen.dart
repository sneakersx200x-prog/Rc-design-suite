// The project manager, on the same sheet language as the module screens.
//
// A project holds the numbers the user typed and nothing else: the results are
// recomputed from the engines every time the screen opens, so a saved project
// can never carry a stale answer. The workbook stays the reference for every
// number, and the second tab says so in plain words rather than in a footnote.

import 'package:material_ui/material_ui.dart';

import 'design/sheet_dialog.dart';
import 'design/sheet_scaffold.dart';
import 'design/system/tokens.dart';
import 'design/tokens.dart';
import 'app_state.dart';
import 'new_project_screen.dart';
import 'project_store.dart';
import 'l10n.dart';
import 'app_route.dart';

/// Whether a project row opens by tapping the card, or by an OPEN button.
///
/// The OPEN button takes the full width of the card, which costs about two rows
/// of the list on a 360 pt phone. The card that can be tapped gives that space
/// back. He has not chosen yet; the answer is this one constant, and the test
/// can ask for either without touching the screen.
const bool kProjectCardOpens = bool.fromEnvironment(
  'PROJECT_CARD_OPENS',
  defaultValue: true,
);

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key, this.store, this.initial, this.cardOpens});

  /// Overrides [kProjectCardOpens] for a test or a build.
  final bool? cardOpens;

  /// Injected in tests so the list comes from a directory the test owns.
  final ProjectStore? store;

  /// Seeds the first frame, so a render does not wait on the disk. The real
  /// list replaces it as soon as the store answers.
  final List<Project>? initial;

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  // One store for the whole app: the Projects tab lists what AppState is
  // working on and what it writes, not a second copy of the same folder.
  late final ProjectStore _store = widget.store ?? AppState.instance.store;
  List<Project> _projects = const [];
  int _tab = 0;
  bool _loaded = false;

  /// Why the last rename did not go through, in words, until the next one does.
  String? _renameNote;

  /// Whether the last read of the list failed. A load that fails is a state of
  /// the screen with a way out of it, not a note beside a list that is not
  /// there.
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    final seed = widget.initial;
    if (seed != null) {
      _projects = seed;
      _loaded = true;
    }
    // Whatever the store holds when the tab opens is what it lists.
    _refresh();
  }

  Future<void> _refresh() async {
    List<Project> list;
    var failed = false;
    try {
      list = await _store.list();
    } catch (e) {
      // A load that fails must end in words, not in a spinner. A spinner that
      // never stops is a screen with no answer on it, and the reader has no
      // way to tell a slow disk from a broken app.
      //
      // The words are the screen's, not the exception's. `e.toString()` put a
      // FileSystemException, its class name and its path in the middle of an
      // Arabic sentence: a reader cannot act on it and it reads as a crash.
      // The exception goes to the log, where the person who can act on it is.
      list = const [];
      failed = true;
      debugPrint('projects: the list could not be read: $e');
    }
    if (!mounted) return;
    setState(() {
      _projects = list;
      _loaded = true;
      _loadFailed = failed;
    });
  }

  /// A project is its geometry, not its name. This opens the same form the
  /// home screen opens, and the project it makes is the active one, with the
  /// grid, the floors and the load already in it.
  Future<void> _newProject() async {
    final p = await Navigator.of(
      context,
    ).push<Project>(appRoute<Project>((_) => NewProjectScreen(store: _store)));
    if (p == null) return;
    AppState.instance.project = p;
    await _refresh();
  }

  Future<void> _rename(Project p) async {
    final name = await _ask('Rename project', 'Name', initial: p.name);
    if (name == null || name.trim().isEmpty) return;
    try {
      await AppState.instance.renameProject(p, name.trim());
    } on StorageFailure catch (e) {
      // A rename that cannot complete says so and leaves the project alone. The
      // store writes the new file before removing the old one, so nothing is
      // lost here; the sentence names the reason instead of the app falling
      // over mid-rename.
      if (!mounted) return;
      setState(() => _renameNote = '${e.cause}');
      return;
    }
    // The screen behind this list prints the project's name too, and a page that
    // was built with the old one keeps it until something rebuilds it: the same
    // reason the theme switch left the home screen dark. Renaming the open
    // project bumps the revision so every screen that shows the name is built
    // again.
    if (identical(p, AppState.instance.project)) {
      AppState.instance.revision.value++;
    }
    await _refresh();
  }

  Future<void> _duplicate(Project p) async {
    final name = await _ask(
      'Duplicate project',
      'Name',
      initial: '${p.name} copy',
    );
    if (name == null || name.trim().isEmpty) return;
    await _store.duplicate(p, name.trim());
    await _refresh();
  }

  Future<void> _delete(Project p) async {
    // The route's result type has to be the type SheetDialog pops. It pops a
    // confirm marker, not a bool and not a String, and asking for the wrong one
    // throws inside the button's own gesture: the dialog stays open and the
    // delete never runs. That is why a name could not be changed and a project
    // could not be removed while every test that looked for the button passed.
    final ok = await showDialog<Object?>(
      context: context,
      builder: (c) => SheetDialog(
        title: 'Delete ${p.name}?',
        body:
            'The inputs saved for this project are removed. The workbook is not touched, '
            'and the numbers in it stay exactly as they are.',
        confirmLabel: 'DELETE',
        cancelLabel: 'KEEP',
        danger: true,
      ),
    );
    if (!confirmed(ok)) return;
    try {
      await AppState.instance.deleteProject(p);
    } on StorageFailure catch (e) {
      if (!mounted) return;
      setState(() => _renameNote = '${e.cause}');
      return;
    }
    // The open project may be the one just deleted. Everything downstream reads
    // it - the model, the sheets, the report - and a screen left holding a
    // project whose file is gone reads a project that is not there, which is a
    // crash and not a message. It is cleared here, in the same step that removes
    // the file, and the app goes back to having no project open.
    if (identical(p, AppState.instance.project)) {
      AppState.instance.project = null;
      AppState.instance.startedOnOpen = false;
      AppState.instance.revision.value++;
    }
    await _refresh();
  }

  Future<String?> _ask(String title, String label, {String? initial}) async {
    final c = TextEditingController(text: initial ?? '');
    // The field opens with the old name and the caret at its end, so a man who
    // types a new name gets "مشروع جديدفيلا زهراء" and reads it as the rename not
    // working. Selecting the old name means typing replaces it, which is what he
    // expects from a rename box. Same defect as the create form's pre-filled
    // name field.
    if (c.text.isNotEmpty) {
      c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
    }
    final out = await showDialog<Object?>(
      context: context,
      builder: (ctx) => SheetDialog(
        title: title,
        body: 'The name is only for you: it is what the project is called in this list and in the file it is saved to.',
        confirmLabel: 'SAVE',
        field: TextField(
          controller: c,
          autofocus: true,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 14,
            color: Colors.white,
          ),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: const TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              color: Color(0xFF9FB3C8),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.16),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: MColors.blue500),
            ),
          ),
          // Enter on the keyboard is a confirmation, not a cancel: it has to
          // come back through the dialog's own marker or the caller reads it as
          // a dismissal and nothing happens.
          onSubmitted: (v) {
            c.text = v;
            popConfirmed(ctx);
          },
        ),
      ),
    );
    // The confirm button pops a marker, so the text is what the field holds.
    if (!confirmed(out)) return null;
    return c.text;
  }

  /// What the project carries, in words a reader uses: a module's key is the
  /// app's own name for a group of numbers, not something to show him.
  static const Map<String, String> _moduleWords = {
    'model': 'The grid and the floors',
    'loads': 'The areal loads',
    'slab': 'The slab',
    'beam': 'The beam line',
    'column': 'The column groups',
    'footing': 'The footings',
    'pileCap': 'The pile cap',
    'punch': 'The punching checks',
    'wall': 'The walls',
    'cover': 'The cover inputs',
    'frame': 'The frame loads',
    // 'app' holds the reader's own settings (language and theme), not design
    // input. It was showing up as "inputs: app" on every project row.
    'app': 'The language and the theme',
  };

  String _modules(Project p) {
    if (p.modules.isEmpty) return tr('no inputs yet');
    final keys = p.modules.keys.toList()..sort();
    return keys.map((k) => tr(_moduleWords[k] ?? k)).join(' · ');
  }

  /// When a project was last saved, in the words a person uses.
  ///
  /// A row of digits with dashes in it is a database record, and on a phone the
  /// only question is whether this is the one I touched today. The time is the
  /// device's own: a project saved at 00:42 in Cairo is not 22:42 yesterday.
  String _when(DateTime t) {
    final local = t.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final days = today.difference(day).inDays;
    if (days <= 0) return trf('today {0}', [_clock(local)]);
    if (days == 1) return trf('yesterday {0}', [_clock(local)]);
    if (days < 7) return trf('{0} days ago', ['$days']);
    return trf('{0}/{1}/{2}', [
      '${local.day}',
      '${local.month}',
      '${local.year}',
    ]);
  }

  String _clock(DateTime t) {
    final h24 = t.hour;
    final h = h24 % 12 == 0 ? 12 : h24 % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${h24 < 12 ? tr('am') : tr('pm')}';
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: tr('Projects'),
      subtitle: 'the inputs you keep, by name',
      // The header's state chip is clipped at the right edge on this screen.
      // Rather than ship a word cut in half, the chip is not asked for here; the
      // header's own layout is a design-system fix, not this page's.
      stateWord: null,
      stateColor: MColors.blue500,
      notice: false,
      tabs: const ['PROJECTS', 'WHAT IS SAVED'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      // The page carries a NEW PROJECT button. The top bar used to repeat it as
      // the word NEW, which is the same action twice and one of them easy to
      // miss.
      actions: const [],
      children: _tab == 0 ? _projectList() : _whatIsSaved(),
    );
  }

  /// The reason the last rename did not go through, on the page rather than in
  /// a log: a rename that silently does nothing reads as the app ignoring him.
  /// The list could not be read: one sentence and the way back, and no
  /// exception in the reader's face.
  Widget _loadFailedBanner() => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: context.palette.review.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: context.palette.review.withValues(alpha: 0.45)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('We could not read the projects folder.'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11.5,
            height: 1.4,
            color: context.palette.review,
          ),
        ),
        const SizedBox(height: 8),
        _button(tr('Try again'), _refresh),
      ],
    ),
  );

  Widget _renameBanner() => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: context.palette.review.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: context.palette.review.withValues(alpha: 0.45)),
    ),
    child: Text(
      trf('The name was not changed: {0}', [_renameNote!]),
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontSize: 11,
        height: lineHeight(1.4),
        color: context.palette.review,
      ),
    ),
  );

  bool get _opensCard => widget.cardOpens ?? kProjectCardOpens;

  /// Opens the project: it becomes the one the app is working on, and the list
  /// is left behind.
  ///
  /// It used to be `_store.setActive(p)` and a refresh, which is the whole bug
  /// he reported: the CURRENT chip moved to the row he tapped, the store agreed
  /// that project was active, and nothing else in the app changed - the screen
  /// stayed, and every module went on reading the project it was already on.
  /// Marking a row is not opening it.
  Future<void> _openProject(Project p) async {
    await AppState.instance.openProject(p);
    if (!mounted) return;
    // The list is the way in, not the place he works: he tapped a project to be
    // in it, so the page that shows it is the one that comes back.
    Navigator.of(context).pop();
  }

  List<Widget> _projectList() {
    if (!_loaded) {
      return [
        const SizedBox(
          height: 80,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        Center(
          child: Text(
            tr('Reading the projects folder…'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 12,
              color: Palette.of(Theme.of(context).brightness).textSecondary,
            ),
          ),
        ),
      ];
    }
    if (_projects.isEmpty) {
      return [
        if (_loadFailed) _loadFailedBanner(),
        if (_renameNote != null) _renameBanner(),
        SectionLabel(tr('PROJECTS'), trailing: tr('none yet')),
        Container(
          decoration: sheetCard(context.palette),
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('No projects yet'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Palette.of(Theme.of(context).brightness).textPrimary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                tr(
                  'A project keeps the numbers you type for each module. Make one, then every screen you edit is saved into it.',
                ),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 12.5,
                  height: lineHeight(1.5),
                  color: Palette.of(Theme.of(context).brightness).textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              _button(tr('CREATE A PROJECT'), _newProject),
            ],
          ),
        ),
      ];
    }

    final active = _store.active;
    // The card text is the palette's, not a fixed white: on the light theme the
    // card is light, and white on white hid every project name from him.
    final pal = Palette.of(Theme.of(context).brightness);
    return [
      if (_loadFailed) _loadFailedBanner(),
      if (_renameNote != null) _renameBanner(),
      // One create button on this tab, and it is the one under the list: on a
      // phone the list grows past the fold and the thumb is at the bottom, so a
      // button at the top is a button that walks away from the hand. The two
      // read as one control repeated, which is how they were reported.
      // The count belongs in the label, not in the dim trailing note: at the
      // trailing position it was too faint to read on the dark card.
      SectionLabel(trf('PROJECTS · {0} saved', ['${_projects.length}'])),
      for (final p in _projects) ...[
        GestureDetector(
          onTap: _opensCard ? () => _openProject(p) : null,
          behavior: HitTestBehavior.opaque,
          child: Container(
            decoration: sheetCard(context.palette),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      // His project names are Arabic: without the Arabic fallback they
                      // render as boxes, which is the whole row gone.
                      child: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: pal.textPrimary,
                        ),
                      ),
                    ),
                    if (active != null && active.name == p.name)
                      // A state, not an action. It said OPEN, which next to a
                      // chevron read as a button to press - and in the layout
                      // where the card opens the row there is no OPEN button, so
                      // the word had to stop meaning two things.
                      const StateChip(word: 'CURRENT', color: MColors.blue500),
                    if (p.hasDuplicate)
                      const StateChip(word: 'DUPLICATE', color: MColors.review),
                    // The whole card opens the project when OPEN is not a button,
                    // so the card has to say so.
                    if (_opensCard)
                      Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: pal.textSecondary,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                // OPEN is the row's main action, so it is the whole width; the
                // other three sit under it. They used to be text links at the
                // bottom of the card - a 14 px target at the end of a scrolling
                // list - and every test that looked for the word passed while he
                // could not rename or delete anything.
                if (!_opensCard)
                  _action(
                    tr('OPEN'),
                    () => _openProject(p),
                    tone: _ActionTone.primary,
                    fullWidth: true,
                  ),
                if (!_opensCard) const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _action(tr('RENAME'), () => _rename(p))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _action(
                        tr('DELETE'),
                        () => _delete(p),
                        tone: _ActionTone.danger,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _action(tr('COPY'), () => _duplicate(p))),
                  ],
                ),
                if (p.hasDuplicate) ...[
                  SizedBox(height: 6),
                  Text(
                    trf(
                      'Same numbers as {0}. That is one project saved twice, from '
                      'a rename that wrote a second file. Keep the one you went '
                      'on editing and delete the other.',
                      [p.duplicates.map((q) => q.name).join(', ')],
                    ),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 11.5,
                      height: lineHeight(1.35),
                      color: MColors.review,
                    ),
                  ),
                ],
                SizedBox(height: 8),
                // "no inputs yet" on every card is noise: a project with nothing
                // in it already says so by having nothing under its name.
                if (p.modules.isNotEmpty)
                  Text(
                    trf('inputs: {0}', [_modules(p)]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 11.5,
                      height: lineHeight(1.4),
                      color: pal.textSecondary,
                    ),
                  ),
                const SizedBox(height: 3),
                if (p.fromOlderEngine)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      tr(
                        'saved on an older model: its numbers came from an engine that has changed',
                      ),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 10.5,
                        height: lineHeight(1.35),
                        color: Color(0xFFFFB74D),
                      ),
                    ),
                  ),
                Text(
                  trf('last saved {0}', [_when(p.modified)]),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10.5,
                    letterSpacing: track(0.4),
                    color: pal.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      const SizedBox(height: 4),
      _button(tr('NEW PROJECT'), _newProject),
    ];
  }

  List<Widget> _whatIsSaved() => [
    const SectionLabel('WHAT A PROJECT HOLDS', trailing: 'inputs only'),
    const SheetValue(
      label: 'Saved',
      value: 'the numbers you type',
      note: 'per module, under the name you gave the project',
    ),
    const SheetValue(
      label: 'Not saved',
      value: 'results',
      note: 'every result is computed again from the engines when a screen opens, so a saved project cannot hold a stale answer',
    ),
    const SheetValue(
      label: 'Reference',
      value: 'the workbook',
      note: 'the workbook stays the reference for every number; a project is your copy of the inputs, not a replacement for it',
    ),
    SheetFixed(label: 'Where', value: 'app documents / ${_store.folderName}'),
    SectionLabel('WHY'),
    Container(
      decoration: sheetCard(context.palette),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Text(
        tr(
          'A design changes. If a project kept the numbers that came out of an older run, the screen would show a result the current inputs no longer produce. Keeping only the inputs means what you see is always what the engines say now.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 12.5,
          height: lineHeight(1.6),
          color: Palette.of(Theme.of(context).brightness).textSecondary,
        ),
      ),
    ),
  ];

  Widget _button(String label, VoidCallback onTap) => SizedBox(
    width: double.infinity,
    child: TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: MColors.blue600,
        padding: const EdgeInsets.symmetric(vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 11.5,
          letterSpacing: track(1.4),
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    ),
  );

  /// An action on a project row.
  ///
  /// A text link is the wrong control here twice over: its hit area is the
  /// height of the glyph, and it sits at the end of a card in a scrolling list.
  /// This is a button with a 48 px minimum in both directions, which is the
  /// smallest target a thumb hits without aiming.
  Widget _action(
    String label,
    VoidCallback onTap, {
    _ActionTone tone = _ActionTone.plain,
    bool fullWidth = false,
  }) {
    final pal = Palette.of(Theme.of(context).brightness);
    final Color fg = switch (tone) {
      _ActionTone.primary => Colors.white,
      _ActionTone.danger => context.palette.fail,
      _ActionTone.plain => pal.brand,
    };
    final Color bg = tone == _ActionTone.primary
        ? MColors.blue600
        : Colors.transparent;
    final Color edge = switch (tone) {
      _ActionTone.primary => Colors.transparent,
      _ActionTone.danger => context.palette.fail.withValues(alpha: 0.55),
      _ActionTone.plain => pal.textSecondary.withValues(alpha: 0.35),
    };
    final button = TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        minimumSize: Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: edge),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 11,
          letterSpacing: track(1.0),
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// What an action on a project row is for. The colour is the only difference
/// between them, so it is named rather than passed as a bool.
enum _ActionTone { plain, primary, danger }
