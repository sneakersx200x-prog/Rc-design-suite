import 'package:material_ui/material_ui.dart';

import 'design/tokens.dart';

import 'theme.dart';

/// One quiet line for the screens whose numbers the app still computes for
/// itself.
///
/// It is a stopgap with a named end: each screen loses this line in the same
/// commit that moves it onto the workbook's own formulas. It says what is true
/// and nothing more, because a screen that shouts reads as unfinished, and a
/// screen that says nothing reads as the sheet.
class PortNotice extends StatelessWidget {
  const PortNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cPanel,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF24405A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'أرقام هذه الشاشة من حساب التطبيق، والشيت هو المرجع.',
            style: TextStyle(color: kCoverFace, fontSize: 11, height: 1.5),
          ),
          Text(
            "Numbers on this screen are the app's own for now. "
            'The workbook remains the reference.',
            style: TextStyle(
              color: Color(0xFF7E93A8),
              fontSize: 9,
              height: lineHeight(1.5),
            ),
          ),
        ],
      ),
    );
  }
}
