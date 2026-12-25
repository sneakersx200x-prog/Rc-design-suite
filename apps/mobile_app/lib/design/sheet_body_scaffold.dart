// The same sheet as SheetScaffold, for a screen whose body is not a list.
//
// SheetScaffold always lays its children out in one ListView, which is right
// for a sheet of fields and wrong for a screen with a button pinned under the
// scroll or a list that has to fill the space it is given. Those two screens
// still have to read as the same sheet as every other one, so the chrome -
// the navy ground with its blueprint grid, the bar with the module's own state
// word - lives here as well, and the body arrives whole.
//
// It is deliberately separate from SheetScaffold rather than a second mode of
// it: a body slot on that widget would be a second way to build every one of
// the screens that already pass children, and the screens that need this are
// two.

import 'package:material_ui/material_ui.dart';

import 'iso_frame.dart';
import 'sheet_scaffold.dart';
import 'tokens.dart';

class SheetBodyScaffold extends StatelessWidget {
  const SheetBodyScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    this.stateWord,
    this.stateColor,
    this.stateHint,
    this.actions,
    required this.body,
  });

  final String title, subtitle;
  final String? stateWord;
  final Color? stateColor;
  final String? stateHint;
  final List<Widget>? actions;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.ground,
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
            Positioned.fill(
              child: CustomPaint(
                painter: SheetGrid(color: context.palette.grid),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  SheetTopBar(
                    title: title,
                    subtitle: subtitle,
                    stateWord: stateWord,
                    stateColor: stateColor,
                    stateHint: stateHint,
                    actions: actions,
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
