// A project value read against the project's value revision.
//
// A screen that holds `late final BuildingModel _model = AppState.instance.model`
// reads it once, when the screen is built, and keeps it: a bay, a storey or a
// load he changes afterwards leaves that screen printing the number it opened
// on. The value existed, the screen held a copy of it from before, and nothing
// on the page said so.
//
// [ProjectRead] reads again when the project's value revision has moved and
// returns the held copy otherwise. Reading on every access would be correct and
// expensive - `beamLines` is computed, and a design is not cheap - so the
// revision is what decides, and one bump re-reads every value on the screen.
//
// Pure Dart: no Flutter, no file.

import 'app_state.dart';

class ProjectRead<T> {
  ProjectRead(this._read);

  final T Function() _read;

  int? _revision;
  T? _value;
  bool _held = false;

  /// The value, re-read when the project's values have changed since the last
  /// read.
  T call() {
    final rev = AppState.instance.valueRevision.value;
    if (_held && _revision == rev) return _value as T;
    _revision = rev;
    _value = _read();
    _held = true;
    return _value as T;
  }
}
