import 'package:material_ui/material_ui.dart';

import 'design/home_premium.dart';
import 'ownership.dart';
import 'design/tokens.dart';

// Settings. Nothing here is needed to design: the workbook is a comparison,
// not a dependency, and it is offered here rather than on the home screen so
// the app never reads as a reader of his file.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MColors.navy950,
      appBar: AppBar(
        backgroundColor: MColors.navy950,
        elevation: 0,
        title: const Text('Settings',
            style: TextStyle(fontFamily: 'Manrope', fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
        children: [
          const Text('COMPARE AGAINST A WORKBOOK',
              style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 10,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8CA0B8))),
          const SizedBox(height: 6),
          const Text(
            'The app designs on its own and needs no file. Opening a workbook here is optional and is for '
            'checking only: his sheet\'s stored values are shown beside the app\'s numbers so a difference can '
            'be seen. Nothing on any design screen reads from it.',
            style: TextStyle(fontFamily: 'Manrope', fontSize: 11.5, height: 1.45, color: Color(0xFF9FB2C7)),
          ),
          const SizedBox(height: 14),
          const WorkbookCard(),
          const SizedBox(height: 26),
          const Text('ABOUT',
              style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 10,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8CA0B8))),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => const AboutScreen())),
            behavior: HitTestBehavior.opaque,
            child: Row(children: [
              Expanded(
                child: Text('Ownership and authorship',
                    style: TextStyle(
                        fontFamily: 'Manrope', fontSize: 12.5, color: Color(0xFFE8EFF8))),
              ),
              Icon(Icons.chevron_right, size: 18, color: Color(0xFF8CA0B8)),
            ]),
          ),
          const SizedBox(height: 14),
          const OwnershipNotice(compact: true),
        ],
      ),
    );
  }
}
