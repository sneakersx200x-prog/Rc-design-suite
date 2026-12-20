import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';
import 'theme.dart';

void main() => runApp(const RcDesignSuiteApp());

class RcDesignSuiteApp extends StatelessWidget {
  const RcDesignSuiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RC Design Suite',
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
