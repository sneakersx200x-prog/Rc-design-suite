// Every screen has to have a way in.
//
// A screen that is built, tested and never pushed is invisible in the app: the
// tests still pass because they build the widget directly. This walks the
// source and reports every screen class nothing else names.
//
// Run: dart run tool/check_reachability.dart
import 'dart:io';

/// Screens that are opened by something other than a route: a sheet shown from
/// inside another screen, or a page the router builds from a name.
const Set<String> _knownSheets = {'AggregateIsoSheet'};

/// Screens with no route and no construction on purpose, each with the reason
/// it is not a defect.
///
/// This list only shrinks. A name comes off it when the screen is fixed or
/// removed, and no name is ever added: a new screen with no way in is a defect,
/// not an exception. An empty list is the goal and it is a valid state - the
/// tool prints "(0 known exceptions)" and exits 0.
///
/// Without it the tool exits 1 on every run, and a guard that is always red is
/// a guard nobody reads - the same shape as a check that can never fail.
const Map<String, String> _knownOrphans = {
  'SplashScreen': 'built by the router from a name, not by a constructor',
  'DesignSystemScreen': 'the design system sheet, opened from the dev menu',
};

void main() {
  final lib = Directory('lib');
  if (!lib.existsSync()) {
    stderr.writeln('run me from apps/mobile_app');
    exit(2);
  }
  final files = lib
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();
  final sources = {for (final f in files) f.path: f.readAsStringSync()};

  final declared = <String, String>{}; // class -> file
  final classRe = RegExp(
    r'^class\s+([A-Za-z0-9_]+)\s+extends\s+(?:Stateful|Stateless)Widget',
    multiLine: true,
  );
  for (final e in sources.entries) {
    for (final m in classRe.allMatches(e.value)) {
      declared[m.group(1)!] = e.key;
    }
  }

  final screens =
      declared.keys
          .where((c) => c.endsWith('Screen') && !_knownSheets.contains(c))
          .toList()
        ..sort();

  final orphans = <String>[];
  for (final name in screens) {
    final own = declared[name]!;
    var referenced = false;
    for (final e in sources.entries) {
      if (e.key == own) continue;
      // A way in is a construction, not a mention: `const XScreen()`.
      if (RegExp('\\b$name\\s*\\(').hasMatch(e.value)) {
        referenced = true;
        break;
      }
    }
    if (!referenced) orphans.add(name);
  }

  final unexpected = orphans
      .where((o) => !_knownOrphans.containsKey(o))
      .toList();
  final gone = _knownOrphans.keys.where((k) => !orphans.contains(k)).toList();
  stdout.writeln('screens: ${screens.length}');
  for (final o in orphans.where(_knownOrphans.containsKey)) {
    stdout.writeln('  known, no way in: $o - ${_knownOrphans[o]}');
  }
  if (gone.isNotEmpty) {
    stdout.writeln('TAKE THESE OFF THE LIST: ${gone.join(', ')}');
    exitCode = 1;
  }
  if (unexpected.isEmpty) {
    stdout.writeln(
      'ALL SCREENS HAVE A WAY IN (${_knownOrphans.length} known exceptions)',
    );
  } else {
    stdout.writeln('NO WAY IN (${unexpected.length}):');
    for (final o in unexpected) {
      stdout.writeln('  $o  (${declared[o]})');
    }
    exitCode = 1;
  }
}
