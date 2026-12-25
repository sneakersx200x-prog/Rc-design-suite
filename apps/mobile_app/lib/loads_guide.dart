// How the loads screen is used.
//
// The screen is the first one he can change rather than read, and every design
// on every other screen hangs off it: the slab, the beam, the column, the
// footing. A reader who does not know that will type a number here and wonder
// why the slabs did not move, or leave a box empty and wonder why nothing is
// designed. So the guide says both things before the first box.
import 'design/usage_guide.dart';

const UsageGuide loadsGuide = UsageGuide(
  title: 'دليل شاشة الأحمال',
  subtitle: 'الأحمال المساحية · ECP 203',
  flow:
      '1) اكتب الثمانية أرقام 2) الشاشة بتجمع الحمل التصميمي 3) أي خانة فاضية '
      'معناها المشروع مالوش حمل تصميم، ومفيش بلاطة ولا كمرة تتصمم.',
  steps: [
    UsageStep(
      '1',
      'وزن الخرسانة',
      'kN/m³، وعادة 25. ده اللي بيحول سماكة البلاطة لحمل.',
    ),
    UsageStep(
      '2',
      'تشطيبات الأرضيات',
      'kN/m² على الدور. بيدخل في الحمل الدائم لكل بلاطة.',
    ),
    UsageStep('3', 'محارة السقف', 'kN/m² من تحت. بتتضاف على نفس الحمل الدائم.'),
    UsageStep(
      '4',
      'القواطيع والحوائط',
      'kN/m² موزعة على البلاطة. لو الدور مش عليه قواطيع سيبه صفر.',
    ),
    UsageStep(
      '5',
      'دائم إضافي',
      'أي حمل دائم مش داخل في اللي فوق: رخام زيادة، أرضية مرتفعة، معدات ثابتة.',
    ),
    UsageStep(
      '6',
      'تشطيبات السطح',
      'kN/m² للسطح لوحده، لأن السطح بيختلف عن الأدوار.',
    ),
    UsageStep(
      '7',
      'الحي للأدوار',
      'kN/m². لو زاد عن 5 الشاشات بتحول الفحص لمراجعة، مش تمرير.',
    ),
    UsageStep('8', 'الحي للسطح', 'kN/m² للسطح، وممكن يختلف عن الأدوار.'),
    UsageStep(
      '9',
      'الحمل التصميمي',
      'الشاشة بتجمعه: الدائم × معامله + الحي × معامله، والمعاملين من جدول '
          'الكود. الرقم ده هو اللي بتقراه البلاطات والكمرات.',
    ),
  ],
  notes: [
    'الخانة الفاضية معناها «غير مدخل»، مش صفر: الشاشات بتقول ناقص ومابتتصممش.',
    'الأرقام دي بتتخزن مع المشروع، فبتفضل زي ما هي لما تقفل وتفتح.',
    'مفيش كتابة على ملف الإكسل: ملفه مرجع، والشاشة دي نسخة التطبيق.',
  ],
);
