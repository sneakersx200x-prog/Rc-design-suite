import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'building_model.dart';
import 'design/model_3d.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'ownership.dart';

/// The building as one solid, opened by tapping the picture on the home screen.
///
/// The picture and this screen read the same model: the card draws the open
/// project's massing, and tapping it opens the model itself. That is the whole
/// point of the card's image, so it is a way in rather than a decoration, and
/// opening another project changes both the picture and this screen because
/// neither of them carries a drawing of its own.
class Model3DScreen extends StatelessWidget {
  const Model3DScreen({super.key, this.model});

  /// The model to draw. Null reads the open project, which is what the home
  /// card passes: the screen then follows the project like the picture does.
  final BuildingModel? model;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = model ?? AppState.instance.model;
    return Scaffold(
      backgroundColor: p.ground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 14, 4),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: tr('Back'),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          Icons.arrow_forward,
                          size: 20,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('The building in 3D'),
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['NotoSansArabic'],
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('Drag to orbit, pinch to zoom'),
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['NotoSansArabic'],
                            fontSize: 10,
                            color: p.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: Model3D(model: m)),
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 4, 14, 6),
              child: OwnershipNotice(compact: true),
            ),
          ],
        ),
      ),
    );
  }
}
