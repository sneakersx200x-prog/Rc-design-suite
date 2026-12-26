// The charts room's column design, off the thread that draws.
//
// `charts_screen` designed every column group in `build`: `convergence` was a
// getter that computed on first read, and build reads it on the first frame. On
// a real project that is seconds of arithmetic on the UI thread - the screen
// freezes while it opens, `pumpAndSettle` never settles in a test, and on his
// phone it is the same «بيعلّق» as the bar schedules were.
//
// So the design runs on its own isolate, once per revision, and the screen reads
// the answer. The cache key is the project, the revision of its values, the
// overrides he typed and the two grades the design is built on: the same inputs
// give the same key back, a changed one designs again.

import 'dart:async';
import 'dart:isolate';

import 'package:material_ui/material_ui.dart' show visibleForTesting;

import 'app_state.dart';
import 'building_model.dart';
import 'column_convergence.dart';
import 'column_engine.dart';
import 'project_store.dart';

/// When true the design is computed on the calling thread instead of an
/// isolate.
///
/// A widget test's clock does not run an isolate: `pumpAndSettle` settles on the
/// waiting line and never sees the design. Tests set this in `setUp`, and the
/// app never does - the whole point of the file is that a phone does not design
/// on the thread it draws with.
@visibleForTesting
bool chartsDesignInline = false;

/// Makes the design never come back, so a test can prove the room does not wait
/// for ever. Never true in the app.
@visibleForTesting
bool chartsDesignStall = false;

String? _cacheKey;
ColumnConvergence? _cacheValue;

/// The project the cached design was made for, held so its identity number
/// cannot be handed to another project while the answer is still here.
Project? _cacheProject;

String _keyFor(
  Project? project,
  BuildingModel model,
  Map<String, double> overrides,
  ColumnsConfig config,
) {
  final o = overrides.keys.toList()..sort();
  return [
    identityHashCode(project),
    AppState.instance.valueRevision.value,
    model.xSpans.join(','),
    model.ySpans.join(','),
    model.floors,
    model.storeyHeightM,
    config.fcu,
    config.fy,
    for (final k in o) '$k=${overrides[k]}',
  ].join('|');
}

/// The design for these inputs: the one already computed for them, or null when
/// nothing has been designed yet.
///
/// Null is the honest answer before the isolate lands, and the screen paints its
/// waiting line rather than designing in front of the reader.
ColumnConvergence? chartsDesignFor(
  BuildingModel model, {
  required Map<String, double> overrides,
  required ColumnsConfig config,
}) {
  final project = AppState.instance.project;
  final key = _keyFor(project, model, overrides, config);
  if (!identical(_cacheProject, project) || _cacheKey != key) return null;
  return _cacheValue;
}

/// Designs the column groups on another isolate and keeps the answer.
Future<void> warmChartsDesign(
  BuildingModel model, {
  required Map<String, double> overrides,
  required ColumnsConfig config,
}) async {
  if (chartsDesignStall) return Completer<void>().future;
  final project = AppState.instance.project;
  final key = _keyFor(project, model, overrides, config);
  if (identical(_cacheProject, project) && _cacheKey == key) return;
  final json = project?.toJson();
  if (chartsDesignInline) {
    _cacheProject = project;
    _cacheKey = key;
    _cacheValue = convergeColumns(model, overrides: overrides, config: config);
    return;
  }
  final answer = await Isolate.run(() {
    // The design reads the project's grades and geometry through the app state
    // in the parts that are not passed in; an isolate starts with none of it,
    // and a design on defaults is a column for another building.
    if (json != null) {
      AppState.instance.project = Project.fromJson(
        json.map((k, v) => MapEntry(k, v)),
      );
    }
    return convergeColumns(model, overrides: overrides, config: config);
  });
  _cacheProject = project;
  _cacheKey = key;
  _cacheValue = answer;
}

/// Forgets the designed groups. Tests only.
void resetChartsDesignCacheForTest() {
  _cacheProject = null;
  _cacheKey = null;
  _cacheValue = null;
}
