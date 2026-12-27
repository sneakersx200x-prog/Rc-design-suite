// The chrome every module screen shares, so the app reads as one sheet from the
// first pixel: the navy ground with its blueprint grid, the small top bar with
// the module's own state word, hairline tabs, section labels, inputs and values
// each carrying the cell it came from, and the standing notice.

import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

import '../app_route.dart';
import '../assistant/assistant_screen.dart';
import '../app_state.dart';
import '../assistant/assistant_action.dart';
import '../feedback/feedback_action.dart';
import '../l10n.dart';
import 'app_bottom_bar.dart';
import 'element_status.dart';
import 'module_drawer.dart';
import 'module_nav.dart';
import 'modules_page.dart';

class SheetScaffold extends StatelessWidget {
  const SheetScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    this.stateWord,
    this.stateColor,
    required this.tabs,
    this.fadeTop = false,
    required this.tabIndex,
    required this.onTab,
    required this.children,
    this.actions,
    this.stateHint,
    this.notice = true,
    this.footer,
    this.unsetInputs = const [],
    this.beforeUnset,
    this.nothingOfThisKind = false,
  });

  /// The standing warning belongs on a screen that shows an engineering
  /// result. A file manager shows none, so it leaves the strip off.
  final bool notice;

  /// The line at the foot of the sheet. Defaults to the app's own notice; a
  /// screen whose whole content is Arabic passes the Arabic one, because it is
  /// the last line the reader sees.
  final String? footer;

  /// Values the project has not set, in words. A screen that passes one is
  /// saying its numbers cannot be trusted yet: the strip names them, and the
  /// state chip reads INVALID INPUT whatever the screen computed, because
  /// nothing under a missing input was computed from the engineer's numbers.
  final List<String> unsetInputs;

  /// True when the project holds nothing of what this screen shows. That is a
  /// different sentence from a missing input: there is no element to design,
  /// so no input is missing for it either.
  final bool nothingOfThisKind;

  /// A widget drawn above the unset panel: the sheet's answer, when it has one.
  /// The panel names what is missing; this says what is already known, so the
  /// screen opens on its result instead of on a list of gaps.
  ///
  /// The four clauses below are the whole of the rule, written here because
  /// this widget is where the first of them lives. They were earned one screen
  /// at a time, and each of the last three cost a real defect:
  ///
  /// 1. A sheet opens on its answer. A sheet with one tab puts the strip above
  ///    the unset panel, through this parameter - Wind and its three tiles.
  ///    A sheet with several tabs puts the strip on the tab that answers, not
  ///    above the whole sheet: pile cap's checks tab. Hanging pile cap's strip
  ///    here instead pushed the inputs tab's fields below the lazy build, which
  ///    is the failure that made the distinction.
  /// 2. Groups read as groups. A section header is not a field label, and the
  ///    gap between two sections is larger than the gap inside one. Measured on
  ///    Wind: 28 px header to first field, 90.5 px for a field's block, 142 px
  ///    from one section to the next.
  /// 3. Anything computable from what is entered is shown, and the next missing
  ///    input is named. Wind's strip fills a tile per pick; pile cap names the
  ///    worst computed ratio rather than the worst verdict. The seismic page
  ///    goes further and cites the next input's clause and page - 'Next: ...
  ///    8-4-2-2 p.123' - and that is better than the reference, so the next
  ///    strip written should carry it.
  /// 4. A caveat that says 'not verified, not for final design' goes above the
  ///    answer, not at the foot of the sheet. The strongest warning on a screen
  ///    must not be the least reachable thing on it: the seismic page carried
  ///    it as the footer, under nine gates, and a finder for it returns nothing
  ///    until the reader scrolls.
  final Widget? beforeUnset;

  final String title, subtitle;

  /// The state word and its colour. A sheet that cannot compute one honestly
  /// passes neither and shows no chip: a screen with no state is a smaller
  /// defect than a screen that claims a state it never measured.
  final String? stateWord;
  final Color? stateColor;
  final List<String> tabs;

  /// Fades the top few pixels of the scrolling list into the page.
  ///
  /// A scrolled list always ends its top row mid-glyph against the tab strip,
  /// and a row cut in half reads as a layout fault even when it is only the
  /// scroll edge. Off by default: a screen that opens on a list nobody has
  /// scrolled does not need it, and turning it on everywhere would repaint
  /// every sheet for a line nobody sees.
  final bool fadeTop;
  final int tabIndex;
  final ValueChanged<int> onTab;
  final List<Widget> children;
  final List<Widget>? actions;

  /// What the state word means on this screen, in a sentence. A reader who
  /// learns PARTIAL once on the slabs has no way to know it means "checked for
  /// pressure, no verified code model yet" on the footings; the chip alone is
  /// a word, and a word is not information.
  final String? stateHint;

  @override
  Widget build(BuildContext context) {
    return DrawerOverlay(
      builder: (context, openMenu) => Scaffold(
        backgroundColor: context.palette.ground,
        // The bar is on every screen: the drawer moves sideways, the bar moves
        // between the four places the app is made of, and neither is the other's
        // substitute.
        bottomNavigationBar: AppBottomBar(),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                context.palette.groundTop,
                context.palette.ground,
                context.palette.groundBottom,
              ],
            ),
          ),
          child: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    SheetTopBar(
                      onMenu: openMenu,
                      title: title,
                      subtitle: subtitle,
                      stateWord: nothingOfThisKind
                          ? ElementStatus.empty.label()
                          : (unsetInputs.isEmpty
                                ? stateWord
                                : ElementStatus.invalid.label()),
                      stateColor: nothingOfThisKind
                          ? ElementStatus.empty.colour(context)
                          : (unsetInputs.isEmpty
                                ? stateColor
                                : context.palette.fail),
                      stateHint: nothingOfThisKind
                          ? tr('The project holds nothing of this kind yet.')
                          : (unsetInputs.isEmpty
                                ? stateHint
                                : trf(
                                    'Not computed: the project has not set {0}.',
                                    [unsetInputs.join(', ')],
                                  )),
                      actions: [
                        SheetBarActions(onMenu: openMenu, screenTitle: title),
                        ...?actions,
                      ],
                    ),
                    SheetTabs(tabs: tabs, index: tabIndex, onTap: onTab),
                    if (stateWord != null && stateColor != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          20,
                          10,
                          20,
                          0,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: StateChip(
                            word: stateWord!,
                            color: stateColor!,
                          ),
                        ),
                      ),
                    if (AppState.instance.startedOnOpen) const _StartedOnOpen(),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final list = ListView(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                            children: [
                              if (beforeUnset != null) ...[
                                beforeUnset!,
                                const SizedBox(height: 12),
                              ],
                              if (unsetInputs.isNotEmpty) ...[
                                // With a strip above it the count is already on the
                                // screen, in the strip's own words and with the next
                                // step beside it. Two voices counting the same gap is
                                // one voice too many.
                                _UnsetInputs(
                                  unset: unsetInputs,
                                  counted: beforeUnset == null,
                                ),
                                const SizedBox(height: 14),
                              ],
                              ...children,
                              if (notice) ...[
                                const SizedBox(height: 18),
                                NoticeStrip(text: footer),
                              ],
                            ],
                          );
                          if (!fadeTop) return list;
                          // The mask is an alpha ramp, not a colour: dstIn keeps
                          // the child where the shader is opaque. The page's own
                          // ground is behind it, so the first row dissolves into
                          // the sheet instead of being cut by it.
                          return ShaderMask(
                            shaderCallback: (rect) => const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0xFF000000)],
                              stops: [0.0, 0.03],
                            ).createShader(rect),
                            blendMode: BlendMode.dstIn,
                            child: list,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sheet's chrome, with the drawer over it.
///
/// The drawer is on every screen the way the direction asks: one panel, opened
/// from the bar, closed by a tap beside it. It is laid over the sheet rather
/// than built into it, so a screen keeps its fields and its scroll while the
/// reader moves, and nothing of it is in the tree while it is closed - an
/// invisible layer over a sheet is a tap that never reaches the field under it.
class _SheetChrome extends StatefulWidget {
  const _SheetChrome({required this.builder});

  /// The sheet, given the callback that opens the panel.
  final Widget Function(BuildContext, VoidCallback) builder;

  @override
  State<_SheetChrome> createState() => _SheetChromeState();
}

class _SheetChromeState extends State<_SheetChrome> {
  bool _open = false;

  void _pick(NavEntry entry) {
    setState(() => _open = false);
    Navigator.of(context).push(appRoute<void>(entry.builder!));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.builder(context, () => setState(() => _open = true)),
        if (_open) ...[
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _open = false),
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.45)),
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            child: ModuleDrawerPanel(
              onPick: _pick,
              onOpenModules: () {
                setState(() => _open = false);
                Navigator.of(context)
                    .push(appRoute<void>((_) => const ModulesPage()));
              },
            ),
          ),
        ],
      ],
    );
  }
}

class SheetTopBar extends StatelessWidget {
  const SheetTopBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.stateWord,
    required this.stateColor,
    this.stateHint,
    this.actions,
    this.onMenu,
  });
  final String title, subtitle;
  final String? stateWord;
  final Color? stateColor;
  final String? stateHint;
  final List<Widget>? actions;

  /// Opens the drawer. Null on a bar that has no drawer to open.
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    // The screen's own title and eyebrow go through the dictionary here, so a
    // screen passes its English and gets the reader's language without every
    // screen remembering to wrap them.
    final name = tr(title);
    final eyebrow = tr(subtitle);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // The controls sit at the row's start, which is the right edge in
              // Arabic and the right edge in English: the reader's thumb finds
              // the menu in the same place on every sheet, and the back arrow
              // and the name follow it.
              // The actions take the room their icons need and not the room a
              // thumb target wants: this bar is one row of a sheet, and every
              // pixel an empty margin takes is a pixel the screen's name loses.
              if (actions != null && actions!.isNotEmpty)
                // The actions scale down rather than run off the bar: the
                // sheet's three controls plus a screen's own two put four icons
                // and a chip on a 360 dp row, and the row overflowed. A bar that
                // keeps every door and shrinks it a few percent is better than
                // a bar that loses one.
                IconButtonTheme(
                  data: IconButtonThemeData(
                    style: IconButton.styleFrom(
                      minimumSize: const Size(28, 34),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      iconSize: 16,
                      // An action reads as an action. At the default
                      // onSurface variant these two sat at a third of the
                      // title's contrast and read as disabled buttons
                      // rather than exports.
                      foregroundColor: context.palette.ink.withValues(
                        alpha: 0.82,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      actions!.first,
                      if (actions!.length > 1)
                        PopupMenuButton<int>(
                          tooltip: tr('More'),
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.more_vert,
                            size: 16,
                            color: context.palette.ink,
                          ),
                          itemBuilder: (context) => [
                            PopupMenuItem<int>(
                              enabled: false,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: actions!.sublist(1),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              // The chip keeps its own slot in the bar, and the name keeps
              // its whole word: the name is bounded and the chip takes the
              // width it needs, so neither paints over the other.
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // The name is the first thing read on a screen and it is
                    // never cut. A screen that adds a fourth action has to take
                    // that room from somewhere, and it does not take it from the
                    // title: the title keeps its whole word and shrinks by the few
                    // percent it needs instead of turning 'Footings' into 'Footi…'.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        name,
                        maxLines: 1,
                        style: MTypeSheet.of(context).screen.copyWith(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const [
                            'IBMPlexSansArabic',
                            'NotoSansMath',
                            'NotoSansArabic',
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    // One line, and it stays one line: the eyebrow names the sheet
                    // and the tab, and a wrapped eyebrow pushes the tabs down on
                    // one screen and not on the next.
                    // The chip shares this line with the eyebrow: the name
                    // keeps its whole line and the bar keeps its height,
                    // because a line of its own pushed every sheet's content
                    // down by thirty points and a screen that fitted stopped
                    // fitting.
                    Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              eyebrow,
                              maxLines: 1,
                              style: MTypeSheet.of(context).eyebrow.copyWith(
                                fontFamily: 'Manrope',
                                fontFamilyFallback: const [
                                  'IBMPlexSansArabic',
                                  'NotoSansMath',
                                  'NotoSansArabic',
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Icon(
                    Icons.chevron_left,
                    size: 18,
                    color: context.palette.muted,
                  ),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 34),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ],
      ),
    );
  }

  /// The chip under the name, never over it.
  ///
  /// In the row it shared with the title the chip took its width from the
  /// same line: on a phone the title lost its last letters under the chip -
  /// "Beams" read as "Beam" with the red box on top of the s - and at a large
  /// text size the bar ran off its edge. A status is read after the name, not
}

class StateChip extends StatelessWidget {
  const StateChip({super.key, required this.word, required this.color});
  final String word;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // The same pill the dashboard's own chips are drawn from: a dot in the
    // state's colour, a 12-radius box and the word beside it. A module screen
    // and the dashboard are the same app, and two shapes for one status made
    // the screens look like two products.
    return Container(
      height: 24,
      padding: const EdgeInsetsDirectional.only(start: 7, end: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      // Scale the word down rather than let it run past the bar: at the text
      // sizes a phone offers this box is wide enough for the word as drawn,
      // so the scale is 1.0 and nothing moves.
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              // A word made of Latin letters and digits inside a right-to-left
              // screen gets reordered by the bidi algorithm: "6W · 2B · 9C · 1O"
              // printed as "6 W · 28 - 9C · 1O", which reads as a fault. The chip
              // is a code, not prose, so it is laid out left to right whatever the
              // screen's direction is.
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  statusText(word),
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11.5,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w600,
                    height: lineHeight(1.1),
                    color: color,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SheetTabs extends StatelessWidget {
  const SheetTabs({
    super.key,
    required this.tabs,
    required this.index,
    required this.onTap,
  });
  final List<String> tabs;
  final int index;
  final ValueChanged<int> onTap;

  /// The tab's own text style, so the width can be measured before it is drawn.
  /// The tab's own text style, so the width can be measured before it is drawn.
  ///
  /// Copied from the ambient style, not built from scratch: a TextStyle with
  /// no fontFamily and no fontFamilyFallback replaces the theme's, and the tab
  /// label then draws in the platform default - which has no Arabic in it, so
  /// an Arabic tab is a row of empty boxes. The theme is where the two faces
  /// are declared; a widget that wants a different size and weight keeps them.
  TextStyle _style(BuildContext context, int i) =>
      DefaultTextStyle.of(context).style.copyWith(
        fontSize: 10,
        letterSpacing: track(1.4),
        fontWeight: FontWeight.w700,
        color: index == i ? context.palette.ink : context.palette.muted,
      );

  /// One tab. [expanded] fills an equal share of the bar; otherwise the tab is
  /// as wide as its own label, which is what a scrolling bar needs.
  Widget _tab(BuildContext context, int i, {required bool expanded}) {
    final child = InkWell(
      onTap: () => onTap(i),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: index == i ? MColors.selection : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          style: _style(context, i),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Text(
              tr(tabs[i]),
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ),
      ),
    );
    return expanded ? Expanded(child: child) : child;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: context.palette.fill.withValues(alpha: 0.09),
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      // The bar is as wide as the screen, and the labels are not: on a 360 dp
      // phone at 1.5 or 2.0 text, four tabs do not fit their own words. The bar
      // used to measure them and scroll when they did not fit, which cut
      // 'DRAWINGS' at the edge and put 'INPUTS' past it - a tab that exists and
      // cannot be seen. The measure is gone with the scroll: every tab takes an
      // equal share and every label scales down inside its own share, so the
      // bar cannot overflow and cannot hide a tab.
      child: Builder(
        builder: (context) {
          // Every tab is on the screen at every text size. The bar used to
          // scroll when the labels did not fit, and a scrolling bar at 1.5 text
          // on a 360 dp phone cut 'DRAWINGS' at the edge and put 'INPUTS' past
          // it: a tab that exists and cannot be seen is a defect that looks
          // like a design. Each label now scales down inside its own share, so
          // the last tab is always drawn, always inside the screen, and always
          // tappable.
          return Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                _tab(context, i, expanded: true),
            ],
          );
        },
      ),
    );
  }
}

/// A section label with its hairline and, on the right, where it comes from.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final String? trailing;

  /// Width the text needs on one line, at the size the reader's phone uses.
  static double _wanted(BuildContext context, String s, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    // A hair of slack: a line that fits exactly otherwise draws an ellipsis.
    return tp.width + 0.5;
  }

  @override
  Widget build(BuildContext context) {
    // A section whose numbers the app worked out says so in the accent colour;
    // one that shows his file's values stays grey. The colour is doing a job:
    // it tells a reader whose number they are looking at before they read it.
    final ours =
        trailing != null && trailing!.toUpperCase().contains('OWN ENGINE');
    final name = tr(text);
    final note = trailing == null ? null : tr(trailing!);
    var nameStyle = MTypeSheet.of(context).section.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
    );
    // The 2.0 spacing that makes a Latin eyebrow breathe splits a clause
    // number: «6-6» printed as «6 - 6», which is not the clause's number. Arabic
    // is a joined script and asks for no letter spacing anyway, so the whole
    // section name goes tight when the sheet is in Arabic.
    if (isArabic) nameStyle = nameStyle.copyWith(letterSpacing: 0);
    final trailStyle = MTypeSheet.of(context).meta.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
      letterSpacing: track(1.1),
      color: ours ? MColors.selection : context.palette.mutedDeep,
    );

    // The name and the note beside it are both measured before the row is laid
    // out, so the note gives way before the name does and the hairline takes
    // only what is left. Sharing the width out with flex factors let the
    // hairline eat the note, which is how '13 CHECKS' came to sit beside
    // 'demand against capa...' on a 360 dp phone.
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        const minRule = 16.0; // the rule keeps a visible length of its own
        final room = box.maxWidth;
        var nameW = _wanted(context, name, nameStyle);
        var trailW = trailing == null
            ? 0.0
            : _wanted(context, note!, trailStyle);
        if (room.isFinite) {
          if (trailing != null) {
            final forNote = room - nameW - 2 * gap - minRule;
            if (trailW > forNote) trailW = forNote < 0 ? 0 : forNote;
            final forName = room - trailW - 2 * gap - minRule;
            if (nameW > forName) nameW = forName < 0 ? 0 : forName;
          } else {
            final forName = room - gap - minRule;
            if (nameW > forName) nameW = forName < 0 ? 0 : forName;
          }
        }
        // A note that cannot fit beside the name is not cut off: it moves to its
        // own line under the rule and is allowed a second line there. The row
        // that ellipsised it read 'interior ...' on a 360 dp phone, and a note cut
        // in half says less than no note.
        final stacked =
            trailing != null &&
            room.isFinite &&
            trailW < _wanted(context, note!, trailStyle) - 0.5;
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: room.isFinite ? nameW : null,
                    child: Text(
                      name,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: nameStyle,
                    ),
                  ),
                  const SizedBox(width: gap),
                  Expanded(
                    // The rule sits on the text's baseline, not across its
                    // middle: an Arabic section name is taller than its ink,
                    // and a rule centred in the row drew through the word.
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          height: 1,
                          color: context.palette.hairline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  note,
                  maxLines: 2,
                  textAlign: TextAlign.end,
                  style: trailStyle,
                ),
              ),
            ],
          );
        }
        return Row(
          children: [
            SizedBox(
              width: room.isFinite ? nameW : null,
              child: Text(
                name,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: nameStyle,
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(height: 1, color: context.palette.hairline),
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: gap),
              SizedBox(
                width: room.isFinite ? trailW : null,
                child: Text(
                  note!,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: trailStyle,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class SheetField extends StatelessWidget {
  const SheetField({
    super.key,
    required this.label,
    required this.unit,
    required this.controller,
    required this.onChanged,
    this.source,
  });
  final String label, unit;
  final String? source;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 9, 12, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: context.palette.fill.withValues(alpha: 0.035),
          border: Border.all(
            color: context.palette.fill.withValues(alpha: 0.09),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.palette.inkSoft,
                          ),
                        ),
                      ),
                      // "What is this?" beside every field, because the
                      // question arrives while he is looking at the field. It
                      // opens the assistant on the field's own name, which is
                      // the word the guide uses for it.
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () => Navigator.of(context).push(
                          appRoute<void>(
                            (_) => AssistantScreen(initialQuestion: label),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.help_outline,
                            size: 12,
                            color: context.palette.mutedDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (source != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      source!,
                      style: TextStyle(
                        fontSize: 8.5,
                        letterSpacing: track(1.0),
                        color: context.palette.mutedDeep,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              width: 92,
              child: TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.end,
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.palette.ink,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 4,
                  ),
                  suffixText: unit,
                  suffixStyle: TextStyle(
                    fontSize: 9.5,
                    color: context.palette.muted,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: MColors.selection,
                      width: 1.4,
                    ),
                  ),
                ),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether a label and its number still share one line at the width the card
/// gives them.
///
/// Measured in the text the reader is actually set in - the same styles, the
/// same text scaler - because the answer changes with both: an Arabic label at
/// 1.0 already ran past the card's edge by 45 px against a wide number, and at
/// 2.0 every row does. A row that cannot fit wraps; it is not scaled down and
/// not clipped.
double _textWidth(BuildContext context, String text, TextStyle style) {
  if (text.isEmpty) return 0;
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final w = painter.width;
  painter.dispose();
  return w;
}

bool _fitsBeside(
  BuildContext context,
  double maxWidth, {
  required String label,
  required TextStyle labelStyle,
  required String value,
  required TextStyle valueStyle,
  required double unitWidth,
}) {
  if (!maxWidth.isFinite) return true;
  const gap = 12.0;
  return _textWidth(context, label, labelStyle) +
          gap +
          _textWidth(context, value, valueStyle) +
          unitWidth <=
      maxWidth;
}

/// The unit beside a value, in a column as wide as the unit needs.
///
/// The column was a flat 44 px, which holds "kPa" and does not hold "mm²/m" at
/// 2.0 text: the unit came out "m…" and the number beside it was left without
/// its unit, which on an engineering sheet is a number that reads as a
/// different quantity. The width is the sheet's 44 px or the unit's own width,
/// whichever is larger, measured in the style and text scaler it is drawn in -
/// so the column keeps its alignment at 1.0 and grows instead of clipping when
/// the reader asks for bigger text. Nothing here is scaled down or ellipsised.
class SheetUnit extends StatelessWidget {
  const SheetUnit(
    this.unit, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.minWidth = 44,
    this.leftPadding = 6,
  });

  final String unit;
  final TextStyle? style;
  final TextAlign textAlign;
  final double minWidth;
  final double leftPadding;

  /// The width this unit needs, so a row that places it can measure first.
  static double widthOf(
    BuildContext context,
    String unit,
    TextStyle style, {
    double minWidth = 44,
    double leftPadding = 6,
  }) {
    // A pixel of slack: measured to the exact pixel, the last glyph of the
    // unit sat on the box's edge and was dropped - "mm²" drew as "mm", and a
    // number whose unit lost its exponent reads as a different quantity. The
    // column is sized to the unit, not to the unit minus a rounding error.
    final needed = _textWidth(context, unit, style) + leftPadding + 1;
    return needed > minWidth ? needed : minWidth;
  }

  @override
  Widget build(BuildContext context) {
    final effective =
        style ??
        MTypeSheet.of(context).unit.copyWith(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
        );
    // The unit in the reader's language: a screen hands this widget the
    // sheet's own symbol, and the dictionary is where kN becomes ك.ن.
    final shown = unitOf(unit);
    return SizedBox(
      width: widthOf(
        context,
        shown,
        effective,
        minWidth: minWidth,
        leftPadding: leftPadding,
      ),
      child: Padding(
        // The padding is on the side the number is on, in the reader's own
        // direction: a left padding put the unit hard against the number in a
        // right-to-left row, and "\u0645\u00b22.500" reads as one token.
        padding: EdgeInsetsDirectional.only(start: leftPadding),
        child: Text(
          shown,
          maxLines: 1,
          softWrap: false,
          textAlign: textAlign,
          style: effective,
        ),
      ),
    );
  }
}

/// One number with the cell or formula it came from, and the sheet's own state
/// word for it.
class SheetValue extends StatelessWidget {
  const SheetValue({
    super.key,
    required this.label,
    required this.value,
    this.unit = '',
    this.source,
    this.state,
    this.stateColor,
    this.note,
    this.valueColor,
  });
  final String label, value, unit;
  final String? source, state, note;
  final Color? stateColor, valueColor;

  @override
  Widget build(BuildContext context) {
    final tone = valueColor ?? stateColor ?? context.palette.ink;
    final missing = value.isEmpty || value == '\u2014';
    final sheetType = MTypeSheet.of(context);
    final labelStyle = sheetType.item.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
      color: missing ? context.palette.muted : context.palette.ink,
    );
    final valueStyle = sheetType.value.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
      color: missing ? context.palette.muted : tone,
    );
    final unitStyle = sheetType.unit.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const [
        'IBMPlexSansArabic',
        'NotoSansMath',
        'NotoSansArabic',
      ],
    );
    final valueText = missing ? 'not computed' : value;
    // The unit follows the number in both languages. On an Arabic sheet the two
    // were separate widgets, and the unit sat to the left of the value: «mm
    // 115.0», which reads as the unit first. As one run the number comes first
    // and the unit after it, which is how a quantity is read either way.
    final arabicRun = isArabic && !missing && unit.isNotEmpty;
    final shownValue = arabicRun ? '$valueText\u00A0$unit' : valueText;
    final Widget unitBox = SheetUnit(unit, style: unitStyle);
    final double unitWidth = SheetUnit.widthOf(
      context,
      unitOf(unit),
      unitStyle,
    );

    // A row with no number is not a number waiting for a review: it is a number
    // nobody computed, and the sheet's own word for the other case - REVIEW -
    // tells the reader to go and check a figure that is not there.
    final stateWord = missing && (state == 'REVIEW' || state == 'مراجعة')
        ? 'not computed'
        : state;
    // A value row is space, not a box: the hairline between rows was doing no
    // work that the gap does not do better. The number is set in tabular
    // figures so digits line up down the column, the unit sits quieter than the
    // value, and the cell it came from stays under it.
    return Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                // The label and the number share one line while the two of them
                // fit; when they do not, the label takes the line and the
                // number sits under it, against its unit. Nothing is scaled
                // down and nothing is cut off.
                if (_fitsBeside(
                  context,
                  box.maxWidth,
                  label: tr(label),
                  labelStyle: labelStyle,
                  value: shownValue,
                  valueStyle: valueStyle,
                  unitWidth: arabicRun ? 0 : unitWidth,
                )) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(child: Text(tr(label), style: labelStyle)),
                      const SizedBox(width: 12),
                      Text(
                        shownValue,
                        textAlign: TextAlign.end,
                        textDirection: arabicRun ? TextDirection.ltr : null,
                        style: valueStyle,
                      ),
                      if (!arabicRun) unitBox,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(label), style: labelStyle),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            shownValue,
                            textAlign: TextAlign.end,
                            textDirection: arabicRun ? TextDirection.ltr : null,
                            style: valueStyle,
                          ),
                        ),
                        if (!arabicRun) unitBox,
                      ],
                    ),
                  ],
                );
              },
            ),
            if (state != null || source != null || note != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  if (state != null) ...[
                    // The state word is a note on the value, not a badge: no box,
                    // no border, just the word in the colour that carries meaning.
                    Text(
                      tr(stateWord!),
                      style: MTypeSheet.of(context).meta.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        letterSpacing: track(1.0),
                        fontWeight: FontWeight.w700,
                        // Grey with the value it belongs to: a row nobody
                        // computed is not a row to act on, and the amber of a
                        // review is the colour of a number that is there.
                        color: (missing ? context.palette.muted : (stateColor ?? tone))
                            .withValues(alpha: 0.95),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: _noteText(
                      [?source, ?note].map(localized).map(tr).join('   '),
                      MTypeSheet.of(context).meta.copyWith(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The reason line under a value, with its cell and clause references read
/// left to right.
///
/// An Arabic line reverses a hyphenated reference: «6-2-1-2-3» printed
/// «3-2-1-2-6», and a reader cannot tell which clause the sheet cites. A bidi
/// isolate would hold the order and the font draws its mark on the page, so the
/// order is carried by the layout instead: each reference is its own left-to-
/// right run inside the Arabic line, and no control character is printed.
Widget _noteText(String text, TextStyle style) {
  if (!isArabic) return Text(text, style: style);
  // A reason line is two things: a sentence in Arabic and a list of cells and
  // clauses. Mixed on one line the Arabic reorders the Latin - «Slabs!!19»,
  // «و2-38» - and no arrangement of the same line fixes it. The sentence reads
  // first, the references are a line of their own, left to right, where they
  // can also be copied.
  final parts = text.split('\n');
  if (parts.length > 1) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < parts.length; i++)
          if (i == 0)
            _noteText(parts[0], style)
          else
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                parts[i],
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                // A step smaller: a reference that wraps to two lines reads as
                // two references, and the clause line is the one place a
                // tighter setting earns its keep.
                style: style.copyWith(
                  fontFamily: 'Manrope',
                  fontSize: (style.fontSize ?? 11) - 1,
                ),
              ),
            ),
      ],
    );
  }
  // A Latin separator beside Arabic takes the paragraph's direction and lands
  // on the wrong side of the word before it: «Slabs!I19 ;sl_k» printed the
  // semicolon at the start of the next line. The separators an Arabic line uses
  // are the Arabic comma and the middle dot, and neither has a direction.
  final line = text
      .replaceAll(';', '·')
      .replaceAll('؛', '·')
      .replaceAll(',', '،');
  final refs = RegExp(r'[A-Za-z]+![A-Za-z0-9]+|\d+(?:-\d+)+');
  final spans = <InlineSpan>[];
  var at = 0;
  for (final m in refs.allMatches(line)) {
    if (m.start > at) {
      spans.add(TextSpan(text: line.substring(at, m.start)));
    }
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(m.group(0)!, style: style),
        ),
      ),
    );
    at = m.end;
  }
  if (at < line.length) spans.add(TextSpan(text: line.substring(at)));
  return Text.rich(TextSpan(style: style, children: spans));
}

class SheetFixed extends StatelessWidget {
  const SheetFixed({
    super.key,
    required this.label,
    required this.value,
    this.source,
  });
  final String label, value;
  final String? source;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.palette.muted,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.palette.inkSoft,
            ),
          ),
          if (source != null && source!.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(
              source!,
              style: TextStyle(
                fontSize: 8.5,
                letterSpacing: track(0.8),
                color: context.palette.mutedDeep,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// How loud a notice is.
///
/// A notice that says what a screen is doing is information, and reads as a
/// quiet strip. A notice that says the numbers must not be built from is a
/// barrier, and it has to look like one: the same soft strip carried
/// "NOT VERIFIED - DO NOT USE FOR FINAL DESIGN" for a while, and a page of grey
/// small print is not what stops a number being used. [severe] is the styling
/// the panel screen already used for its barrier, kept identical here so the
/// app says one thing one way.
enum NoticeTone { notice, severe }

class NoticeStrip extends StatelessWidget {
  const NoticeStrip({super.key, this.text, this.tone});

  /// The line, when a screen wants its own. Null is the app's notice.
  final String? text;

  /// Null lets the text decide: the app's own notice is the barrier, any other
  /// line a screen passes in is information.
  final NoticeTone? tone;

  @override
  Widget build(BuildContext context) {
    final severe = tone == NoticeTone.severe || (tone == null && text == null);
    final p = context.palette;
    return Container(
      padding: EdgeInsets.all(severe ? 12 : 13),
      decoration: BoxDecoration(
        color: severe
            ? p.review.withValues(alpha: 0.10)
            : p.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(severe ? 6 : 14),
        border: Border.all(
          color: severe ? p.review : p.fill.withValues(alpha: 0.09),
        ),
      ),
      child: Row(
        children: [
          Icon(
            severe ? Icons.warning_amber_rounded : Icons.info_outline,
            size: severe ? 18 : 15,
            color: severe ? p.review : const Color(0xFFC77700),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text ?? tr('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN'),
              style: TextStyle(
                fontSize: severe ? 12 : 10,
                height: severe ? 1.5 : 1.4,
                letterSpacing: severe ? 0 : 0.8,
                fontWeight: severe ? FontWeight.w700 : null,
                color: severe ? p.review : p.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The card the drawings sit in.
BoxDecoration sheetCard(SheetPalette p) => BoxDecoration(
  borderRadius: BorderRadius.circular(16),
  gradient: const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0x14FFFFFF), Color(0x04FFFFFF)],
  ),
  border: Border.all(color: p.fill.withValues(alpha: 0.10)),
);

/// The half of an engine label the sheet shows.
///
/// Engine labels are written "Arabic | English". The sheet used to take the
/// English half whatever the language was, so every row on an Arabic sheet
/// named itself in English. This takes the Arabic half when the sheet is
/// Arabic, the English half otherwise, and returns a label with no separator
/// as it is.
String localized(String s) {
  if (!s.contains('|')) return s;
  final parts = s.split('|');
  final ar = parts.first.trim();
  final en = parts.last.trim();
  if (isArabic) return ar.isEmpty ? en : ar;
  return en.isEmpty ? ar : en;
}

/// Engine labels in this app are written "Arabic | English"; the screen shows
/// the English half only, and leaves a label that has no English as it is.
String englishOnly(String s) {
  if (!s.contains('|')) return s;
  final right = s.split('|').last.trim();
  return right.isEmpty ? s.split('|').first.trim() : right;
}

/// One line, once: this project was started by opening the module, not by him.
class _StartedOnOpen extends StatelessWidget {
  const _StartedOnOpen();

  /// An icon, not a strip.
  ///
  /// The sentence is worth having once and is noise every time after that: it
  /// took a line off the top of every module screen. The information is still
  /// here, one tap away, and the strip is gone.
  @override
  Widget build(BuildContext context) => Padding(
    // 6 px under it, not 0: at 0 the icon sat on the same line as the first
    // row of the sheet and read as covering it.
    padding: const EdgeInsets.fromLTRB(20, 2, 14, 6),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: InkWell(
        onTap: () => showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            backgroundColor: context.palette.card,
            content: Text(
              tr(
                'This project was started when you opened this screen, with the same numbers the New project form opens on. Rename it in Projects.',
              ),
              style: TextStyle(
                fontSize: 12,
                height: lineHeight(1.5),
                color: context.palette.inkSoft,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(c).pop(),
                child: Text(tr('Got it')),
              ),
            ],
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline, size: 14, color: context.palette.muted),
            const SizedBox(width: 6),
            Text(
              tr('New project'),
              style: TextStyle(
                fontSize: 9.5,
                letterSpacing: track(0.6),
                color: context.palette.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A guide that belongs to the sheet it explains, written where a reader looks
/// for content: named, with the sentence that says what is inside it. It used
/// to be a book icon in the top bar, where it was one of four icons and read as
/// chrome rather than as a page about the screen you are on.
class GuideRow extends StatelessWidget {
  const GuideRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        // One line, not two. The guide is the least informative thing on the
        // sheet and it sat as a two-line card above the first result: the code,
        // the clause and the page are worth a line, and the line is what keeps
        // the numbers on the first screen.
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.fill.withValues(alpha: 0.12)),
            color: p.fill.withValues(alpha: 0.04),
          ),
          child: Row(
            children: [
              Icon(Icons.menu_book_outlined, size: 15, color: p.brand),
              const SizedBox(width: 8),
              Text(
                tr(title),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(subtitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 9.5, color: p.muted),
                ),
              ),
              Icon(Icons.chevron_right, size: 16, color: p.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// The strip a screen shows when the project has not set the values it designs
/// on: what is missing, and what the screen did about it.
class _UnsetInputs extends StatefulWidget {
  const _UnsetInputs({required this.unset, this.counted = true});

  final List<String> unset;

  /// Whether this line carries the count. False when the sheet already says how
  /// many are missing above it.
  final bool counted;

  @override
  State<_UnsetInputs> createState() => _UnsetInputsState();
}

class _UnsetInputsState extends State<_UnsetInputs> {
  /// Whether the list of what is missing is open. Closed by default: the count
  /// is the fact, and the names are what he opens when he is ready to type.
  bool _open = false;

  List<String> get unset => widget.unset;

  /// The closed line: the first thing he has to set, by name, and how far he
  /// still has to go.
  ///
  /// The count alone makes him tap to find out whether he can act at all, and
  /// the whole list is a form that pushes every number off the first screen.
  /// One name and a count is both: what to type first, and the size of the
  /// job. The rest is one tap away, which is where the list lives.
  String get _closedLine {
    // An entry is "what - where", and where is where he sets it. Folding the
    // two into the sentence put the verb after the location: 'Combined footing
    // haunch thickness - Footings screen, beside the single footing haunch is
    // not set' is a sentence a reader has to parse twice. The location goes in
    // brackets after the verb, and the count is its own clause.
    final parts = unset.first.split(' — ');
    final what = tr(parts.first);
    final where = parts.length > 1 ? tr(parts.sublist(1).join(' — ')) : null;
    final one = where == null
        ? trf('Not computed: {0} is not set', [what])
        : trf('Not computed: {0} is not set ({1})', [what, where]);
    if (unset.length == 1) return one;
    return trf('{0}, and {1} more', [one, '${unset.length - 1}']);
  }

  @override
  Widget build(BuildContext context) {
    final line = TextStyle(
      fontSize: 11,
      height: lineHeight(1.45),
      fontWeight: FontWeight.w700,
      color: context.palette.ink,
    );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.palette.fail.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.palette.fail.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => setState(() => _open = !_open),
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  size: 15,
                  color: context.palette.fail,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.counted ? _closedLine : tr('What is not set'),
                    style: line,
                  ),
                ),
                Icon(
                  _open ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: context.palette.fail,
                ),
              ],
            ),
          ),
          if (!_open) ...[
            const SizedBox(height: 6),
            // The numbers below are worked out on what he has entered so far,
            // and a reader takes a number under a section as a design. The tag
            // is here, above every section, so the first glance says it: the
            // strip alone named the gap and left the numbers looking final.
            //
            // It is enough because this strip is fixed under the tabs and stays
            // on the screen while the numbers scroll past it. If it is ever made
            // to scroll with them, the tag alone is not enough and every section
            // needs its own mark.
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: context.palette.fail,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                tr('PROVISIONAL'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9.5,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: context.palette.ground,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr('Every number below is worked out on the inputs entered so '
                  'far, and is not a design.'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10.5,
                height: lineHeight(1.4),
                color: context.palette.ink,
              ),
            ),
          ],
          if (_open) ...[
            const SizedBox(height: 6),
            Text(tr('Not computed: the project has not set:'), style: line),
            const SizedBox(height: 6),
            // One name per line behind a box. A comma list of twelve names is a
            // sentence nobody reads: the reader has to count on his fingers to
            // find the one he has not set.
            for (final u in unset)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.only(top: 3),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: context.palette.fail,
                          width: 1.2,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        tr(u),
                        style: TextStyle(
                          fontSize: 11,
                          height: lineHeight(1.3),
                          color: context.palette.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// The three controls every sheet carries, in one place.
///
/// Copied from the dashboard's own bar (the deck's phone bar): the language
/// pill, the theme toggle and the bell that counts what needs attention. They
/// were written for that one screen and passed in its own `actions`; they live
/// in the chrome now, so every sheet draws the same three at the same sizes and
/// no screen repeats them. The count is passed in - zero on a screen with
/// nothing to count, and the bell then draws no number.
class SheetBarActions extends StatelessWidget {
  const SheetBarActions({
    super.key,
    this.attention = 0,
    this.onMenu,
    this.screenTitle = '',
    this.iconSize = 24,
    this.touchSize = 48,
  });

  /// The glyph size of the bar's controls, and the square they are touched in.
  /// Both are named here so the bar can be drawn at another size while the
  /// reader picks one, and so no screen carries its own numbers.
  final double iconSize;
  final double touchSize;

  /// The sheet the controls sit in, so the assistant answers about this
  /// element and the report says which screen it came from.
  final String screenTitle;

  /// Opens the drawer. Null on a bar that has no drawer to open.
  final VoidCallback? onMenu;

  /// How many things want the reader's attention: a failing check, a project
  /// line with no value. Zero draws no badge and the sheet says so.
  final int attention;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget action(Widget child) => Padding(
      padding: const EdgeInsetsDirectional.only(start: 1),
      child: child,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The menu is the group's first child, and the first child is the right
        // edge in Arabic: the drawer sits where the thumb looks for it and the
        // language sits at the group's other end.
        if (onMenu != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 2),
            child: IconButton(
              key: const ValueKey('sheet-drawer-button'),
              onPressed: onMenu,
              icon: Icon(Icons.menu, size: iconSize, color: p.ink),
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(minWidth: touchSize, minHeight: touchSize),
              tooltip: tr('Modules'),
            ),
          ),
        // The user's decision, 27 December: this bar carries four controls -
        // the language, the theme, the assistant and the drawer. The report
        // flag and the attention bell left it and live in the drawer instead:
        // the flag is not a daily control, and an offline app has no
        // notifications for a bell to count. Both are still one tap away, and
        // nothing is to put them back in this bar unless he asks for them.
        action(AssistantAction(screenTitle: screenTitle)),
        action(
          IconButton(
            onPressed: () => AppState.instance.setThemeMode(
              AppState.instance.themeMode == 'dark' ? 'light' : 'dark',
            ),
            icon: Icon(
              AppState.instance.themeMode == 'dark'
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              size: iconSize,
              color: p.ink,
            ),
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: touchSize, minHeight: touchSize),
            tooltip: tr('Theme'),
          ),
        ),
        action(
          GestureDetector(
            onTap: () => AppState.instance.setLanguage(isArabic ? 'en' : 'ar'),
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.hairline),
              ),
              child: Text(
                isArabic ? 'EN' : 'عربي',
                style: const TextStyle(
                  fontFamilyFallback: [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _attention(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final p = context.palette;
        return AlertDialog(
          backgroundColor: p.card,
          title: Text(
            tr('Needs attention'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          content: Text(
            attention == 0
                ? tr('nothing on this screen needs attention')
                : trf('{0} checks over their limit', ['$attention']),
            style: TextStyle(fontSize: 12, height: 1.4, color: p.muted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(tr('Close')),
            ),
          ],
        );
      },
    );
  }
}
