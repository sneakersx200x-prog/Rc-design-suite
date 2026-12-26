// Every line height in the app's text styles, counted, pinned, and only
// allowed to fall.
//
// Arabic sits on a deeper ascender and a deeper descender than Manrope, so a
// line box that is comfortable for a Latin sentence crowds the Arabic line
// above it. The tracking guard's shape applies to height for the same reason:
// a per-screen `height: 1.35` is a place where an Arabic line is set too tight,
// and the count has to be able to go down and never up.
//
// The counted thing is a `height:` inside a `TextStyle(...)`. A height on a
// SizedBox or a Container is layout, not type, and is not counted. A
// conditional that reads the direction - `lineHeight(1.35)` or
// `arabic ? 1.7 : 1.35` - is the target and is not counted.
//
// The app still writes 137 such heights in lib/. Converting a screen
// means deleting its line from this map.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The non-zero literal line heights each file still writes inside a
/// `TextStyle`, as of the day the Arabic face landed.
const Map<String, int> pinned = {
  'lib/analysis_screen.dart': 1,
  'lib/assistant/assistant_screen.dart': 1,
  'lib/assistant/online/online_section.dart': 1,
  'lib/bar_schedules_screen.dart': 5,
  'lib/building_screen.dart': 2,
  'lib/charts_screen.dart': 6,
  'lib/combined_footing_screen.dart': 4,
  'lib/design/bar_schedule_table.dart': 2,
  'lib/design/dashboard_screen.dart': 2,
  'lib/design/eq_view.dart': 3,
  'lib/design/force_line_painters.dart': 1,
  'lib/design/home_premium.dart': 4,
  'lib/design/material_tokens.dart': 1,
  'lib/design/modules_page.dart': 1,
  'lib/design/pi_extension_rows.dart': 1,
  'lib/design/polygon_plan.dart': 1,
  'lib/design/project_dashboard.dart': 1,
  'lib/design/sheet_dialog.dart': 1,
  'lib/design/site_plan.dart': 1,
  'lib/design/splash_premium.dart': 2,
  'lib/design/splash_vector.dart': 3,
  'lib/design/stair_view.dart': 1,
  'lib/design/start_screen.dart': 5,
  'lib/design/tokens.dart': 7,
  'lib/design/value_row.dart': 1,
  'lib/family_verdict.dart': 2,
  'lib/feedback/feedback_screen.dart': 1,
  'lib/influence/building_frame_view.dart': 1,
  'lib/influence/equation.dart': 2,
  'lib/influence/frame_view.dart': 3,
  'lib/influence/influence_screen.dart': 6,
  'lib/loads_screen.dart': 1,
  'lib/main.dart': 1,
  'lib/ownership.dart': 3,
  'lib/painters.dart': 1,
  'lib/panel_screen.dart': 3,
  'lib/panelled_screen.dart': 1,
  'lib/pile_cap_screen.dart': 4,
  'lib/port_notice.dart': 1,
  'lib/projects_screen.dart': 6,
  'lib/punching_screen.dart': 4,
  'lib/reports_screen.dart': 1,
  'lib/ribbed_screen.dart': 3,
  'lib/schedule_screen.dart': 2,
  'lib/seismic_note.dart': 1,
  'lib/seismic_screen.dart': 5,
  'lib/settings_screen.dart': 4,
  'lib/slab_drawing.dart': 2,
  'lib/slab_panel_3d.dart': 1,
  'lib/slab_screen.dart': 3,
  'lib/slabs_screen.dart': 2,
  'lib/source_ref.dart': 1,
  'lib/tools_screen.dart': 6,
  'lib/wall_editor.dart': 6,
  'lib/wall_guide_screen.dart': 2,
};

/// The text of every `TextStyle(...)` in [source], parens balanced.
List<String> _styles(String source) {
  final out = <String>[];
  final start = RegExp(r'TextStyle(?:\.\w+)?\(');
  for (final m in start.allMatches(source)) {
    var i = m.end;
    var depth = 1;
    while (i < source.length && depth > 0) {
      final c = source[i];
      if (c == '(') depth++;
      if (c == ')') depth--;
      i++;
    }
    out.add(source.substring(m.end, i));
  }
  return out;
}

final _height = RegExp(r'height:\s*(-?\d+(?:\.\d+)?)\s*,');

int _count(String source) {
  var n = 0;
  for (final block in _styles(source)) {
    for (final m in _height.allMatches(block)) {
      if (double.parse(m.group(1)!) != 0) n++;
    }
  }
  return n;
}

void main() {
  test('no file grows its line heights, and the total only falls', () {
    final found = <String, int>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final n = _count(entity.readAsStringSync());
      if (n > 0) found[entity.path] = n;
    }
    final grown = <String>[];
    for (final entry in found.entries) {
      final allowed = pinned[entry.key] ?? 0;
      if (entry.value > allowed) {
        grown.add('${entry.key}: ${entry.value} heights, the pin allows $allowed');
      }
    }
    final total = found.values.fold(0, (a, b) => a + b);
    final pinnedTotal = pinned.values.fold(0, (a, b) => a + b);
    expect(
      grown,
      isEmpty,
      reason:
          'A non-zero literal line height was added. Arabic takes lineHeight(); '
          'read the direction instead of writing a constant.\n  '
          '${grown.join('\n  ')}',
    );
    expect(
      total,
      lessThanOrEqualTo(pinnedTotal),
      reason:
          'The total went from $pinnedTotal to $total. Convert a screen by '
          'deleting its line from `pinned`, never by raising one.',
    );
  });

  test('the map describes the tree it is pinning', () {
    final stale = <String>[];
    for (final entry in pinned.entries) {
      final file = File(entry.key);
      if (!file.existsSync()) {
        stale.add('${entry.key}: gone, delete its line');
        continue;
      }
      final n = _count(file.readAsStringSync());
      if (n < entry.value) {
        stale.add('${entry.key}: $n left, the pin says ${entry.value}');
      }
    }
    expect(
      stale,
      isEmpty,
      reason:
          'A file has fewer heights than its pin. Lower it to what is there.\n  '
          '${stale.join('\n  ')}',
    );
  });
}
