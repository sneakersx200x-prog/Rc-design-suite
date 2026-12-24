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
      '١) اكتب فراغ السلم وارتفاع الدور ٢) الشاشة تطلع القائمة والنايمة ٣) راجع '
      'البلاطة والحديد ٤) الرسومات للورشة — ومفيش رسمة قبل ما السلم يتحسب.',
  steps: [
    UsageStep(
      '١',
      'الفراغ',
      'طول وعرض فراغ السلم وارتفاع الدور. دي اللي بتحدد كل حاجة بعدها.',
    ),
    UsageStep(
      '٢',
      'القائمة والنايمة',
      'الشاشة تختار القائمة تحت الحد الأقصى، والنايمة من ٢R + T. لو مش '
          'مطابقة، الشاشة تقول الرقم اللي فشل، مش سلم تقريبي.',
    ),
    UsageStep(
      '٣',
      'البلاطة',
      'السمك والعزم والحديد على اعتبار سلم بلاطة بحر واحد، بند ٦-٢-١-٢، '
          'والبحر الفعّال من ٦-٢-١-١-١.',
    ),
    UsageStep(
      '٤',
      'الحديد',
      'الجدول بيطلع الأقطار والأعداد والقص والرجل، ومنه الكميات.',
    ),
    UsageStep(
      '٥',
      'الرسومات',
      'أربع لوحات للورشة. بتتفتح بعد ما السلم يتحسب، وبتتصدّر DXF.',
    ),
    UsageStep(
      '٦',
      'المدخلات',
      'الغطا والمواد من المشروع، مش من الشاشة دي: نفس القيم اللي البلاطات '
          'والكمرات بتتصمم بيها.',
    ),
  ],
  notes: [
    'الفراغ اللي مش بيستوعب السلم مش سلم فاشل — الشاشة بترفض وبتقول الحد.',
    'مفيش بند تصميم للسلالم في طبعة ٢٠٢٥؛ الشاشة بتستخدم بند البلاطة وتقول كده.',
  ],
);
