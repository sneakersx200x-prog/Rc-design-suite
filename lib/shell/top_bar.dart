import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../data/nav_items.dart';
import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';
import '../widgets/brand_mark.dart';
import '../widgets/pressable.dart';
import '../widgets/segmented.dart';

/// Top bar. [compact] = phone layout (brand + title + two actions).
class TopBar extends StatelessWidget {
  const TopBar({Key? key, required this.compact}) : super(key: key);

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AppState app = context.app;
    final bool ar = context.isAr;
    final double width = MediaQuery.sizeOf(context).width;
    final String page = Nav.byId(app.navId).label(ar);

    final Widget themeBtn = _IconBtn(
      icon: t.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
      tooltip: context.tr('Toggle theme', 'تبديل الوضع'),
      onTap: app.toggleTheme,
    );
    final Widget bellBtn = _IconBtn(
      icon: Icons.notifications_none_rounded,
      tooltip: context.tr('Notifications', 'الإشعارات'),
      dot: true,
      onTap: () {},
    );

    if (compact) {
      return Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: t.bg,
          border: Border(bottom: BorderSide(color: t.border)),
        ),
        child: Row(
          children: <Widget>[
            const BrandMark(size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                page,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(context, size: 17, weight: FontWeight.w700),
              ),
            ),
            Pressable(
              onTap: () => app.setArabic(!ar),
              radius: 10,
              color: t.surface,
              border: Border.all(color: t.border),
              child: SizedBox(
                width: 42,
                height: 38,
                child: Center(
                  child: Text(
                    ar ? 'EN' : 'ع',
                    style: ts(context, size: ar ? 12.5 : 15, weight: FontWeight.w700, color: t.muted),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            themeBtn,
            const SizedBox(width: 8),
            bellBtn,
          ],
        ),
      );
    }

    final bool showSearch = width >= 1500;
    final TextStyle faint = ts(context, size: 13, color: t.faint);

    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: width >= 1280 ? 28 : 20),
      decoration: BoxDecoration(
        color: t.bg,
        border: Border(bottom: BorderSide(color: t.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(text: context.tr('Projects', 'المشاريع'), style: faint),
                  TextSpan(text: '   /   ', style: faint),
                  TextSpan(
                    text: ar ? Sample.projectAr : Sample.projectEn,
                    style: ts(context, size: 13, color: t.muted),
                  ),
                  TextSpan(text: '   /   ', style: faint),
                  TextSpan(text: page, style: ts(context, size: 13, weight: FontWeight.w600)),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 16),
          if (showSearch) ...<Widget>[
            const _SearchBox(),
            const SizedBox(width: 12),
          ],
          Segmented<bool>(
            options: const <SegOption<bool>>[
              SegOption<bool>(false, 'EN'),
              SegOption<bool>(true, 'عربي'),
            ],
            value: ar,
            onChanged: app.setArabic,
          ),
          const SizedBox(width: 10),
          themeBtn,
          const SizedBox(width: 8),
          bellBtn,
          const SizedBox(width: 12),
          _ExportButton(label: context.tr('Export report', 'تصدير التقرير')),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({
    Key? key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.dot = false,
  }) : super(key: key);

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Pressable(
      onTap: onTap,
      radius: 10,
      color: t.surface,
      border: Border.all(color: t.border),
      tooltip: tooltip,
      child: SizedBox(
        width: 38,
        height: 38,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Icon(icon, size: 18, color: t.muted),
            if (dot)
              PositionedDirectional(
                top: 9,
                end: 10,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: t.rose,
                    shape: BoxShape.circle,
                    border: Border.all(color: t.surface, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Container(
      width: 300,
      height: 38,
      padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.search, size: 18, color: t.faint),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('Search modules, elements…', 'ابحث في الوحدات والعناصر…'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(context, size: 13, color: t.faint),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: t.surfaceAlt,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: t.border),
            ),
            child: Text('Ctrl K', style: ts(context, size: 10.5, weight: FontWeight.w600, color: t.faint)),
          ),
        ],
      ),
    );
  }
}

class _ExportButton extends StatelessWidget {
  const _ExportButton({Key? key, required this.label}) : super(key: key);

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return SizedBox(
      height: 38,
      child: Pressable(
        onTap: () {},
        radius: 10,
        color: t.inverse,
        hoverColor: t.inverse.op(0.88),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.file_download_outlined, size: 17, color: t.onInverse),
              const SizedBox(width: 8),
              Text(label, maxLines: 1, style: ts(context, size: 13, weight: FontWeight.w600, color: t.onInverse)),
            ],
          ),
        ),
      ),
    );
  }
}
