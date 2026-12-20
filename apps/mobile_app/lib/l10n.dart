import 'app_state.dart';

// One dictionary, one function. Every visible string that is not an engineering
// symbol goes through tr(); engineering symbols and units stay as they are,
// because f_cu, wL, mm and kN are not words and translating them would be
// wrong, and they are wrapped so a right-to-left layout cannot reorder them.
//
// A missing key returns the English, which is visible in a render rather than
// silently blank.

const Map<String, String> _ar = {
  // Shell
  'Home': 'الرئيسية',
  'Projects': 'المشاريع',
  'Tools': 'الأدوات',
  'Settings': 'الإعدادات',
  'About': 'عن التطبيق',
  'Inputs': 'المدخلات',
  'Columns': 'الأعمدة',
  'Beams': 'الكمرات',
  'Slabs': 'البلاطات',
  'Model': 'المجسم',
  'Loads': 'الأحمال',
  'New project': 'مشروع جديد',

  // Home
  'CURRENT PROJECT': 'المشروع الحالي',
  'No project yet': 'لا يوجد مشروع بعد',
  'NO RESULTS YET': 'لا نتائج بعد',
  'Computed by the app, in the app': 'محسوب داخل التطبيق',
  'Create a project': 'أنشئ مشروعاً',
  'MODULES': 'الوحدات',
  'SETTINGS': 'الإعدادات',
  'units, optional workbook comparison': 'الوحدات، ومقارنة اختيارية بملف إكسل',
  'Cover and fire': 'الغطاء والحريق',
  'Areal loads, computed': 'أحمال المسطحات',
  'Panel by panel': 'بلاطة ببلاطة',
  'Grid, columns, floors': 'الشبكة والأعمدة والأدوار',
  'Flexure, shear, stirrups': 'انحناء وقص وكانات',
  'Solid, flat, panel tables': 'بلاطات مصمتة وفلات وبانل',
  'Axial and biaxial': 'محوري وثنائي المحور',
  'Isolated footings': 'قواعد منفصلة',
  'Caps and anchorage': 'كابات وتثبيت',
  'Steel structures': 'منشآت معدنية',
  'Frames and load cases': 'إطارات وحالات تحميل',
  'PDF and BOQ': 'تقرير وحصر',
  'OWN ENGINE': 'محرك التطبيق',
  'NOT AVAILABLE': 'غير متاح',

  // Settings
  'LANGUAGE AND THEME': 'اللغة والمظهر',
  'Language': 'اللغة',
  'Theme': 'المظهر',
  'Dark': 'غامق',
  'Light': 'فاتح',
  'System': 'حسب النظام',
  'COMPARE AGAINST A WORKBOOK': 'المقارنة مع ملف إكسل',
  'ABOUT': 'عن التطبيق',
  'Ownership and authorship': 'حقوق الملكية والتطوير',
  'WORKBOOK': 'ملف إكسل',
  'NONE OPEN': 'لا يوجد ملف',
  'YOUR FILE': 'ملفك',
  'No workbook open': 'لا يوجد ملف إكسل مفتوح',
  'OPEN WORKBOOK': 'افتح ملف إكسل',
  'OPEN A DIFFERENT FILE': 'افتح ملفاً آخر',
  'READING THE FILE...': 'جارٍ قراءة الملف...',

  // Projects
  'the inputs you keep, by name': 'المدخلات التي تحفظها، بالاسم',
  'CREATE A PROJECT': 'أنشئ مشروعاً',
  'NEW PROJECT': 'مشروع جديد',
  'OPEN': 'افتح',
  'RENAME': 'إعادة تسمية',
  'COPY': 'نسخ',
  'DELETE': 'حذف',
  'PROJECTS': 'المشاريع',
  'WHAT IS SAVED': 'ما تم حفظه',
  'Name': 'الاسم',
  'SAVE': 'حفظ',
  'KEEP': 'إبقاء',
  'New project name': 'اسم المشروع',

  // New project form
  'A project with no file behind it': 'مشروع بلا ملف خلفه',
  'Project name': 'اسم المشروع',
  'Bays along X, metres': 'البحور في اتجاه X، بالمتر',
  'Bays along Y, metres': 'البحور في اتجاه Y، بالمتر',
  'Floors': 'عدد الأدوار',
  'Storey height, metres': 'ارتفاع الدور، بالمتر',
  'Design load, kN/m²': 'حمل التصميم، kN/m²',
  'Create the project': 'إنشاء المشروع',
  'Saving…': 'جارٍ الحفظ…',

  // Inputs
  'Concrete cover': 'الغطاء الخرساني',
  'FIRE PERIOD': 'مدة مقاومة الحريق',
  'hours': 'ساعة',
  'Prestressed member': 'عنصر سابق الإجهاد',
  'DURABILITY': 'الديمومة',
  'Durability cover': 'غطاء الديمومة',
  'Slab cover': 'غطاء البلاطة',
  'Beam cover': 'غطاء الكمرة',
  'Column cover': 'غطاء العمود',
  'Footing cover': 'غطاء القاعدة',
  'Plaster': 'المحارة',
  'no plaster': 'بدون محارة',
  'cement mortar': 'مونة أسمنتية',
  'lightweight insulating': 'عازل خفيف',
  'WHAT THE TABLES ALSO REQUIRE': 'ما تشترطه الجداول أيضاً',
  'Beam continuity': 'استمرارية الكمرة',
  'Beam width': 'عرض الكمرة',
  'Column aggregate': 'نوع الركام',
  'Column least dimension': 'أصغر بُعد للعمود',
  'Slab thickness': 'سُمك البلاطة',
  'FIRE VERDICT': 'نتيجة فحص الحريق',
  'per element': 'لكل عنصر',
  'continuous': 'مستمرة',
  'simply supported': 'بسيطة',
  'carbonation': 'كربنة',
  'chlorides': 'كلوريدات',
  'seawater': 'مياه بحر',
  'sulphates': 'كبريتات',
  'carbonate': 'جيري',
  'siliceous': 'سيليسي',
  'medium weight': 'متوسط الوزن',
  'yes': 'نعم',
  'no': 'لا',

  // Columns
  'GROUPS': 'المجموعات',
  'DETAIL': 'التفصيل',
  'GOVERNING CHECK': 'الحاكم',
  'HIS REFERENCE': 'مرجعه',
  'WHAT IT DECIDED': 'ما قرره',
  'YOUR SECTION AND LOAD': 'قطاعك وحملك',
  'THE DETAIL': 'التفصيل',
  'Width  b': 'العرض b',
  'Depth  h': 'العمق h',
  'Axial  Pu': 'المحوري Pu',
  'Fire': 'الحريق',

  // Beams
  'Every beam line in the model, designed by the app': 'كل خط كمرات في المجسم، يصممه التطبيق',
  'Design load': 'حمل التصميم',

  // About
  'RC Design Suite · ECP 203 / 2025': 'RC Design Suite · الكود المصري 203 / 2025',
};

bool get isArabic => AppState.instance.language == 'ar';

/// The string in the chosen language. English is the key, so a missing entry is
/// the English text and never an empty line.
String tr(String en) => isArabic ? (_ar[en] ?? en) : en;

/// A number, unit or code symbol: kept as it is and isolated so a right-to-left
/// line cannot reorder it.
String sym(String s) => '\u2068$s\u2069';
