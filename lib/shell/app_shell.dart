import 'package:flutter/material.dart';

import '../data/nav_items.dart';
import '../screens/dashboard_screen.dart';
import '../screens/placeholder_screen.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'bottom_nav.dart';
import 'sidebar.dart';
import 'top_bar.dart';

/// Responsive frame: sidebar (280) / rail (76) / bottom bar, top bar, page.
class AppShell extends StatelessWidget {
  const AppShell({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AppState app = context.app;
    final ScreenClass sc = context.screenClass;
    final AppTokens t = context.tokens;

    final Widget page = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      // Default layout is a loose, centred Stack: a short page (the dashboard on a
      // tall window) would float in the middle. Expand so pages fill the area.
      layoutBuilder: (Widget? current, List<Widget> previous) => Stack(
        fit: StackFit.expand,
        children: <Widget>[...previous, if (current != null) current],
      ),
      child: KeyedSubtree(
        key: ValueKey<String>(app.navId),
        child: app.navId == 'dashboard'
            ? const DashboardScreen()
            : PlaceholderScreen(item: Nav.byId(app.navId)),
      ),
    );

    if (sc == ScreenClass.mobile) {
      return Scaffold(
        backgroundColor: t.bg,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const TopBar(compact: true),
              Expanded(child: page),
            ],
          ),
        ),
        bottomNavigationBar: const BottomNav(),
      );
    }

    return Scaffold(
      backgroundColor: t.bg,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Sidebar(expanded: sc == ScreenClass.desktop),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const TopBar(compact: false),
                Expanded(child: page),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
