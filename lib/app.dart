import 'package:flutter/material.dart';

import 'shell/app_shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

/// Root widget. [webFonts] = false disables Google Fonts (tests / offline).
class AstructApp extends StatefulWidget {
  const AstructApp({Key? key, this.webFonts = true}) : super(key: key);

  final bool webFonts;

  @override
  State<AstructApp> createState() => _AstructAppState();
}

class _AstructAppState extends State<AstructApp> {
  late final AppState _state = AppState(webFonts: widget.webFonts);

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: Builder(
        builder: (BuildContext context) {
          final AppState s = AppScope.of(context);
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'ASTRUCT',
            themeMode: s.themeMode,
            theme: AppTheme.build(Brightness.light, isAr: s.isAr, webFonts: widget.webFonts),
            darkTheme: AppTheme.build(Brightness.dark, isAr: s.isAr, webFonts: widget.webFonts),
            // RTL without flutter_localizations: wrap the whole app.
            builder: (BuildContext context, Widget? child) {
              return Directionality(
                textDirection: s.isAr ? TextDirection.rtl : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
