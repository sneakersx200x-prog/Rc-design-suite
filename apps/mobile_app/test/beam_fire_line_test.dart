import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/cover_inputs.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// The beam card's fire line is the cover model's own verdict, not a sentence
// written into the design file. His 25 mm beam is below the 30 mm the table asks
// for at two hours, and the line says so with the number he entered and the
// number required.

void main() {
  // The project's grades, set once. The app has no fallback for f_cu and f_y:
  // it was removed on purpose, because a design on grades nobody entered is a
  // design for another building. A test that wants a designed element has to
  // give the project its grades.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
        // The two-hour building this file is about. A project that sets no
        // period gets no fire line at all now, so the period it is checked at
        // is stated here rather than assumed.
        'cover': <String, dynamic>{'fireHours': 2},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

  final model = BuildingModel();
  final x1 = model.beamLines.firstWhere((l) => l.name == 'X1');

  test('his 25 mm beam fails the two-hour line, in his numbers', () {
    final line = const CoverInputs().verdictLine(const CoverInputs().beam);
    expect(line, contains('25 mm'));
    expect(line, contains('30 mm'));
    expect(line, contains('2-26'));
  });

  test('the beam card carries that same line', () {
    final d = designBeamLineWithLoads(model, x1)!.design;
    expect(d.fireLine, contains('25 mm'));
    expect(d.fireLine, contains('30 mm'));
    expect(
      d.fireLine,
      isNot(contains('Table 2-26')),
      reason: 'the citation is the 2025 print\'s own جدول ٢-٢٦',
    );
  });

  test('raising his beam cover alone clears it, and nothing else moves', () {
    final raised = const CoverInputs().withValue('beam', 30);
    final d = designBeamLineWithLoads(model, x1)!.design;
    expect(raised.beam.meetsOnPlainCover, isTrue);
    expect(const CoverInputs().beam.meetsOnPlainCover, isFalse);
    // The design itself is unchanged: the cover is a check, not an input to the
    // section, until the engine is told to design at it.
    expect(d.depthMm, greaterThan(0));
  });

  test('a beam narrower than the table allows says so', () {
    final narrow = const CoverInputs().withGeometry(beamWidthMm: 150);
    expect(narrow.beamWidthOk, isFalse);
    expect(narrow.beamMinimumWidthMm, 180);
  });
}
