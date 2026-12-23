import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/equation.dart';

void main() {
  _arabicGuard();

  group('Eq — نص المعادلة مع التعويض', () {
    test('المعادلة والنتيجة والوحدة في سطر واحد', () {
      const e = Eq(
        symbol: 'Q_ujh',
        formula: 'A_s·λ·f_y/γ_s − Q_uCol',
        subst: '3926.99×1.25×420/1.15 − 1544.96',
        result: '1707.39',
        unit: 'kN',
        source: 'Eq 6-58، PDF p. 257',
      );
      expect(
        e.working,
        'A_s·λ·f_y/γ_s − Q_uCol = 3926.99×1.25×420/1.15 − 1544.96 = 1707.39 kN',
      );
      expect(e.full, startsWith('Q_ujh: '));
    });

    test('رقم بلا وحدة ما بياخدش وحدة', () {
      const e = Eq(
        symbol: 'stability',
        formula: 'm + r − 2j',
        subst: '9 + 3 − 12',
        result: '0',
        source: 'degree of indeterminacy',
      );
      expect(e.working, 'm + r − 2j = 9 + 3 − 12 = 0');
    });

    test('قيمة من جدول: التعويض هو شروط الجدول مش أرقام', () {
      final e = Eq.lookup(
        symbol: 'k_j',
        table: 'Table 6-15',
        conditions: 'نوع (٢)، ٤ أوجه، عمود مستمر',
        result: '0.90',
        source: 'PDF p. 258',
      );
      // الشروط عربية ⇒ بتروح للمصدر، والسطر اللاتيني يبقى الجدول والناتج بس
      expect(e.working, 'Table 6-15 = 0.90');
      expect(e.source, contains('نوع (٢)، ٤ أوجه، عمود مستمر'));
      expect(hasArabic(e.working), isFalse);
    });
  });

  group('sheetScale — مقياس الورقة نسبة مش بكسل', () {
    test('٩٫٣ متر على ١٨٦ مم تطلع 1:50 بالضبط', () {
      final s = sheetScale(realWidthM: 9.3, paperWidthMm: 186);
      expect(s.label, '1:50');
      expect(s.exact, isTrue);
      expect(s.mmPerM, closeTo(20, 1e-9));
    });

    test(
      '٨ متر على ١٨٦ مم مش نسبة قياسية ⇒ not to scale، والشريط هو المرجع',
      () {
        final s = sheetScale(realWidthM: 8, paperWidthMm: 186);
        expect(s.label, 'not to scale');
        expect(s.exact, isFalse);
        // أقرب نسبة أكبر: 1:50 ⇒ 20 مم لكل متر، والرسمة 160 مم داخل 186 مم
        expect(s.mmPerM, closeTo(20, 1e-9));
        expect(8 * s.mmPerM, lessThanOrEqualTo(186));
      },
    );

    test('الرسمة الصغيرة بتاخد أكبر نسبة (أقرب تكبير)', () {
      final s = sheetScale(realWidthM: 2, paperWidthMm: 186);
      expect(s.denominator, 20);
      expect(s.mmPerM, closeTo(50, 1e-9));
    });

    test('مدخلات غلط ما بتكسرش', () {
      final s = sheetScale(realWidthM: 0, paperWidthMm: 186);
      expect(s.label, 'not to scale');
      expect(s.mmPerM, 0);
    });
  });
}

// ---------------------------------------------------------------------------
// حارس الأسطر: أي حرف عربي في سطر المعادلة بيفشل التست.
// ---------------------------------------------------------------------------
void _arabicGuard() {
  group('حارس الأسطر العربية', () {
    test('hasArabic بتمسك العربي والترقيم العربي', () {
      expect(hasArabic('حصر الوصلة'), isTrue);
      expect(hasArabic('a، b'), isTrue);
      expect(hasArabic('«ملاحظة»'), isTrue);
      expect(hasArabic('٤ أوجه'), isTrue);
    });

    test('السطر اللاتيني المسموح مش بيتمسك', () {
      expect(hasArabic('k_j: Table 6-15 = 0.90'), isFalse);
      expect(
        hasArabic(
          'A_s·λ·f_y/γ_s − Q_uCol = 3926.99×1.25×420/1.15 − 1544.96 = 1707.39 kN',
        ),
        isFalse,
      );
      expect(hasArabic('m + r − 2j = 9 + 3 − 12 = 0'), isFalse);
      expect(hasArabic('0.313·base·(A_g/A_k − 1) = 717.92 mm²'), isFalse);
      expect(
        hasArabic('MIN(8·φ_long, 24·φ_tie, b_min/2, 150) = 128 mm'),
        isFalse,
      );
    });

    test('assertLatinEquation بترمي على العربي وبتعدي على اللاتيني', () {
      expect(() => assertLatinEquation('k_j = 0.90'), returnsNormally);
      expect(() => assertLatinEquation('k_j = ٠٫٩٠'), throwsArgumentError);
      expect(
        () => assertLatinEquation('حصر الوصلة = 0.90'),
        throwsArgumentError,
      );
    });

    test('كل معادلة في الموديول سطرها لاتيني بالكامل', () {
      final eqs = <Eq>[
        const Eq(
          symbol: 'Q_ujh',
          formula: 'A_s·λ·f_y/γ_s − Q_uCol',
          subst: '3926.99×1.25×420/1.15 − 1544.96',
          result: '1707.39',
          unit: 'kN',
          source: 'Eq 6-58',
        ),
        const Eq(
          symbol: 'stability',
          formula: 'm + r − 2j',
          subst: '9 + 3 − 12',
          result: '0',
          source: 'degree of indeterminacy',
        ),
        Eq.lookup(
          symbol: 'k_j',
          table: 'Table 6-15',
          conditions: 'نوع II · ٤ أوجه · مستمر',
          result: '0.90',
          source: 'PDF p. 258',
        ),
        const Eq(
          symbol: 'A_j',
          formula: 'b_j·c2',
          subst: '1071×1071',
          result: '1147959',
          unit: 'mm²',
          source: 'b_j definition',
        ),
      ];
      for (final e in eqs) {
        expect(
          hasArabic(e.working),
          isFalse,
          reason: 'سطر مقلوب: ${e.working}',
        );
        assertLatinEquation(e.working);
      }
    });
  });
}
