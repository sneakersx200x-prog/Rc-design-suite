import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/aggregate_engine.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/cover_inputs.dart';
import 'package:astruct/project_store.dart';

// A project that has not set a fire period has no fire period. Not two hours.
//
// The app's own two hours is what a building with no project behind it gets, and
// the beam verdict has had a word for the missing case for a while. The covers
// did not: every element was checked against the two-hour row of its table, so a
// building whose period nobody had entered was silently certified against a
// period nobody had chosen - the one thing this project does not do with a
// number he has not given.

void main() {
  setUp(() {
    AppState.instance.project = Project(
      name: 'no fire period',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
        // Every cover entered, and the period left out on purpose.
        'cover': <String, dynamic>{
          'slab': 20.0,
          'beam': 25.0,
          'column': 25.0,
          'footing': 50.0,
        },
      },
    );
  });

  tearDown(() => AppState.instance.project = null);

  test('the period is absent, and the covers say absent rather than two', () {
    final covers = coverInputsFromAppState();
    expect(covers.fireHours, isNull);
    expect(covers.periodText, 'no period set');
  });

  test('every element claims no fire verdict instead of the two-hour row', () {
    final covers = coverInputsFromAppState();
    for (final f in covers.fields) {
      expect(f.fireMinimumMm, 0, reason: '${f.label} claims a fire minimum');
      expect(
        covers.verdictLine(f),
        contains('sets no fire period'),
        reason: '${f.label} does not say why it has no verdict',
      );
    }
  });

  test('the column config carries the absence, and asks for no cover', () {
    final config = columnsConfigFromAppState();
    expect(config.fireHours, isNull);
    expect(config.fireCoverRequired, 0);
  });

  test('the column dimension check refuses to judge with no period', () {
    final d = columnDimensionCheck(
      leastMm: 300,
      kind: AggregateType.carbonate,
      fireHours: null,
    );
    expect(d.requiredMm, 0);
    expect(d.line, contains('مفيش مدة حريق'));
  });

  test('the two-hour building gets the two-hour rows back', () {
    AppState.instance.touch('cover', 'fireHours', 2);
    final covers = coverInputsFromAppState();
    expect(covers.fireHours, 2);
    expect(covers.column.fireMinimumMm, 40);
    expect(covers.column.meetsOnPlainCover, isFalse);
    expect(columnsConfigFromAppState().fireCoverRequired, 40);
  });
}
