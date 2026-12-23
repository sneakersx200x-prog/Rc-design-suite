// Dialogs on the sheet language.
//
// A confirmation is the last place a screen should stop looking like itself: the
// moment the app asks "delete this?", the answer needs to be the most legible
// thing on the screen. So the dialog is the same navy card, the same hairline,
// the same 11px labels, and the destructive action is the only red word.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class SheetDialog extends StatelessWidget {
  const SheetDialog({
    super.key,
    required this.title,
    required this.body,
    this.field,
    this.confirmLabel = 'SAVE',
    this.cancelLabel = 'CANCEL',
    this.danger = false,
  });

  final String title, body;
  final Widget? field;
  final String confirmLabel, cancelLabel;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
        decoration: BoxDecoration(
          color: MColors.navy900,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Sheet.p.fill.withValues(alpha: 0.12)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Sheet.p.ink,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 12.5,
                height: 1.55,
                color: Sheet.p.inkSoft,
              ),
            ),
            if (field != null) ...[const SizedBox(height: 16), field!],
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    cancelLabel,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 10.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                      color: Sheet.p.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () =>
                      Navigator.pop(context, _DialogResult.confirm),
                  style: TextButton.styleFrom(
                    backgroundColor: danger
                        ? Sheet.p.fail.withValues(alpha: 0.16)
                        : MColors.blue600,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: Text(
                    confirmLabel,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 10.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                      color: danger ? const Color(0xFFFFB4AB) : Sheet.p.ink,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _DialogResult { confirm }

/// True when the dialog was confirmed.
bool confirmed(Object? result) => result == _DialogResult.confirm;

/// Pop the dialog the way its confirm button does. A field that submits on the
/// keyboard has to come back through here, or the caller reads the submission
/// as a cancel and nothing happens.
void popConfirmed(BuildContext context) =>
    Navigator.pop(context, _DialogResult.confirm);
