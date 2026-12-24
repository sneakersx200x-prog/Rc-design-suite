# الشاشة ٦: السلالم

**المحرك:** `e_stair_engine.dart`. **المدخل:** `StairInput` · **المخرج:** `StairResult`.
**الرسّام:** `StairPainter` (`painters.dart:643`) — **بياخد صفر حقول دلوقتي**، لازم ياخد اللي تحت.

## المدخلات — كلها في `StairInput`
| الحقل | النوع | مين بيملأه |
|---|---|---|
| `goingMm` · `riserMm` | `double` | المستخدم (النايمة والقائمة) |
| `goingsPerFlight` | `int` | المستخدم (عدد النايمات في القلبة) |
| `flightWidthM` | `double` | المستخدم (عرض القلبة) |
| `thicknessMm` | `double` | المستخدم — أو المحرك لما `thicknessMode == auto` |
| `thicknessMode` | `StairThicknessMode {auto, manual}` | المستخدم (سويتش) |
| `bearingMm` | `double` | المستخدم (طول الاستناد) |
| `centrelineMm` | `double` | المستخدم (مسافة المحور) |
| `restraint` | `StairRestraint` | المستخدم (قايمة) |
| `landingSupport` | `LandingSupport {notStated, beam, wall, slabOnly}` | المستخدم (قايمة) |
| `cantileverSupportMm` | `double?` | المستخدم — بيظهر بس لو `restraint` كابولي |
| `loading` | `StairLoading {static, dynamic}` | المستخدم |
| `finishesKnm2` · `liveKnm2` | `double` | المستخدم |
| `fy` · `barMm` · `coverMm` · `fcu` | `double` | المستخدم / إعدادات المشروع |
| `landingBeam` | `bool` | المستخدم (سويتش) |
| `type` | `StairType {waistSlab, sawTooth}` | المستخدم (قايمة) |

## المخرج — من `StairResult`
`thetaDeg` · `inclinedFactor` · `clearSpanM` · `branch` (`StairSpanBranch {lcPlusT, oneOhFiveLc, cap}`) · `spanM` · `minThicknessMm` · `thicknessMm` · `selfWeightKnm2` · `deadKnm2` · `factoredKnm2` · `momentDesignKnmPerM` · `effectiveDepthMm` · `asRequired` · `asMinPerMetreMm2` · `asProvided` · `spacingMm` · `topMesh` · `distribution` · `bottomAtSupports` · ولو `sawTooth`: `goingM` · `loadPerStepStripKnm` · `momentPerStepKnm` · `asPerStepMm2` · `barsPerStep`.

**`branch` بيتعرض باسمه** — المستخدم لازم يعرف البحر طلع بأنهي فرع من التلاتة.

## الرسم — مقطع في القلبة
1. **الشكل:** القلبة بخطوتها — قائمة ونايمة بنسبة `riser : going`، **والوش السفلي مائل** (سماكة `thicknessMm` مقاسة عمودي على الميل، مش رأسياً).
2. **الاستناد:** البلاطة أو الكمرة عند الطرفين حسب `landingSupport`، والكابولي لو `restraint` كابولي (بمسافة `cantileverSupportMm`).
3. **الحديد:** السفلي مائل مع الميل، العلوي عند الاستناد (`topMesh`)، التوزيع عرضياً في نداء. دواير ٤px `MColors.rebar`.
4. **الأبعاد:** `riser` و`going` على أول درجة بسهمين، `t` عمودي على الميل، `thetaDeg` كزاوية مع الرقم أفقي.
5. **نداء الدرجة:** لو `sawTooth`، نداء `barsPerStep` لكل درجة.

**ممنوع:** درجة بمقاس ثابت؛ الميل مرسوم بزاوية مخترعة بدل `thetaDeg`.

## تستات
1. عدد الدرجات المرسومة = `goingsPerFlight`.
2. زاوية الميل المرسومة = `thetaDeg` بفرق درجة واحدة.
3. `type == sawTooth` → الرسمة بتتغير وتظهر نداءات الدرجات.
4. `thicknessMode == auto` → `thicknessMm` جاي من المحرك والحقل مقفول للكتابة، والقيمة معروضة.
