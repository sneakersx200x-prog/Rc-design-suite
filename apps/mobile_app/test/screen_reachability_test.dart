import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/module_nav.dart';

// Every screen in the app has a way in from the home screen, and this guard is
// what keeps it that way.
//
// The app has no named route table: a screen is a class, and it is reached
// because something constructs it. That makes an orphan cheap to create and
// impossible to see - a screen written, tested and never wired to anything
// looks exactly like a screen in use, and the only one who finds out is the man
// holding the phone.
//
// So the lists below are the app's doors, written once. A new screen class that
// is not in the catalogue, not declared here, and not one of the documents that
// is not a screen fails this test on the commit that adds it.

/// The 34 modules, in the drawer's order, with the screen each one builds.
///
/// Read against [kNavCatalogue] by position: the catalogue is the list the
/// drawer, the modules page and this table all draw from.
const List<String> kCatalogueScreens = [
  'BeamsScreen',
  'SlabScreen',
  'PunchingScreen',
  'ColumnScreen',
  'WallsScreen',
  'FootingScreen',
  'PileCapScreen',
  'CombinedFootingScreen',
  'StairsScreen',
  'RibbedScreen',
  'PortalFrameScreen',
  'InputsScreen',
  'LoadsScreen',
  'WindScreen',
  'SeismicScreen',
  'BuildingScreen',
  'PlanScreen',
  'LayoutScreen',
  'LevelsScreen',
  'LoadChainScreen',
  'AnalysisScreen',
  'FrameLoadsScreen',
  'FrameActionsScreen',
  'InfluenceScreen',
  'ChartsScreen',
  'GeotechScreen',
  'AggregateScreen',
  'ScheduleScreen',
  'BarSchedulesScreen',
  'ReportsScreen',
  'ToolsScreen',
  'ProjectsScreen',
  'SettingsScreen',
  'AboutScreen',
];

/// The screens that are not a drawer row: each is opened from a screen that is
/// one, and the list names which. A screen that takes an element - a beam line,
/// a panel, a guide - is a door inside a module, not a door of its own.
const Map<String, List<String>> kOpenedFrom = {
  // من قايمة الكمرات أو من المسقط: اختار كمرة
  'BeamLineScreen': ['beams', 'plan'],
  // من شاشة البلاطات: افتح بلاطة
  'PanelScreen': ['slabs'],
  // زرار الدليل في هيدر الشاشة
  'GuideStepsScreen': ['beams', 'columns', 'footings', 'pile-cap'],
  // صف/زرار الدليل في الشاشة
  'UsageGuideScreen': [
    'combined-footing',
    'influence',
    'loads',
    'rigid-frame',
    'stairs',
  ],
  // من شاشة المسقط: محرر المسقط
  'PlanEditorScreen': ['plan'],
  // من المشاريع: مشروع جديد
  'NewProjectScreen': ['projects'],
  // من شاشة الأدوات
  'ForceLineScreen': ['tools'],
  // من شاشة الأدوات
  'FreeLineScreen': ['tools'],
  // من شاشة الحوائط: دليل الحوائط
  'WallGuideScreen': ['walls'],
  // كارت الـframes في الرئيسية: البلاطات المعصّبة
  'PanelledScreen': ['DashboardScreen'],
};

/// The ends of the app that no tap reaches: the launch, the home screen itself,
/// and the modules page, which the bottom bar and the drawer's header open.
const List<String> kRoots = ['StartScreen', 'DashboardScreen', 'ModulesPage'];

/// A class named like a screen that is not one. [ReportPage] is an A4 sheet
/// drawn at 595 by 842 points and captured for print; it is a document.
const Map<String, String> kNotAScreen = {
  'ReportPage': 'an A4 page drawn for print, not a screen',
};

final _screenClass = RegExp(r'class\s+([A-Za-z0-9]+(?:Screen|Page))\b');

/// Every class in lib that is named like a screen.
Set<String> _screensInLib() {
  final found = <String>{};
  for (final f
      in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
    for (final m in _screenClass.allMatches(f.readAsStringSync())) {
      found.add(m.group(1)!);
    }
  }
  return found;
}

void main() {
  test('the table of catalogue screens still matches the catalogue', () {
    expect(kCatalogueScreens.length, kNavCatalogue.length);
    expect(kCatalogueScreens.toSet().length, kCatalogueScreens.length);
    for (final e in kNavCatalogue) {
      expect(e.built, isTrue, reason: '${e.id} is a row with no screen');
    }
  });

  test('every screen class has a way in', () {
    final declared = <String>{
      ...kCatalogueScreens,
      ...kOpenedFrom.keys,
      ...kRoots,
      ...kNotAScreen.keys,
    };
    final found = _screensInLib();
    final orphans = found.difference(declared).toList()..sort();
    expect(
      orphans,
      isEmpty,
      reason: 'these screens are in lib and no screen opens them: $orphans',
    );
  });

  test('every declared door opens from a screen that exists', () {
    // A source is named the way the drawer names it (a catalogue id) or by the
    // class a screen builds; both are doors.
    final known = <String>{
      for (final e in kNavCatalogue) e.id,
      ...kCatalogueScreens,
      ...kOpenedFrom.keys,
      ...kRoots,
    };
    for (final entry in kOpenedFrom.entries) {
      for (final source in entry.value) {
        expect(
          known,
          contains(source),
          reason: '${entry.key} is opened from $source, which is no screen',
        );
      }
    }
  });

  test('the drawer and the modules page show the same 34 modules', () {
    expect(kNavCatalogue.where((e) => e.built).length, 34);
  });
}
