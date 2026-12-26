// Dialogs on the sheet language.
//
// A confirmation is the last place a screen should stop looking like itself: the
// moment the app asks "delete this?", the answer needs to be the most legible
// thing on the screen. So the dialog is the same navy card, the same hairline,
// the same 11px labels, and the destructive action is the only red word.

import 'package:material_ui/material_ui.dart';
import '../design/tokens.dart';

import '../l10n.dart';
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
    this.confirmOnly = false,
    this.onConfirm,
    this.confirmEnabled = true,
    this.footer,
  });

  final String title, body;
  final Widget? field;
  final String confirmLabel, cancelLabel;
  final bool danger;

  /// A gate rather than a question: one action, and no way past the dialog.
  ///
  /// The cancel button is not built, the barrier does not close it and the back
  /// button does not pop it. Everything that asks a question keeps the pair of
  /// actions, because a question with one answer is not a question.
  final bool confirmOnly;

  /// Runs instead of closing the dialog. The update gate needs its action to
  /// open the download and leave the dialog standing, so it cannot pop.
  final VoidCallback? onConfirm;

  /// False greys the action out while there is nothing to press yet, which is
  /// how a download in progress says so without a button that does nothing.
  final bool confirmEnabled;

  /// One small line under the actions, for a fact that is read after the choice
  /// rather than before it: which build is on the phone and which one is being
  /// offered. Null on the dialogs that have nothing to add.
  final Widget? footer;

  /// Arabic letters join, so tracking them apart breaks the word. The label is
  /// tracked only where the script allows it.
  double get _labelSpacing => isArabic ? 0 : 1.2;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !confirmOnly,
      child: Dialog(
        backgroundColor: Colors.transparent,
        // Dialog already lifts by the keyboard; adding the inset here as well
        // counts it twice and pushes the actions off the top.
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
          decoration: BoxDecoration(
            color: MColors.navy900,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: context.palette.fill.withValues(alpha: 0.12),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The words and the field take the room that is left and scroll
              // inside it; the pair of actions below does not scroll. A dialog
              // whose whole column scrolls still puts its buttons past the
              // bottom at a large font, which is the state he reported: the
              // keyboard up, the buttons on the screen edge and dead to touch.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: context.palette.ink,
                        ),
                      ),
                      if (body.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          body,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                            fontSize: 12.5,
                            height: lineHeight(1.55),
                            color: context.palette.inkSoft,
                          ),
                        ),
                      ],
                      if (field != null) ...[
                        const SizedBox(height: 16),
                        field!,
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!confirmOnly)
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        cancelLabel,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 10.5,
                          letterSpacing: _labelSpacing,
                          fontWeight: FontWeight.w700,
                          color: context.palette.muted,
                        ),
                      ),
                    ),
                  if (!confirmOnly) const SizedBox(width: 8),
                  TextButton(
                    onPressed: !confirmEnabled
                        ? null
                        : onConfirm ??
                              () =>
                                  Navigator.pop(context, _DialogResult.confirm),
                    style: TextButton.styleFrom(
                      backgroundColor: danger
                          ? context.palette.fail.withValues(alpha: 0.16)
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
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 10.5,
                        letterSpacing: _labelSpacing,
                        fontWeight: FontWeight.w700,
                        color: danger
                            ? const Color(0xFFFFB4AB)
                            : context.palette.ink,
                      ),
                    ),
                  ),
                ],
              ),
              if (footer != null) ...[const SizedBox(height: 10), footer!],
            ],
          ),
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
