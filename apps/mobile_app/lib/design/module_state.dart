// How far each module has got, from one file.
//
// The state is not a colour typed on a card and it is not a constant in a
// widget: it is a row in assets/module_state.json, written when a module's
// engine has actually been checked, and the cards, the drawer and the modules
// page all read it from here.
//
// The default is inProgress, never built. A module whose engine nobody has
// verified is not finished, and a screen that claims it is teaches the reader
// to stop believing the mark.
import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;

/// How far a module has got.
enum ModuleState {
  /// Nothing of it exists yet.
  notStarted,

  /// Some of it exists - a screen, an engine, or one without the other.
  inProgress,

  /// Its engine, its screen and a test against a reference number all exist.
  built,
}

final Map<String, ModuleState> _states = {};
final Map<String, String> _reasons = {};

/// Reads the states from the asset. Called once at launch; a failure leaves
/// every module inProgress, which is the honest reading of an unknown.
Future<void> loadModuleStates() async {
  try {
    final raw = await rootBundle.loadString('assets/module_state.json');
    final body = jsonDecode(raw) as Map<String, dynamic>;
    final modules = body['modules'] as Map<String, dynamic>? ?? const {};
    for (final e in modules.entries) {
      final row = e.value as Map<String, dynamic>;
      final word = row['state'] as String? ?? 'inProgress';
      _states[e.key] = switch (word) {
        'built' => ModuleState.built,
        'notStarted' => ModuleState.notStarted,
        _ => ModuleState.inProgress,
      };
      _reasons[e.key] = row['reason'] as String? ?? '';
    }
  } catch (_) {
    // No asset, no parsed file: every module stays inProgress.
  }
}

/// Reads the same file from a string, for a test that has the file but no
/// asset bundle. The app never calls this: it loads the asset at launch.
@visibleForTesting
void debugLoadModuleStates(String raw) {
  final body = jsonDecode(raw) as Map<String, dynamic>;
  final modules = body['modules'] as Map<String, dynamic>? ?? const {};
  for (final e in modules.entries) {
    final row = e.value as Map<String, dynamic>;
    final word = row['state'] as String? ?? 'inProgress';
    _states[e.key] = switch (word) {
      'built' => ModuleState.built,
      'notStarted' => ModuleState.notStarted,
      _ => ModuleState.inProgress,
    };
    _reasons[e.key] = row['reason'] as String? ?? '';
  }
}

/// A module's state by id. Unknown is inProgress, never built.
ModuleState moduleStateOf(String id) => _states[id] ?? ModuleState.inProgress;

/// Why the module is in that state, in the file's own words.
String moduleStateReasonOf(String id) => _reasons[id] ?? '';
