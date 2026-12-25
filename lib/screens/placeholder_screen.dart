import 'package:flutter/material.dart';

import '../data/models.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

/// Stand-in for modules that are not designed yet.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({Key? key, required this.item}) : super(key: key);

  final NavItem item;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final bool ar = context.isAr;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: t.border),
                ),
                child: Icon(item.icon, size: 28, color: t.muted),
              ),
              const SizedBox(height: 20),
              Text(
                item.label(ar),
                textAlign: TextAlign.center,
                style: ts(context, size: 22, weight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                  'This module screen is the next step. Cards, charts and tokens from the dashboard are reusable here.',
                  'شاشة هذه الوحدة هي الخطوة التالية. كروت ورسومات الداشبورد قابلة لإعادة الاستخدام هنا.',
                ),
                textAlign: TextAlign.center,
                style: ts(context, size: 13.5, color: t.muted, height: 1.5),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: t.border),
                ),
                child: Text(
                  context.tr('Coming next', 'قريبًا'),
                  style: ts(context, size: 12, weight: FontWeight.w600, color: t.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
