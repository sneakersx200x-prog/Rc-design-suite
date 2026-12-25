# ASTRUCT — Dashboard UI (Flutter)

واجهة الداشبورد لتطبيق **ASTRUCT** (تصميم المنشآت الخرسانية المسلحة + حصر الكميات).
Black-and-white interface, full colour spectrum only inside data (materials, charts, status).
Arabic (RTL) and English, dark and light, desktop / tablet / phone.

> **Status: UI only.** كل الأرقام في الداشبورد منقولة من ملف الإكسل (مشروع "مبنى سكني نموذجي")
> ومحطوطة في `lib/data/mock_data.dart`. لما محرك الحسابات يجهز، بدّل الكلاس `Sample` ببياناتك.
> الأكواد اتكتبت من غير تشغيل Flutter عندي، فلو ظهر أي خطأ في `flutter analyze` ابعتهولي.

## التشغيل على جهازك

```bash
flutter create . --project-name astruct --platforms=android,web,windows   # مرة واحدة: يعمل مجلدات المنصات
flutter pub get
flutter run -d chrome        # أو -d windows / أي موبايل متوصل
```

## التشغيل على GitHub (من غير ما تنزّل Flutter)

1. ارفع محتوى المجلد ده كله على مستودع جديد (بما فيه مجلد `.github`).
2. افتح تبويب **Actions** ← workflow اسمه **Build ASTRUCT** ← يشتغل تلقائي مع كل push (أو Run workflow).
3. بعد ما يخلص (بياخد دقايق) نزّل من **Artifacts**:
   - `astruct-apk` ← ملف APK تثبته على الموبايل.
   - `astruct-web` ← نسخة الويب.

الـ workflow بيعمل `flutter create` تلقائي أول مرة، وبيضيف صلاحية الإنترنت للأندرويد
(مطلوبة لتحميل الخطوط من Google Fonts).

## الخطوط

`google_fonts`: **Inter** للإنجليزي و **IBM Plex Sans Arabic** للعربي (بتتحمل أول تشغيل وتتخزن).
لو عايز تشتغل أوفلاين: حمّل ملفات الخطوط وحطها في `assets/fonts` وراجع توثيق الحزمة.

## الهيكل

```
lib/
  main.dart, app.dart          نقطة البداية + MaterialApp + RTL
  theme/tokens.dart            ألوان وتوكنز (dark / light)  <- غيّر الألوان من هنا
  theme/app_theme.dart         ThemeData + الخطوط
  theme/text.dart              ts(): ستايل نص موحّد
  state/app_state.dart         حالة التطبيق (ثيم، لغة، تنقل، فلاتر) + AppScope
  data/mock_data.dart          أرقام المشروع النموذجي (من الإكسل)
  data/nav_items.dart          عناصر القائمة = شيتات الإكسل
  shell/                       sidebar / top bar / bottom nav / app shell
  widgets/                     SectionCard, KpiCard, StatusChip, Segmented, Pressable ...
  painters/                    رسومات CustomPainter: المسقط، الواجهة، الدونات، المؤشرات
  screens/dashboard_screen.dart  الداشبورد (+ screens/dashboard/*.dart الكروت)
  screens/placeholder_screen.dart  باقي الشاشات (قريبًا)
assets/brand/                  أيقونة ASTRUCT (أبيض للثيم الداكن / أسود للفاتح)
```

## نقاط التصميم

- **أسود وأبيض للهيكل، والألوان للبيانات فقط**: خرسانة = رمادي فاتح، حديد = أزرق، أسمنت = بنفسجي،
  رمل = كهرماني، زلط = تركواز، طوب = وردي أحمر. الحالة: سليم أخضر / مراجعة كهرماني / تنبيه أزرق / فشل أحمر.
- الرسومات (المسقط، الواجهة، الدونات، شريط المدى) مرسومة بـ `CustomPainter` من غير مكتبات رسم.
- التبديل بين العربي والإنجليزي من الشريط العلوي، والثيم من الأيقونة جنبه.
- التخطيط بيتغير حسب العرض: شاشة كبيرة (قائمة كاملة) / تابلت (قائمة أيقونات) / موبايل (شريط سفلي).

## ملاحظة هندسية

الأرقام للتصميم الأولي وليست موافقة تنفيذ — نفس تنبيه ملف الإكسل
(DEVELOPMENT / NOT CODE-VERIFIED). الداشبورد بتعرض التنبيه ده في القائمة الجانبية وفي العنوان.

© م. عبدالرحمن ممدوح خلف
