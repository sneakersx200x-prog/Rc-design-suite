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
      '1) المسافة بين العمودين 2) عرض القاعدة وطولها 3) السمك 4) اقرا المحصلة '
      'وضغط التربة والقص — كل رقم بيتغير مع المسافة.',
  steps: [
    UsageStep(
      '1',
      'العمودان',
      'مقاسات العمودين والمسافة بينهما. المسافة هي اللي بتحدد شكل القاعدة.',
    ),
    UsageStep(
      '2',
      'أبعاد القاعدة',
      'العرض والطول والبروز. المحصلة لازم تقع جوه العرض، مش على حرفه.',
    ),
    UsageStep(
      '3',
      'السمك والغطاء',
      'السمك من القص والثقب، والغطاء من المشروع.',
    ),
    UsageStep(
      '4',
      'ضغط التربة',
      'أقصى ضغط من المحصلة مقابل المسموح من تقرير الجسات. لو زاد، القاعدة '
          'محتاجة تكبر مش حديد أكتر.',
    ),
    UsageStep(
      '5',
      'القص والثقب',
      'الفحص عند وش العمود وحول كل عمود، والنتيجة بتقول الرقم اللي فشل.',
    ),
    UsageStep(
      '6',
      'الحديد',
      'اتجاهين، وكل اتجاه بياخد عزومه. الجدول بيطلع الأقطار والتباعد والكميات.',
    ),
  ],
  notes: [
    'قدرة التحمل ورتبة الخرسانة من المشروع، مش من الشاشة دي.',
    'لو المحصلة بره العرض، الشاشة بترفض ولا تصمم على قاعدة مائلة.',
  ],
);
