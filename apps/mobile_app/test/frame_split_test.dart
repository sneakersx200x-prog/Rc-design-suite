// Splitting a member to put a support in its middle must not change the
// structure: the two halves keep the section, the loads are divided not
// duplicated, and the answer is the same as before the split. A sloped member
// keeps its true (inclined) length, which is what the analysis uses.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/frame_model.dart';
import 'package:astruct/influence/frame_solver.dart';
import 'package:astruct/app_state.dart';

void main() {
  // The messages this test reads are Arabic text: pin the language so the
  // engine's own pickText path is read in the language the assertion names.
  setUp(() => AppState.instance.setLanguage('ar'));

  final beam = FrameModel(
    nodes: const [FrameNode(0, 0), FrameNode(6, 0)],
    members: const [
      FrameMember(
        0,
        1,
        loads: [MemberLoad.uniform(-6), MemberLoad.point(2, -10)],
      ),
    ],
    supports: const {0: FrameSupport.pin, 1: FrameSupport.roller},
  );

  test('the split keeps the section and divides the loads', () {
    final r = splitMember(beam, 0, 0.5);
    final model = r.model;
    expect(model.nodes.length, 3);
    expect(r.node, 2);
    expect(model.members.length, 2);
    expect(model.members[0].ea, beam.members[0].ea);
    expect(model.members[0].ei, beam.members[0].ei);
    expect(model.members[1].ei, beam.members[0].ei);

    double total(FrameMember m) {
      var t = 0.0;
      for (final l in m.loads) {
        if (l.isPoint) {
          t += l.p;
        } else {
          t += (l.q1 + l.q2v) / 2 * 3;
        }
      }
      return t;
    }

    // -18 - 18 for the two halves of the uniform load, plus the point load once
    expect(
      total(model.members[0]) + total(model.members[1]),
      closeTo(-36 - 10, 1e-9),
    );
  });

  test('splitting alone changes nothing', () {
    final before = solveFrame(beam);
    final r = splitMember(beam, 0, 0.5);
    final after = solveFrame(
      FrameModel(
        nodes: r.model.nodes,
        members: r.model.members,
        supports: beam.supports,
      ),
    );
    expect(after.ok, isTrue, reason: after.error);
    expect(after.reactions[0]!.$2, closeTo(before.reactions[0]!.$2, 1e-9));
    expect(after.reactions[1]!.$2, closeTo(before.reactions[1]!.$2, 1e-9));
    expect(after.at(0, 3).m, closeTo(before.at(0, 3).m, 1e-9));
  });

  test('a support at the new node takes load and makes the beam continuous', () {
    final r = splitMember(beam, 0, 0.5);
    final withSupport = solveFrame(
      FrameModel(
        nodes: r.model.nodes,
        members: r.model.members,
        supports: {...beam.supports, r.node: FrameSupport.roller},
      ),
    );
    expect(withSupport.ok, isTrue, reason: withSupport.error);
    final sum = withSupport.reactions.values
        .map((x) => x.$2)
        .reduce((a, b) => a + b);
    expect(sum, closeTo(46, 1e-9));
    // the new support carries load, and the beam becomes continuous: the moment
    // over the middle support is hogging, not zero (a roller does not release
    // rotation)
    expect(withSupport.reactions[r.node]!.$2, greaterThan(0));
    expect(withSupport.at(0, 3).m, lessThan(0));
  });

  test('the standing is counted before any matrix is solved', () {
    // a cantilever: 3m + r - 3j = 3 + 3 - 6 = 0, determinate
    final cant = FrameModel(
      nodes: const [FrameNode(0, 0), FrameNode(4, 0)],
      members: const [FrameMember(0, 1)],
      supports: const {0: FrameSupport.fixed},
    );
    expect(cant.staticIndeterminacy, 0);
    expect(cant.standing, contains('محدد'));
    final mech = FrameModel(
      nodes: const [FrameNode(0, 0), FrameNode(4, 0)],
      members: const [FrameMember(0, 1)],
      supports: const {0: FrameSupport.roller},
    );
    expect(mech.staticIndeterminacy, -2);
    expect(mech.standing, contains('غير مستقر'));
    expect(mech.standing, contains('قيد'));
  });

  test('a sloped member: same reactions for a vertical load, true length', () {
    // two members meeting at a loaded node, once flat and once with a rise of
    // 1 m over a 6 m span: the load is vertical, so the reactions cannot change
    FrameModel frameAt(double rise) => FrameModel(
      nodes: [
        const FrameNode(0, 0),
        FrameNode(3, rise / 2),
        FrameNode(6, rise),
      ],
      members: const [FrameMember(0, 1), FrameMember(1, 2)],
      supports: const {0: FrameSupport.pin, 2: FrameSupport.roller},
      nodalLoads: const {1: (0.0, -10.0, 0.0)},
    );
    final flat = solveFrame(frameAt(0));
    final sloped = solveFrame(frameAt(2));
    expect(sloped.ok, isTrue, reason: sloped.error);
    expect(sloped.reactions[0]!.$2, closeTo(flat.reactions[0]!.$2, 1e-9));
    expect(sloped.reactions[2]!.$2, closeTo(flat.reactions[2]!.$2, 1e-9));
    expect(flat.reactions[0]!.$2, closeTo(5, 1e-9));
    // the member itself is longer, so the analysis uses 3.162 m not 3 m
    expect(
      sloped.model.memberLength(sloped.model.members[0]),
      closeTo(3.1622776601683795, 1e-9),
    );
    expect(flat.model.memberLength(flat.model.members[0]), closeTo(3, 1e-12));
    // and the sloped member carries axial force where the flat one carries none
    expect(sloped.at(0, 1).n.abs(), greaterThan(1e-6));
    expect(flat.at(0, 1).n.abs(), lessThan(1e-9));
    // the axial force is the vertical reaction times sin of the slope
    expect(sloped.at(0, 1).n, closeTo(-5 * (1 / 3.1622776601683795), 1e-9));
  });
}
