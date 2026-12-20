import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'home_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The project has to be on hand before the first screen builds, so a typed
  // value is never briefly replaced by a default on launch.
  await AppState.instance.ensureLoaded();
  runApp(const RcDesignSuiteApp());
}

class RcDesignSuiteApp extends StatelessWidget {
  const RcDesignSuiteApp({super.key});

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
        textDirection: TextDirection.rtl,
        child: HomeScreen(),
      ),
    );
  }
}
