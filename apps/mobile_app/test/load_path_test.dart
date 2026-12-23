// مسار حمل الوحدة: خط التأثير بيتغير لو المسار اتغير، والمسار مكتوب على الشاشة.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/load_path.dart';
import 'package:astruct/influence/truss_model.dart';
import 'package:astruct/influence/truss_solver.dart';

/// جمالون حر ٦ عقد / ٩ أعضاء زي الشاشة: (0,0) (4,0) (8,0) / (0,3) (4,3) (8,3)
TrussModel _truss() => TrussModel(
  joints: const [
    TrussJoint(0, 0),
    TrussJoint(4, 0),
    TrussJoint(8, 0),
    TrussJoint(0, 3),
    TrussJoint(4, 3),
    TrussJoint(8, 3),
  ],
  members: const [
    TrussMember(0, 1, label: 'M1'),
    TrussMember(1, 2, label: 'M2'),
    TrussMember(3, 4, label: 'M3'),
    TrussMember(4, 5, label: 'M4'),
    TrussMember(0, 3, label: 'M5'),
    TrussMember(1, 4, label: 'M6'),
    TrussMember(2, 5, label: 'M7'),
    TrussMember(0, 4, label: 'M8'),
    TrussMember(1, 5, label: 'M9'),
  ],
  supports: const {0: TrussSupport.pin, 2: TrussSupport.roller},
  loads: const {},
);

void main() {
  group('LoadPath', () {
    test('الافتراضي الوتر السفلي مرتّب من الشمال لليمين', () {
      final p = LoadPath.bottomChord(_truss());
      expect(p.joints, [0, 1, 2]);
      expect(p.isEmpty, isFalse);
    });

    test('المسار بين عقدتين بياخد اللي على الخط بس', () {
      final p = LoadPath.between(_truss(), 3, 5); // الوتر العلوي
      expect(p.joints, [3, 4, 5]);
    });

    test('المسار المايل بياخد طرفيه', () {
      final p = LoadPath.between(_truss(), 0, 4); // قطري
      expect(p.joints, [0, 4]);
    });

    test('النص المكتوب على الورقة فيه الطرفين', () {
      final p = LoadPath.bottomChord(_truss());
      final d = p.describe(_truss());
      expect(d, 'unit load path: from (0.00, 0.00) to (8.00, 0.00)');
      expect(d.contains('unit load path'), isTrue);
    });

    test('مسار غلط ما بيكسرش', () {
      expect(LoadPath.between(_truss(), 2, 2).isEmpty, isTrue);
      expect(LoadPath.between(_truss(), 0, 99).isEmpty, isTrue);
    });
  });

  group('خط التأثير بيتبع المسار', () {
    final truss = _truss();

    test('المسار السفلي: خط تأثير M1 عند العقد 0 و 4 و 8', () {
      final il = memberInfluenceLine(
        truss,
        'M1',
        path: LoadPath.bottomChord(truss),
      );
      expect(il.positions, [0, 4, 8]);
      expect(il.values.length, 3);
    });

    test('المسار العلوي بيدي قيم مختلفة لنفس العضو', () {
      final bottom = memberInfluenceLine(
        truss,
        'M6',
        path: LoadPath.bottomChord(truss),
      );
      final top = memberInfluenceLine(
        truss,
        'M6',
        path: LoadPath.between(truss, 3, 5),
      );
      expect(top.positions, [0, 4, 8]);
      // القوة في M6 لازم تتغير مع مسار الحمل — ده سبب وجود المسار
      expect(top.values, isNot(equals(bottom.values)));
    });

    test('المسار المايل: الحمل بيقع على العقدتين بس', () {
      final il = memberInfluenceLine(
        truss,
        'M1',
        path: LoadPath.between(truss, 0, 4),
      );
      expect(il.positions.length, 2);
    });
  });
}
