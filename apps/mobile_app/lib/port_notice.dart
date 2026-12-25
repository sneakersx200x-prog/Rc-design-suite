import 'package:material_ui/material_ui.dart';

import 'design/tokens.dart';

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
    // The line is a card on the sheet like any other, so it takes the sheet's
    // colours. It used to carry the navy of the cover - which was right on the
    // black sheet and wrong on the paper one, where it stayed a navy block in a
    // white page.
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'أرقام هذه الشاشة من حساب التطبيق، والشيت هو المرجع.',
            style: TextStyle(color: p.ink, fontSize: 11, height: 1.5),
          ),
          Text(
            "Numbers on this screen are the app's own for now. "
            'The workbook remains the reference.',
            style: TextStyle(color: p.muted, fontSize: 9, height: 1.5),
          ),
        ],
      ),
    );
  }
}
