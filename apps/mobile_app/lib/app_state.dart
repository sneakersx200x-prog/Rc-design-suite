import 'package:flutter/foundation.dart';

import 'load_model.dart';
import 'project_store.dart';

// ---------------------------------------------------------------------------
// The one project the app is working on. Screens read their starting values
// from it and write every change back through touch(), which saves debounced.
// If no project has been loaded (as in a widget test that pumps the app
// directly), the screens fall back to their built-in defaults and nothing is
// written anywhere.
// ---------------------------------------------------------------------------

class AppState {
  AppState._();
  static final AppState instance = AppState._();

  ProjectStore store = ProjectStore();
  Project? project;

  /// Bumped on every change the interface has to follow: the language and the
  /// theme, and a project being opened or created.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  void _bump() => revision.value++;

  Future<void> ensureLoaded() async {
    final projects = await store.list();
    if (projects.isEmpty) {
      project = await store.create(
        'مشروع جديد',
        sourceBuild: 'build311',
        sourceSha: '28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa',
      );
    } else {
      project = projects.first;
      store.setActive(projects.first);
    }
  }

  /// A project the user made, with the geometry they typed. It becomes the
  /// active project at once, so the screens that read AppState see it without a
  /// restart.
  Future<Project> createProject({
    required String name,
    required List<double> xSpans,
    required List<double> ySpans,
    required int floors,
    required double storeyHeightM,
    required double designLoadKnm2,
  }) async {
    final p = await store.createWithGeometry(
      name: name,
      xSpans: xSpans,
      ySpans: ySpans,
      floors: floors,
      storeyHeightM: storeyHeightM,
      designLoadKnm2: designLoadKnm2,
    );
    project = p;
    _bump();
    return p;
  }

  /// The project's name, for the home card.
  String? get projectName => project?.name;

  String text(String module, String key, Object fallback) {
    final v = project?.modules[module]?[key];
    if (v == null) return '$fallback';
    if (v is num) return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    return v.toString();
  }

  double number(String module, String key, double fallback) =>
      project?.number(module, key, fallback) ?? fallback;

  List<double> numbers(String module, String key, List<double> fallback) =>
      project?.numbers(module, key, fallback) ?? fallback;

  /// The project's one load model, read from the project and written back
  /// through [setLoad] so every screen sees the same loads.
  LoadModel get loads => LoadModel(
        slabSelfKnm2: number('loads', 'slabSelf', 3.500),
        sdlKnm2: number('loads', 'sdl', 3.395),
        liveKnm2: number('loads', 'live', 2.000),
        deadFactor: number('loads', 'deadFactor', 1.400),
        liveFactor: number('loads', 'liveFactor', 1.600),
        wallKnm: number('loads', 'wall', 11.024),
      );

  void setLoad(String key, double v) => touch('loads', key, v);

  void touch(String module, String key, Object? value) {
    final p = project;
    if (p == null) return;
    p.setValue(module, key, value);
    store.saveSoon(p);
  }

  /// Write the open project now, not on the debounce. Called when a screen is
  /// left and when the app is paused, so an edit cannot be lost to a kill.
  Future<void> flush() async {
    final p = project;
    if (p == null) return;
    await store.flush(p);
  }

  /// The interface language, persisted with the project so it survives a
  /// restart. Arabic is right to left and English is left to right.
  String get language => project?.value<String>('app', 'language') ?? 'en';

  /// dark, light, or system.
  String get themeMode => project?.value<String>('app', 'theme') ?? 'dark';

  void setLanguage(String code) {
    touch('app', 'language', code);
    _bump();
  }

  void setThemeMode(String mode) {
    touch('app', 'theme', mode);
    _bump();
  }
}
