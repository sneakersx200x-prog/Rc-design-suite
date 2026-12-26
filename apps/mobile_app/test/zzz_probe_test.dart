import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';

import 'app_frame.dart';

void main() {
  test('enterLoads timing', () {
    AppState.instance.startProjectIfNone('probe');
    var sw = Stopwatch()..start();
    enterSurvey();
    enterCover();
    final setupMs = sw.elapsedMilliseconds;
    sw = Stopwatch()..start();
    enterLoads();
    final loadsMs = sw.elapsedMilliseconds;
    // ignore: avoid_print
    print('PROBE setup_ms=$setupMs enterLoads_ms=$loadsMs');
  });
}
