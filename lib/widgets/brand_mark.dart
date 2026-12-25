import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

/// The ASTRUCT icon. White tile on dark theme, black tile on light theme.
/// Falls back to a plain "A" tile if the asset is missing.
class BrandMark extends StatelessWidget {
  const BrandMark({Key? key, this.size = 34}) : super(key: key);

  final double size;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Image.asset(
      t.isDark ? 'assets/brand/icon_on_dark.png' : 'assets/brand/icon_on_light.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      errorBuilder: (BuildContext c, Object e, StackTrace? s) {
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.inverse,
            borderRadius: BorderRadius.circular(size * 0.26),
          ),
          child: Text(
            'A',
            style: ts(context, size: size * 0.55, weight: FontWeight.w800, color: t.onInverse),
          ),
        );
      },
    );
  }
}
