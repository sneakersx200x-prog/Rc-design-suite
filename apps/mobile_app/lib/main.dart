import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'app_theme.dart';
import 'design/tokens.dart' as palette;
import 'design/home_premium.dart';
import 'design/splash_vector.dart';
import 'launch_intro.dart';
import 'eval/workbook_source.dart';
import 'app_route.dart';
import 'update/update_gate.dart';

/// The one navigator. The launch check asks the network from outside any build
/// method, and the dialog it may raise has to land on whatever screen is up.
final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The semantics tree, compiled in with --dart-define=A11Y=true. It is what a
  // screen reader uses, and it is also the only way a browser harness can name
  // a control: a Flutter page is a canvas, so a click by coordinate lands on
  // whatever happens to be there. With the tree on, every button and field is a
  // node with its label, and the harness clicks the label.
  if (const bool.fromEnvironment('A11Y')) {
    WidgetsBinding.instance.ensureSemantics();
  }
  // The project has to be on hand before the first screen builds, so a typed
  // value is never briefly replaced by a default on launch.
  await AppState.instance.ensureLoaded();
  runApp(const RcDesignSuiteApp());
}

/// Splash, then home. The splash carries the drawing; the home is the same
/// sheet.
class _Entry extends StatelessWidget {
  const _Entry();

  @override
  Widget build(BuildContext context) {
    // The splash is built first and always, and the opening film is laid over
    // it. So a video that fails to load, or a platform that has none, leaves a
    // finished splash on screen instead of a black frame, and nothing waits on
    // the film to finish starting.
    return LaunchIntro(
      child: SplashVector(
        onStart: () =>
            Navigator.of(context)
                .pushReplacement(appRoute<void>((_) => const HomePremium())),
      ),
    );
  }
}

class RcDesignSuiteApp extends StatefulWidget {
  const RcDesignSuiteApp({super.key});

  @override
  State<RcDesignSuiteApp> createState() => _RcDesignSuiteAppState();
}

class _RcDesignSuiteAppState extends State<RcDesignSuiteApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // A phone kills a backgrounded app without warning. Everything typed is
    // written before that happens, not four hundred milliseconds later.
    WidgetsBinding.instance.addObserver(this);
    // Reopen the file from the last run while the splash is on screen, so the
    // first screen he reaches already has his numbers.
    WorkbookFiles.restore();
    // Ask which release is the newest, beside the splash and not in front of
    // it. This is the launch ask; a return from the background asks again. The answer only ever adds the update gate: a missing network, a
    // timeout, an HTTP error or a body that is not what was expected all leave
    // the app opening exactly as it did.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(UpdateGate.check(_navigatorKey));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The debounce is 400 ms and a phone can kill a backgrounded app inside
    // that window. Every state that can come before a kill writes the project
    // first, so the last thing typed is on disk before the process goes.
    if (AppState.mustFlushOn(state)) unawaited(AppState.instance.flush());
    // Coming back asks the question again, once. A launch that was closed
    // inside the six-second timeout used to say nothing at all, and he would be
    // told nothing while a newer release was published. UpdateGate drops the
    // call when a check is already running, when the notice is already up, or
    // when the last answer is seconds old, so this is one ask and not a poll.
    if (state == AppLifecycleState.resumed) {
      unawaited(UpdateGate.check(_navigatorKey, onResume: true));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The language and the theme are the project's own settings: they are read
    // here, at the root, so a switch applies to the whole app at once and a
    // restart opens on the same choice.
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.revision,
      builder: (context, _, child) {
        final mode = AppState.instance.themeMode;
        final arabic = AppState.instance.language == 'ar';
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'ASTRUCT',
          debugShowCheckedModeBanner: false,
          theme: appTheme(Brightness.light),
          darkTheme: appTheme(Brightness.dark),
          // The palette follows the tree, so a light theme handed to the app
          // paints light everywhere rather than only where the project setting
          // is read.
          // The language is applied here, above the navigator, so every route
          // the app pushes is in the reader's direction and not only the home
          // screen. Wrapping `home` left every pushed screen left to right.
          builder: (context, child) {
            palette.Sheet.follow(Theme.of(context).brightness);
            // A corner readout, compiled in only with --dart-define=DIAG=true.
            // It says what the screen is actually painting with: the brightness
            // the tree reports, the palette the app chose, and the three tokens
            // that make a card, an icon and a ground. A screenshot then answers
            // "wrong colours" and "did not rebuild" without a guess.
            const diag = bool.fromEnvironment('DIAG');
            if (diag) {
              debugPrint(
                'DIAG theme=${Theme.of(context).brightness} '
                'mode=${AppState.instance.themeMode} '
                'palette=${palette.Sheet.p.ink}',
              );
            }
            // The language and the theme are read as statics by every screen
            // (tr() and Sheet.p), and a pushed route's page is built once and
            // kept: changing either of them left the route on screen with the
            // old words and the old colours, and rebuilt only the widgets that
            // happened to depend on Directionality. That is how a screen came
            // out half light and half dark. Keying the tree on the two settings
            // rebuilds every route from scratch when one of them changes; the
            // cost is that a switch returns to the home screen, which is what a
            // language or theme change looks like in most apps anyway.
            final tree = KeyedSubtree(
              key: ValueKey<String>('$arabic-$mode'),
              child: Directionality(
                textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              ),
            );
            if (!diag) return tree;
            final p = palette.Sheet.p;
            return Stack(
              children: [
                tree,
                Positioned(
                  top: 2,
                  left: 2,
                  child: IgnorePointer(
                    child: Container(
                      color: const Color(0xCC000000),
                      padding: const EdgeInsets.all(3),
                      child: Text(
                        'DIAG br=${Theme.of(context).brightness.name} '
                        'mode=${AppState.instance.themeMode} '
                        'ink=${p.ink.toARGB32().toRadixString(16)} '
                        'card=${p.card.toARGB32().toRadixString(16)} '
                        'ground=${p.ground.toARGB32().toRadixString(16)}',
                        style: const TextStyle(
                          fontSize: 9,
                          color: Color(0xFF00FF66),
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          themeMode: switch (mode) {
            'light' => ThemeMode.light,
            'system' => ThemeMode.system,
            _ => ThemeMode.dark,
          },
          // The home route is keyed on the language and the theme. A pushed
          // screen rebuilds through appRoute, which listens to the same
          // revision; the root route has no such wrapper, so a theme switch
          // repainted the Settings screen he was on and left the home screen in
          // the old palette behind it - the half-light, half-dark screen he
          // recorded, and the "dark and white do not work" he reported. A new
          // key gives a new element, so the whole home tree is built again in
          // the new theme on the same frame.
          home: KeyedSubtree(
            key: ValueKey('${AppState.instance.language}-${mode}'),
            child: const _Entry(),
          ),
        );
      },
    );
  }
}
