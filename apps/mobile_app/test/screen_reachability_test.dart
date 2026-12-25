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

/// The 35 modules, in the drawer's order, with the screen each one builds.
///
/// Read against [kNavCatalogue] by position: the catalogue is the list the
/// drawer and this table both draw from.
/// The rows of the catalogue, in the drawer's order, each with the screen it
/// builds, by id.
///
/// The id is what is unique, not the class: 'frame' and 'influence' both open
/// InfluenceScreen on purpose - one is the frame analysis, the other the
/// influence lines - and a reader who sees the same class twice here is seeing
/// one screen with two doors, not a copy to delete.
const Map<String, String> kCatalogueScreens = {
  'beams': 'BeamsScreen',
  'slabs': 'SlabScreen',
  'punching': 'PunchingScreen',
  'columns': 'ColumnScreen',
  'walls': 'WallsScreen',
  'footings': 'FootingScreen',
  'pile-cap': 'PileCapScreen',
  'combined-footing': 'CombinedFootingScreen',
  'stairs': 'StairsScreen',
  'ribbed': 'RibbedScreen',
  'panelled': 'PanelledScreen',
  'rigid-frame': 'PortalFrameScreen',
  'project-data': 'ProjectDataScreen',
  'inputs': 'InputsScreen',
  'loads': 'LoadsScreen',
  'place': 'ClimateScreen',
  'wind': 'WindScreen',
  'seismic': 'SeismicScreen',
  'building': 'BuildingScreen',
  'plan': 'PlanScreen',
  'layout': 'LayoutScreen',
  'levels': 'LevelsScreen',
  'load-chain': 'LoadChainScreen',
  'analysis': 'AnalysisScreen',
  'frame': 'InfluenceScreen',
  'frame-loads': 'FrameLoadsScreen',
  'straining-actions': 'FrameActionsScreen',
  'influence': 'InfluenceScreen',
  'charts': 'ChartsScreen',
  'geotech': 'GeotechScreen',
  'aggregate': 'AggregateScreen',
  'schedules': 'ScheduleScreen',
  'bar-schedules': 'BarSchedulesScreen',
  'autocad': 'CadScreen',
  'reports': 'ReportsScreen',
  'tools': 'ToolsScreen',
  'projects': 'ProjectsScreen',
  'settings': 'SettingsScreen',
  'about': 'AboutScreen',
};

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
  // زرار المساعد (?) في شريط كل شاشة
  'AssistantScreen': ['tools', 'project-data'],
  // زرار الملاحظات (flag) في شريط كل شاشة
  'FeedbackScreen': ['tools', 'project-data'],
  // من صف سجل الأخطاء في المساعد
  'ErrorLogScreen': ['tools', 'project-data'],
};

/// The ends of the app that no tap reaches: the launch, the home screen itself,
/// and the results board, which the bottom bar opens.
///
/// The modules page is gone: the bar's slot it held is the results board's now,
/// and the modules are named on the drawer and on the home screen, so nothing
/// in the app opens a page of module cards any more.
const List<String> kRoots = [
  'StartScreen',
  'DashboardScreen',
  'ResultsBoardScreen',
];

/// A class named like a screen that is not one. [ReportPage] is an A4 sheet
/// drawn at 595 by 842 points and captured for print; it is a document.
const Map<String, String> kNotAScreen = {
  'ReportPage': 'an A4 page drawn for print, not a screen',
  'WindPage':
      "the wind project's stored page of inputs - a data class, not a screen",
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
    expect(
      kCatalogueScreens.keys.toSet(),
      kNavCatalogue.map((e) => e.id).toSet(),
      reason: 'the table and the catalogue name different rows',
    );
    for (final e in kNavCatalogue) {
      expect(e.built, isTrue, reason: '${e.id} is a row with no screen');
    }
  });

  test('every screen class has a way in', () {
    final declared = <String>{
      ...kCatalogueScreens.values,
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
      ...kCatalogueScreens.values,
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

  test('the drawer shows every row the catalogue names', () {
    expect(
      kNavCatalogue.where((e) => e.built).length,
      kCatalogueScreens.length,
    );
  });
}

/// The material cards' numbers for this fixture: the building his workbook
/// holds, so a recorded screen shows the sheet's figures rather than dashes.
