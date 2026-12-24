# جرد مرجع المستخدم — الزيب والـPDF

**المصدر:** `ASTRUCT-flutter-dashboard-0dc53be3.zip` (٤٢ ملف، ٣٥ منهم `.dart`، جذرهم `astruct/`) و`ASTRUCT-dashboard-design-7c69026c.pdf` (١٠ صفحات، نص مستخرج بـ`pdftotext`).
**كل مسار تحت من جذر `astruct/` في الزيب.** الجرد ده قراءة كود، مش تشغيل: مفيش Flutter هنا، فمفيش بناء ولا تست.

---

## ١. مخالفات قواعدنا

### أ. offline-first — المرجع محتاج إنترنت
| الملف:السطر | اللي فيه |
|---|---|
| `pubspec.yaml:12` | `google_fonts: ^6.2.1` — الاعتماد الوحيد غير Flutter |
| `lib/theme/text.dart:31` | `GoogleFonts.getFont(...)` جوّه `ts()` — يعني مع **كل** نص على الشاشة |
| `lib/theme/app_theme.dart:18` | `GoogleFonts.getTextTheme(...)` |
| `lib/app.dart:9` + `lib/main.dart:7` | `webFonts = true` افتراضي، و`const AstructApp()` مش بتمرّر غيره → **true على الجهاز** |
| `lib/state/app_state.dart:10` | التعليق نفسه: «false in tests / offline builds» |
| `.github/workflows/build.yml:32-37` | بيضيف `android.permission.INTERNET` للـmanifest **عشان الخطوط** |

**الحكم:** مخالف. عندنا Manrope + NotoSansArabic مدمجين في `assets/fonts`، وصفر شبكة. الخط في المرجع بيتحمّل وقت التشغيل: من غير اتصال بيرجع لخط النظام، والشكل بيتغيّر من غير ما حد يقول.

### ب. الأرقام من مشروع حقيقي — كلها ثوابت
| الملف:السطر | اللي فيه |
|---|---|
| `lib/data/mock_data.dart:5-8` | تعليقه هو: «Every number below is copied from the Excel workbook … Replace with live calculation results when the engine is wired in» |
| `lib/data/mock_data.dart:17-19,48` | `floors = 5` · `planW = 15.0` · `planD = 12.0` · `concreteM3 = 275.00959` |
| `lib/screens/dashboard_screen.dart:160-250` | الستة كروت KPI كلها من `Sample.*` |
| `plan_card.dart:28,111-115` · `elevation_card.dart:23-50` · `checks_card.dart:35-53` · `indicators_card.dart` · `donut_card.dart` | نفس الحكاية |

**الحكم:** **صفر رقم** جاي من محرك أو مشروع. الأرقام مش مخترعة — دي منقولة من ورق المستخدم («Sample residential building»، ٢٠٢٦-١١-٠٦) — بس مجمّدة: مشروع تاني مش هيغيّر حاجة.

### ج. الأرقام العربية-الهندية
- **مفيش ولا رقم عربي-هندي** في الـ٣٥ ملف (بحثت `U+0660–U+0669`: صفر نتيجة).
- `lib/data/models.dart:99-112` `fmtNum` بيطبع لاتيني بفواصل دايمًا، حتى في العربي → **متوافق** مع قاعدتنا.
- **بس مفيش أي حقل إدخال في الزيب خالص** (`TextField`/`TextFormField`/`EditableText`: صفر). فقاعدة المدخلات مش قابلة للتطبيق هنا — مفيش مدخلات أصلاً.

---

## ٢. ودجت بتدّعي بيانات وهي ثابتة

| الملف:السطر | الادعاء | الحقيقة |
|---|---|---|
| `lib/screens/dashboard_screen.dart:290` | «فحص حي 376 / 376» | من `mock_data.dart:66` `qa = '376 / 376'`. **مفيش فحص حي** — «حي» كلمة على ثابت |
| `lib/shell/top_bar.dart:204-224` | مربع بحث «Search modules, elements…» + «Ctrl K» | `Text` جوّه `Container` مزخرف، مش حقل، ومفيش اختصار مربوط |
| `lib/shell/top_bar.dart:33-35` | أيقونة إشعارات | `onTap: () {}` |
| `lib/shell/top_bar.dart:242` | زر «Export report» | `onTap: () {}` |
| `lib/screens/placeholder_screen.dart:11-40` | ١١ موديول | شاشة بديلة. الـPDF بيقولها صريحة، وده سلوك مقبول مؤقتاً |
| `lib/shell/sidebar.dart:307` | «Development build · not code-verified» | ده **صادق** ومفيد — يستحق ينتقل عندنا |

---

## ٣. الـPDF مقابل الزيب

**مطابق (اتأكدت منه في الكود):** الثيمين (dark/light) · العربي RTL · الـ٣ breakpoints بالظبط (sidebar 280 · rail 76 · top bar 68/58 · bottom bar 62 — `sidebar.dart:52`، `top_bar.dart:40,87`، `bottom_nav.dart:43`) · ٥ كروت داشبورد · ٥ رسّامين · `build.yml` · اختبار جمع الأرقام (`test/widget_test.dart:11-18`).

**في الـPDF ومش في الزيب كسلوك:** البحث · «Ctrl K» · تصدير التقرير · الإشعارات — كلهم موجودين كشكل وبس. الـPDF بيوريهم كأنهم شغالين.

**في الزيب ومش في الـPDF:** مفيش حاجة تستاهل.

**والـPDF صادق في حاجتين مهمين:** بيقول إن الكود ما اتجمعش، وبيقول «eleven modules open a placeholder». مفيهوش وعد بكود شغال.

---

## ٤. تعارض التوكنز — ومين يكسب

| الدور | الزيب `AppTokens.dark` | التطبيق `SheetPalette.dark` (30dbc2eb) | مين يكسب ولية |
|---|---|---|---|
| الأرضية | `#09090B` | `#000000` | **التطبيق** — كلمة المستخدم «أسود»، وعلى OLED الرمادي القريب بيبان رمادي |
| السطح/الكارت | `#111113` | `#141413` | **التطبيق** — الزيب مزرق (B>R) والإصلاح اللي اتعمل كان محايد |
| السطح التاني | `#17171A` | `#0D0D0C` | **التطبيق** |
| الحد | `#26262B` | `#2A2A26` | **التطبيق** — محايد داكني، مش أزرق |
| النص | `#FAFAFA` | `#FFFFFF` | **التطبيق** |
| الثانوي | `#A1A1AA` | `#9C9C9C` | **التطبيق** — مقيس 6.71:1 على `#141413` |
| الخافت | `#80808A` | `#6E6E6E` | **التطبيق** |
| مراجعة | `#FBBF24` | `#C77700` | **التطبيق** — الأصفر الفاتح بيصرخ على الأسود، والكهرماني أهدى وأدق للمعنى |
| الحالات | ٤ كلمات: ok/review/info/fail (`models.dart:7`، `status_chip.dart:32-35`) | ٥ + `unverified`: pass/review/fail/open/inputBlocked | **التطبيق** — «info» مش حالة فحص، و`open` و`inputBlocked` ناقصين في الزيب |

**الإضافة الحقيقية في الزيب: طيف ١٠ ألوان للبيانات** (`tokens.dart:97-107`: blue/violet/pink/rose/orange/amber/lime/green/teal/cyan). التطبيق مالوش طيف.
**القرار المقترح:** الطيف يفضل **للبيانات بس** (أعمدة، شرائح، خامات) وممنوع على الواجهة — ده متسق مع «التمييز للشيء المختار بس». ويتقص لـ**٥** اللي الـPDF نفسه بيسميهم (حديد/أسمنت/رمل/زلط/طوب + خرسانة رمادي). `pink` · `lime` · `cyan` · `orange` · `violet` يتشالوا إلا لو رسمة بعينها محتاجة سلسلة تانية.

**واحدة لصالح الزيب:** فكرة «كل خامة ليها لون ثابت في كل الشاشات» (`tokens.dart:76-82`: `concrete/steel/cement/sand/gravel/bricks`) — دي فكرة كويسة وتستحق تنتقل عندنا كأسماء، بقيم من بالِتنا.
