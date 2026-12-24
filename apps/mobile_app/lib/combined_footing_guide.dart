// How the combined footing screen is used.
//
// This footing exists because two columns are close enough that one base is
// cheaper than two, so every number on it turns on the distance between those
// two columns and on where their resultant falls. A reader who changes the
// column spacing and not the width is designing a footing that is not there.
import 'design/usage_guide.dart';

const UsageGuide combinedFootingGuide = UsageGuide(
  title: 'دليل القاعدة المشتركة',
  subtitle: 'عمودان على قاعدة واحدة',
  flow:
      '١) المسافة بين العمودين ٢) عرض القاعدة وطولها ٣) السمك ٤) اقرا المحصلة '
      'وضغط التربة والقص — كل رقم بيتغيّر مع المسافة.',
  steps: [
    UsageStep(
      '١',
      'العمودان',
      'مقاسات العمودين والمسافة بينهما. المسافة هي اللي بتحدد شكل القاعدة.',
    ),
    UsageStep(
      '٢',
      'أبعاد القاعدة',
      'العرض والطول والبروز. المحصلة لازم تقع جوه العرض، مش على حرفه.',
    ),
    UsageStep(
      '٣',
      'السمك والغطا',
      'السمك من القص والثقب، والغطا من المشروع.',
    ),
    UsageStep(
      '٤',
      'ضغط التربة',
      'أقصى ضغط من المحصلة مقابل المسموح من تقرير الجسات. لو زاد، القاعدة '
          'محتاجة تكبر مش حديد أكتر.',
    ),
    UsageStep(
      '٥',
      'القص والثقب',
      'الفحص عند وش العمود وحول كل عمود، والنتيجة بتقول الرقم اللي فشل.',
    ),
    UsageStep(
      '٦',
      'الحديد',
      'اتجاهين، وكل اتجاه بياخد عزومه. الجدول بيطلع الأقطار والتباعد والكميات.',
    ),
  ],
  notes: [
    'قدرة التحمل ورتبة الخرسانة من المشروع، مش من الشاشة دي.',
    'لو المحصلة بره العرض، الشاشة بترفض ولا تصمّم على قاعدة مائلة.',
  ],
);
