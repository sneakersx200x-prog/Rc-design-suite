// A language switch changes the words, not the screen.
//
// The app used to force the new words by giving every route a new key, which
// throws the screen away and builds it again from its constructor: the state is
// lost and the screen's own work - a design, a list, a drawing - runs again on
// the frame of the tap. That is the hang he described. The language is published
// as an inherited value now, and the screen is rebuilt where it stands.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_route.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/language_scope.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/settings_screen.dart';

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-language');
    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = tmp;
    await AppSettings.instance.load();
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppSettings.instance.resetForTest();
    AppState.instance.project = null;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  Widget root(Widget home) {
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.revision,
      builder: (context, _, child) {
        final arabic = AppState.instance.language == 'ar';
        return MaterialApp(
          builder: (context, child) => LanguageScope(
            code: arabic ? 'ar' : 'en',
            child: Directionality(
              textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: home,
        );
      },
    );
  }

  testWidgets('the screen keeps its state across a language switch', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      root(
        Navigator(
          key: nav,
          onGenerateRoute: (_) =>
              MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink()),
        ),
      ),
    );

    // A screen with state a remount would lose: a field with something typed in
    // it, the way a value on any sheet is typed.
    final field = TextEditingController(text: 'typed by hand');
    addTearDown(field.dispose);
    State? stateBefore;
    final probe = GlobalKey();

    nav.currentState!.push(
      appRoute<void>(
        (_) => _Probe(
          key: probe,
          controller: field,
          onState: (s) => stateBefore ??= s,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(stateBefore, isNotNull);
    expect(find.text('typed by hand'), findsOneWidget);

    AppState.instance.setLanguage('ar');
    await tester.pumpAndSettle();

    // The same State object: the screen was rebuilt, not rebuilt from scratch.
    expect(
      identical(probe.currentState, stateBefore),
      isTrue,
      reason: 'a language switch must not throw the screen away',
    );
    expect(find.text('typed by hand'), findsOneWidget);
    expect(find.text('LANG ar'), findsOneWidget);

    // Let go of the route and of anything it scheduled, so the run ends clean.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a real screen shows the new words after a switch', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    AppState.instance.setLanguage('en');
    await tester.pumpWidget(
      root(
        Navigator(
          key: nav,
          onGenerateRoute: (_) =>
              MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink()),
        ),
      ),
    );
    nav.currentState!.push(appRoute<void>((_) => const SettingsScreen()));
    await tester.pumpAndSettle();
    // Two: the screen's own title, and the bar's label under the same word.
    // Both are on the page the app opens, so both have to change.
    expect(find.text('Settings'), findsNWidgets(2));

    AppState.instance.setLanguage('ar');
    await tester.pumpAndSettle();
    expect(find.text('الإعدادات'), findsNWidgets(2));

    // The screen asks the platform about notifications with a three second
    // timeout; let it land before the test ends.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });
}

class _Probe extends StatefulWidget {
  const _Probe({super.key, required this.controller, required this.onState});

  final TextEditingController controller;
  final void Function(State) onState;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onState(this);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Column(
        children: [
          Text('LANG ${LanguageScope.of(context)}'),
          TextField(controller: widget.controller),
        ],
      ),
    );
  }
}
