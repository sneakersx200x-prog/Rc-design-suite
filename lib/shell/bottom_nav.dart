import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/text.dart';
import '../theme/tokens.dart';

class _BItem {
  const _BItem(this.id, this.icon, this.en, this.ar, this.group);

  final String id;
  final IconData icon;
  final String en;
  final String ar;
  final List<String> group;
}

/// Phone bottom bar: five shortcuts, each owning a group of modules.
class BottomNav extends StatelessWidget {
  const BottomNav({Key? key}) : super(key: key);

  static const List<_BItem> _items = <_BItem>[
    _BItem('dashboard', Icons.space_dashboard_outlined, 'Dashboard', 'النتائج', <String>['dashboard']),
    _BItem('inputs', Icons.tune, 'Inputs', 'المدخلات', <String>['inputs', 'layout', 'loads']),
    _BItem('columns', Icons.view_column_outlined, 'Design', 'التصميم', <String>['slabs', 'beams', 'columns', 'footings']),
    _BItem('boq', Icons.calculate_outlined, 'Quantities', 'الكميات', <String>['boq', 'mix']),
    _BItem('reports', Icons.description_outlined, 'Reports', 'التقارير', <String>['reports', 'tables']),
  ];

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AppState app = context.app;
    final bool ar = context.isAr;

    return Container(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: <Widget>[
              for (final _BItem item in _items)
                Expanded(
                  child: _BottomTile(
                    item: item,
                    selected: item.group.contains(app.navId),
                    label: ar ? item.ar : item.en,
                    onTap: () => app.setNav(item.id),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomTile extends StatelessWidget {
  const _BottomTile({
    Key? key,
    required this.item,
    required this.selected,
    required this.label,
    required this.onTap,
  }) : super(key: key);

  final _BItem item;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final Color fg = selected ? t.text : t.faint;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: <Widget>[
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 2,
            width: selected ? 24 : 0,
            decoration: BoxDecoration(
              color: t.text,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(2)),
            ),
          ),
          const SizedBox(height: 9),
          Icon(item.icon, size: 22, color: fg),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(context, size: 10.5, weight: selected ? FontWeight.w700 : FontWeight.w500, color: fg),
          ),
        ],
      ),
    );
  }
}
