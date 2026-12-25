import 'package:flutter/material.dart';

import 'models.dart';

/// Sidebar structure. Ids follow the modules (sheets) of the Excel workbook.
class Nav {
  Nav._();

  static const List<NavGroup> groups = <NavGroup>[
    NavGroup('Workspace', 'مساحة العمل', <NavItem>[
      NavItem('dashboard', Icons.space_dashboard_outlined, 'Dashboard', 'لوحة النتائج'),
      NavItem('inputs', Icons.tune, 'Inputs', 'المدخلات'),
      NavItem('layout', Icons.grid_on, 'Grid & layout', 'الشبكة والمسقط'),
      NavItem('loads', Icons.south, 'Loads', 'الأحمال'),
    ]),
    NavGroup('Design', 'التصميم', <NavItem>[
      NavItem('slabs', Icons.view_agenda_outlined, 'Slabs', 'البلاطات'),
      NavItem('beams', Icons.straighten, 'Beams', 'الكمرات'),
      NavItem('columns', Icons.view_column_outlined, 'Columns', 'الأعمدة'),
      NavItem('footings', Icons.vertical_align_bottom, 'Footings', 'القواعد'),
    ]),
    NavGroup('Output', 'المخرجات', <NavItem>[
      NavItem('boq', Icons.calculate_outlined, 'Quantities (BOQ)', 'حصر الكميات'),
      NavItem('mix', Icons.science_outlined, 'Concrete mix', 'الخلطة الخرسانية'),
      NavItem('reports', Icons.description_outlined, 'Reports', 'التقارير'),
      NavItem('tables', Icons.table_chart_outlined, 'Code tables', 'جداول الكود'),
    ]),
  ];

  /// The five shortcuts shown in the mobile bottom bar.
  static const List<String> mobileIds = <String>['dashboard', 'layout', 'columns', 'boq', 'reports'];

  static List<NavItem> get all {
    final List<NavItem> out = <NavItem>[];
    for (final NavGroup g in groups) {
      out.addAll(g.items);
    }
    return out;
  }

  static NavItem byId(String id) {
    for (final NavItem i in all) {
      if (i.id == id) return i;
    }
    return all.first;
  }
}
