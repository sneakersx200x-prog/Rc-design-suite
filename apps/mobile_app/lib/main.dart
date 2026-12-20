import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/home_premium.dart';
import 'design/splash_vector.dart';
import 'eval/workbook_source.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
    return SplashVector(
      onStart: () => Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const HomePremium()),
      ),
    );
  }
}

class RcDesignSuiteApp extends StatefulWidget {
  const RcDesignSuiteApp({super.key});

  @override
  State<RcDesignSuiteApp> createState() => _RcDesignSuiteAppState();
}

class _RcDesignSuiteAppState extends State<RcDesignSuiteApp> {
  @override
  void initState() {
    super.initState();
    // Reopen the file from the last run while the splash is on screen, so the
    // first screen he reaches already has his numbers.
    WorkbookFiles.restore();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monsha',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: cInk,
        colorScheme: ColorScheme.fromSeed(
          seedColor: cGold,
          brightness: Brightness.dark,
          surface: cPanel,
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.ltr,
        child: _Entry(),
      ),
    );
  }
}
