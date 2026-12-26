// How the stairs screen is used.
//
// The stair is built from the space it has to live in, not typed in as a
// finished flight: the storey height and the well give the riser and the going,
// the going and the height give the flight, and the flight gives the bars. A
// reader who starts at the DRAWINGS tab will find nothing to read, so the guide
// says where the screen starts.
import 'design/usage_guide.dart';

const UsageGuide stairsGuide = UsageGuide(
  title: 'دليل شاشة السلالم',
  subtitle: 'سلم بحر واحد · من الفراغ للحديد',
  flow:
      '1) اكتب فراغ السلم وارتفاع الدور 2) الشاشة تطلع القائمة والنايمة 3) راجع '
      'البلاطة والحديد 4) الرسومات للورشة — ومفيش رسمة قبل ما السلم يتحسب.',
  steps: [
    UsageStep(
      '1',
      'الفراغ',
      'طول وعرض فراغ السلم وارتفاع الدور. دي اللي بتحدد كل حاجة بعدها.',
    ),
    UsageStep(
      '2',
      'القائمة والنايمة',
      'الشاشة تختار القائمة تحت الحد الأقصى، والنايمة من 2R + T. لو مش '
          'مطابقة، الشاشة تقول الرقم اللي فشل، مش سلم تقريبي.',
    ),
    UsageStep(
      '3',
      'البلاطة',
      'السمك والعزم والحديد على اعتبار سلم بلاطة بحر واحد، بند 6-2-1-2، '
          'والبحر الفعال من 6-2-1-1-1.',
    ),
    UsageStep(
      '4',
      'الحديد',
      'الجدول بيطلع الأقطار والأعداد والقص والرجل، ومنه الكميات.',
    ),
    UsageStep(
      '5',
      'الرسومات',
      'أربع لوحات للورشة. بتتفتح بعد ما السلم يتحسب، وبتتصدر DXF.',
    ),
    UsageStep(
      '6',
      'المدخلات',
      'الغطاء والمواد من المشروع، مش من الشاشة دي: نفس القيم اللي البلاطات '
          'والكمرات بتتصمم بيها.',
    ),
  ],
  notes: [
    'الفراغ اللي مش بيستوعب السلم مش سلم فاشل — الشاشة بترفض وبتقول الحد.',
    'مفيش بند تصميم للسلالم في طبعة 2025؛ الشاشة بتستخدم بند البلاطة وتقول كده.',
  ],
);
