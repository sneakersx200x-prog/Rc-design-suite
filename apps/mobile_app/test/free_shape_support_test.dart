// A node the file does not name a support for is a refusal, not a free end.
//
// The parser fell back to SupportKind.free, and a free end solves: it makes a
// cantilever, the moments are finite, and they are not the ones the drawing
// showed. A default that changes the structure is the one kind of default that
// cannot be caught by looking at the numbers afterwards.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/analysis/free_shape.dart';
import 'package:astruct/analysis/line_solver.dart';

void main() {
  test('a known support is read as itself', () {
    final d = LineDraft.fromJson({
      'nodes': [
        {'x': 0, 'y': 0, 'support': 'pin'},
        {'x': 5, 'y': 0, 'support': 'free'},
      ],
      'members': [
        {'i': 0, 'j': 1},
      ],
    });
    expect(d.nodes.map((n) => n.support).toList(), [
      SupportKind.pin,
      SupportKind.free,
    ]);
  });

  test('an unknown support refuses instead of becoming free', () {
    expect(
      () => LineDraft.fromJson({
        'nodes': [
          {'x': 0, 'y': 0, 'support': 'pinned'},
        ],
      }),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('unknown support'),
        ),
      ),
    );
  });
}
