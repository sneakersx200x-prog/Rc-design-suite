// The bar at the foot of every screen.
//
// The drawer is how a reader moves sideways from where they are; the bar is how
// they move between the main places the app is made of. Both are on every
// screen, because a reader who has to go back to the home screen to change
// direction is a reader doing the app's work for it.
//
// One bar, not one per screen: the home screen's bar and a sheet's bar were
// built twice, and a bar built twice is a bar that reads differently on the two
// halves of the same app.
//
// No "add project" here. Starting a project is the first thing the home screen
// offers, beside the project card, and it was buried in the bar behind the
// projects list - two taps and a screen away from the one thing the page is
// about.
import 'package:material_ui/material_ui.dart';

import '../app_route.dart';
import '../l10n.dart';
import 'home_deck.dart';
import 'project_data_screen.dart';
import '../projects_screen.dart';
import '../settings_screen.dart';
import 'tokens.dart';
import '../tools_screen.dart';

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({super.key, this.current});

  /// The item that reads as the screen the reader is on. Null on a screen that
  /// is not a main destination, where every item is a way out and none is "here".
  final String? current;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.groundTop,
        border: Border(top: BorderSide(color: context.palette.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children:
                <AppBottomBarItem>[
                      AppBottomBarItem(
                        icon: Icons.home_rounded,
                        label: tr('Home'),
                        active: current == 'home',
                        // The home screen is the first route: returning to it is
                        // popping the stack, not pushing a second copy of the app.
                        onTap: current == 'home'
                            ? null
                            : () =>
                                  Navigator.of(context)
                                      .popUntil((r) => r.isFirst),
                      ),
                      AppBottomBarItem(
                        key: const ValueKey('bar-modules'),
                        icon: Icons.apps,
                        label: tr('Modules'),
                        active: current == 'modules',
                        onTap: current == 'modules'
                            ? null
                            : () => Navigator.of(context).push(
                                appRoute<void>(
                                  (_) => const HomeDeck(barCurrent: 'modules'),
                                ),
                              ),
                      ),
                      AppBottomBarItem(
                        key: const ValueKey('bar-projects'),
                        icon: Icons.folder_outlined,
                        label: tr('Projects'),
                        active: current == 'projects',
                        onTap: () => Navigator.of(
                          context,
                        ).push(appRoute<void>((_) => const ProjectsScreen())),
                      ),
                      AppBottomBarItem(
                        key: const ValueKey('bar-project-data'),
                        icon: Icons.fact_check_outlined,
                        label: tr('Project data'),
                        active: current == 'project-data',
                        onTap: current == 'project-data'
                            ? null
                            : () => Navigator.of(context).push(
                                appRoute<void>(
                                  (_) => const ProjectDataScreen(),
                                ),
                              ),
                      ),
                      AppBottomBarItem(
                        key: const ValueKey('bar-tools'),
                        icon: Icons.build_outlined,
                        label: tr('Tools'),
                        active: current == 'tools',
                        onTap: () => Navigator.of(context)
                            .push(appRoute<void>((_) => const ToolsScreen())),
                      ),
                      AppBottomBarItem(
                        key: const ValueKey('bar-settings'),
                        icon: Icons.settings_outlined,
                        label: tr('Settings'),
                        active: current == 'settings',
                        onTap: () => Navigator.of(
                          context,
                        ).push(appRoute<void>((_) => const SettingsScreen())),
                      ),
                    ]
                    .map<Widget>((item) => Expanded(child: item))
                    .toList(growable: false),
          ),
        ),
      ),
    );
  }
}

class AppBottomBarItem extends StatelessWidget {
  const AppBottomBarItem({
    super.key,
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? context.palette.brand : context.palette.mutedDeep;
    // An item with no screen behind it is a label, not a button: it is inert
    // and it does not swallow a tap that would otherwise do nothing.
    final body = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 9.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
    if (onTap == null) return body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: body,
    );
  }
}
