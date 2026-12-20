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

  void touch(String module, String key, Object? value) {
    final p = project;
    if (p == null) return;
    p.setValue(module, key, value);
    store.saveSoon(p);
  }
}
