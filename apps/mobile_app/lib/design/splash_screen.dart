// The first screen: his mark, his name, and the one line that says what the
// app is. No photograph and no stock image; the mark is the identity.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'widgets.dart';
import '../app_identity.dart';
import '../l10n.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.onStart});

  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [MColors.navy950, MColors.navy900, MColors.navy800],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              MSpace.xl,
              MSpace.xxl,
              MSpace.xl,
              MSpace.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(flex: 2),
                Center(
                  child: Image.asset(
                    'assets/brand/mark.png',
                    width: 108,
                    height: 108,
                  ),
                ),
                const SizedBox(height: MSpace.xl),
                const Text(
                  kAppName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: MSpace.sm),
                Text(
                  'Structural design from the workbook',
                  textAlign: TextAlign.center,
                  style: MTypeOnNavy.of(context).body,
                ),
                const Spacer(flex: 3),
                MPrimaryButton(
                  label: tr('Get started'),
                  icon: Icons.arrow_forward,
                  onPressed: onStart,
                ),
                const SizedBox(height: MSpace.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.offline_bolt_outlined,
                      size: 16,
                      color: Color(0xFF8CA0B8),
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Works offline. The workbook stays the reference.',
                        style: MTypeOnNavy.of(context).caption,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
