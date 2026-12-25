// الإطار كمنظومة: كل رقم في المحاضرة يقابله رقم من المحرك، وصفحته معاه.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/frame_system.dart';
import 'package:astruct/app_state.dart';

void main() {
  // The messages these tests read are Arabic text: pin the language so the
  // engine's pickText/tr path is read in the language the assertions name,
  // instead of whichever language the test machine happens to run.
  setUp(() => AppState.instance.setLanguage('ar'));

  test('البحور والأعماق زي المحاضرة بالحرف', () {
    expect(spanRangeM(HallFrameType.threeHinged).min, 12);
    expect(spanRangeM(HallFrameType.threeHinged).max, 15);
    expect(spanRangeM(HallFrameType.threeHinged).maxWeakSoil, 24);
    expect(spanRangeM(HallFrameType.twoHinged).max, 22);
    expect(spanRangeM(HallFrameType.fixed).max, 24);

    // L = 20 م، مثبت: 20/16 = 1.25 م و20/14 = 1.43 م
    final fixed = frameDepthMm(HallFrameType.fixed, 20);
    expect(fixed.shallowestMm, closeTo(1250, 1e-6));
    expect(fixed.deepestMm, closeTo(1428.57, 0.01));
    // ٢ مفصلي: 20/14 = 1.43 و20/12 = 1.67
    final two = frameDepthMm(HallFrameType.twoHinged, 20);
    expect(two.shallowestMm, closeTo(1428.57, 0.01));
    expect(two.deepestMm, closeTo(1666.67, 0.01));
    // ٣ مفاصل: 20/10 = 2.00
    expect(
      frameDepthMm(HallFrameType.threeHinged, 20).deepestMm,
      closeTo(2000, 1e-6),
    );
  });

  test('مثال المحاضرة ص 34: L = 20 م والنسبة 12→14 والناتج 1.40 م', () {
    final d = frameDepthMm(HallFrameType.twoHinged, 20);
    // المحاضرة: 20/(12→14) = (1.66→1.42) ثم أخذت 1.40 م
    expect(d.deepestMm, closeTo(1666.67, 0.01));
    expect(d.shallowestMm, closeTo(1428.57, 0.01));
    // الرقم المختار 1400 مم أقل من حد النسبة بـ 28.57 مم — يبقى مش من النسبة
    expect(1400 - d.shallowestMm, closeTo(-28.57, 0.01));
  });

  test('الاختيار من التربة والبحر زي ص 9', () {
    expect(suggestType(FrameSoil.weak, 18).type, HallFrameType.threeHinged);
    expect(suggestType(FrameSoil.none, 18).type, HallFrameType.twoHinged);
    expect(suggestType(FrameSoil.none, 23).type, HallFrameType.fixed);
    expect(suggestType(FrameSoil.hard, 20).type, HallFrameType.fixed);
  });

  test('التربة الضعيفة مع إطار غير محدد: المحرك يعترض', () {
    final c = typeConflict(FrameSoil.weak, 18, HallFrameType.fixed);
    expect(c, isNotNull);
    expect(c!.source, 'محاضرة 8 ص 8 و9');
    // نفس الاختيار على تربة صلبة: ما فيش اعتراض
    expect(typeConflict(FrameSoil.hard, 18, HallFrameType.fixed), isNull);
    // بحر أكبر من المسموح: اعتراض
    expect(typeConflict(FrameSoil.hard, 26, HallFrameType.fixed), isNotNull);
    expect(typeConflict(FrameSoil.hard, 8, HallFrameType.fixed), isNotNull);
  });

  test('نوع الوصلة من نسبة الجساءة لا من الاختيار', () {
    expect(
      jointType(beamDepthM: 0.60, columnDepthM: 0.50).rigid,
      isTrue,
    ); // 0.50 ≥ 0.48
    expect(
      jointType(beamDepthM: 0.70, columnDepthM: 0.50).rigid,
      isFalse,
    ); // 0.50 < 0.56
    final hinged = jointType(beamDepthM: 0.60, columnDepthM: 0.30);
    expect(hinged.rigid, isFalse);
    expect(hinged.verdict, contains('t_b/2'));
    // الحالة اللي بين الاثنين لازم تتقال صريحة، مش تتحسب مثبتة
    final between = jointType(beamDepthM: 1.00, columnDepthM: 0.60);
    expect(between.verdict, contains('بين الاثنين'));
    // ومش بيسيب المصمم واقف: بيقول له الأرقام اللي تدخله حالة معروفة
    expect(between.options.length, 3);
    expect(between.options.first, contains('750')); // t_c/0.8 = 600/0.8
    expect(between.options[1], contains('1200')); // 2 t_c
    // الحالات المعروفة مالهاش خيارات
    expect(jointType(beamDepthM: 0.60, columnDepthM: 0.50).options, isEmpty);
  });

  test('أبعاد المفصل الحقيقي من ص 10', () {
    final h = realHingeDimensions(t1Mm: 300, t2Mm: 300, yMm: 780);
    expect(h.gapMm, 20);
    expect(h.xMm, closeTo(200, 1e-9));
    // e = 200 × 600 / 780 = 153.8 مم
    expect(h.eMm, closeTo(153.85, 0.01));
    // المدى (0.25→0.50) م في المحاضرة ناتج أرقامها هي، مش شرط على أي t وy:
    // بنفس الصيغة، المدى بيطلع لما t1+t2 = 600 و y ≈ 320 مم أو أقل
    final inRange = realHingeDimensions(t1Mm: 300, t2Mm: 300, yMm: 480);
    expect(inRange.eMm / 1000, greaterThanOrEqualTo(0.25));
    expect(inRange.eMm / 1000, lessThan(0.50));
  });
}
