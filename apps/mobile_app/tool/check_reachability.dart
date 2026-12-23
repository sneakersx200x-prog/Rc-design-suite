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

  stdout.writeln('screens: ${screens.length}');
  if (orphans.isEmpty) {
    stdout.writeln('ALL SCREENS HAVE A WAY IN');
  } else {
    stdout.writeln('NO WAY IN (${orphans.length}):');
    for (final o in orphans) {
      stdout.writeln('  $o  (${declared[o]})');
    }
    exitCode = 1;
  }
}
