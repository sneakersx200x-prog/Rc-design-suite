// إطار التلات مفاصل: النظام المحدد، وتفصيلته اللي كانت بتضيع.
//
// المفصل التالت في القمة هو اللي بيقفل المعادلة، فالنظام ده محدد مهما كان
// الإطار ليفل أو مايل. الكود كان بياخد الحل المغلق للليفل بس، والمايل بيقع على
// محرك الإطار - ومحرك الإطار مفيهوش مفصل في القمة، فالمايل كان بيتحل كإطار
// مرتين غير محدد، يعني نفس أرقام الـ٢ مفصلي بالحرف. الاختبارات دي بتقفل الباب
// ده: عزم القمة لازم يكون صفر في الحالتين.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/frame_system.dart';
import 'package:astruct/influence/hall_frame.dart';

HallFrameResult _run(HallFrameType type, {required bool inclined}) =>
    analyzeHallFrame(
      HallFrameGeometry(
        type: type,
        spanM: 20,
        heightM: 8,
        inclined: inclined,
        riseM: inclined ? 3 : 0,
      ),
      10,
    );

void main() {
  test('٣ مفاصل ليفل: الحل المغلق، وعزم القمة صفر', () {
    final r = _run(HallFrameType.threeHinged, inclined: false);
    expect(r.mCrownKNm, 0);
    expect(r.mBaseKNm, 0);
    expect(r.vKN, closeTo(10 * 20 / 2, 1e-9));
    // H = wL²/8h بارتفاع العمود
    expect(r.hKN, closeTo(10 * 400 / (8 * 8), 1e-9));
    expect(r.mEaveKNm, closeTo(r.hKN * 8, 1e-9));
  });

  test('٣ مفاصل مايل: عزم القمة صفر برضه، والدفع على ارتفاع القمة', () {
    final r = _run(HallFrameType.threeHinged, inclined: true);
    // ده اللي كان بيطلع 236.86 قبل التصليح: عزم في مفصل المفروض مفيهوش عزم.
    expect(r.mCrownKNm, 0);
    expect(r.mBaseKNm, 0);
    // H = wL²/(8(h + rise)): المفصل على ارتفاع 11 م فوق القواعد مش 8.
    expect(r.hKN, closeTo(10 * 400 / (8 * 11), 1e-9));
    // وعزم الوصلة على ارتفاع العمود، مش على ارتفاع القمة.
    expect(r.mEaveKNm, closeTo(r.hKN * 8, 1e-9));
    expect(r.mEaveKNm, lessThan(r.hKN * 11));
  });

  test('المايل مش الـ٢ مفصلي: الأرقام مختلفة في النظامين', () {
    final three = _run(HallFrameType.threeHinged, inclined: true);
    final two = _run(HallFrameType.twoHinged, inclined: true);
    expect(three.hKN, isNot(closeTo(two.hKN, 1)));
    expect(three.mCrownKNm, isNot(closeTo(two.mCrownKNm, 1)));
    // والمحدد ما بياخدش عزم عند القاعدة في أي حال.
    expect(two.mBaseKNm, 0);
  });

  test('الاتزان: الرأسي الكلي يساوي الحمل على البحر', () {
    for (final inclined in [false, true]) {
      final r = _run(HallFrameType.threeHinged, inclined: inclined);
      expect(2 * r.vKN, closeTo(10 * 20, 1e-9));
      expect(r.members.length, 2);
      expect(r.members.first.mMax, closeTo(r.mEaveKNm.abs(), 1e-9));
    }
  });
}
