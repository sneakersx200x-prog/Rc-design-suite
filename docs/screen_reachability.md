# Screen reachability

Every screen in the app, and how a reader reaches it from the home screen.

Two doors are on every sheet: the drawer (its button in the sheet's header) and the modules page (the first tab of the bottom bar, and the drawer's own header row). A module therefore has two paths; the table names the shorter one.

| الشاشة | الطريق من الرئيسية | الحالة |
|---|---|---|
| BeamsScreen (`beams`) | الدرج ← الموديولات ← Beams · أو الموديولات ← الكارت | ✅ |
| SlabScreen (`slabs`) | الدرج ← الموديولات ← Slabs · أو الموديولات ← الكارت | ✅ |
| PunchingScreen (`punching`) | الدرج ← الموديولات ← Punching · أو الموديولات ← الكارت | ✅ |
| ColumnScreen (`columns`) | الدرج ← الموديولات ← Columns · أو الموديولات ← الكارت | ✅ |
| WallsScreen (`walls`) | الدرج ← الموديولات ← Walls · أو الموديولات ← الكارت | ✅ |
| FootingScreen (`footings`) | الدرج ← الموديولات ← Footings · أو الموديولات ← الكارت | ✅ |
| PileCapScreen (`pile-cap`) | الدرج ← الموديولات ← Pile cap · أو الموديولات ← الكارت | ✅ |
| CombinedFootingScreen (`combined-footing`) | الدرج ← الموديولات ← Combined footing · أو الموديولات ← الكارت | ✅ |
| StairsScreen (`stairs`) | الدرج ← الموديولات ← Stairs · أو الموديولات ← الكارت | ✅ |
| RibbedScreen (`ribbed`) | الدرج ← الموديولات ← Hollow block · أو الموديولات ← الكارت | ✅ |
| PortalFrameScreen (`rigid-frame`) | الدرج ← الموديولات ← Rigid frame · أو الموديولات ← الكارت | ✅ |
| InputsScreen (`inputs`) | الدرج ← المدخلات ← Inputs · أو الموديولات ← الكارت | ✅ |
| LoadsScreen (`loads`) | الدرج ← المدخلات ← Loads · أو الموديولات ← الكارت | ✅ |
| WindScreen (`wind`) | الدرج ← المدخلات ← Wind · أو الموديولات ← الكارت | ✅ |
| SeismicScreen (`seismic`) | الدرج ← المدخلات ← Seismic · أو الموديولات ← الكارت | ✅ |
| BuildingScreen (`building`) | الدرج ← المدخلات ← The building · أو الموديولات ← الكارت | ✅ |
| PlanScreen (`plan`) | الدرج ← المدخلات ← Plan · أو الموديولات ← الكارت | ✅ |
| LayoutScreen (`layout`) | الدرج ← المدخلات ← Layout · أو الموديولات ← الكارت | ✅ |
| LevelsScreen (`levels`) | الدرج ← المدخلات ← Levels · أو الموديولات ← الكارت | ✅ |
| LoadChainScreen (`load-chain`) | الدرج ← المدخلات ← Load chain · أو الموديولات ← الكارت | ✅ |
| AnalysisScreen (`analysis`) | الدرج ← الأدوات ← Analysis · أو الموديولات ← الكارت | ✅ |
| FrameLoadsScreen (`frame-loads`) | الدرج ← الأدوات ← Frame loads · أو الموديولات ← الكارت | ✅ |
| FrameActionsScreen (`straining-actions`) | الدرج ← الأدوات ← Straining actions · أو الموديولات ← الكارت | ✅ |
| InfluenceScreen (`influence`) | الدرج ← الأدوات ← Influence lines · أو الموديولات ← الكارت | ✅ |
| ChartsScreen (`charts`) | الدرج ← الأدوات ← Charts · أو الموديولات ← الكارت | ✅ |
| GeotechScreen (`geotech`) | الدرج ← الأدوات ← Geotech · أو الموديولات ← الكارت | ✅ |
| AggregateScreen (`aggregate`) | الدرج ← الأدوات ← Aggregate · أو الموديولات ← الكارت | ✅ |
| ScheduleScreen (`schedules`) | الدرج ← الأدوات ← Schedules · أو الموديولات ← الكارت | ✅ |
| BarSchedulesScreen (`bar-schedules`) | الدرج ← الأدوات ← Bar schedules · أو الموديولات ← الكارت | ✅ |
| ReportsScreen (`reports`) | الدرج ← الأدوات ← Reports · أو الموديولات ← الكارت | ✅ |
| ToolsScreen (`tools`) | الدرج ← الأدوات ← Tools · أو الموديولات ← الكارت | ✅ |
| ProjectsScreen (`projects`) | الدرج ← الأدوات ← Projects · أو الموديولات ← الكارت | ✅ |
| SettingsScreen (`settings`) | الدرج ← الأدوات ← Settings · أو الموديولات ← الكارت | ✅ |
| AboutScreen (`about`) | الدرج ← الأدوات ← About · أو الموديولات ← الكارت | ✅ |
| BeamLineScreen | من قايمة الكمرات أو من المسقط: اختار كمرة — من: beams, plan | ✅ جوّه موديول |
| PanelScreen | من شاشة البلاطات: افتح بلاطة — من: slabs | ✅ جوّه موديول |
| GuideStepsScreen | زرار الدليل في هيدر الشاشة — من: beams, columns, footings, pile-cap | ✅ جوّه موديول |
| UsageGuideScreen | صف/زرار الدليل في الشاشة — من: combined-footing, influence, loads, rigid-frame, stairs | ✅ جوّه موديول |
| PlanEditorScreen | من شاشة المسقط: محرر المسقط — من: plan | ✅ جوّه موديول |
| NewProjectScreen | من المشاريع: مشروع جديد — من: projects | ✅ جوّه موديول |
| ForceLineScreen | من شاشة الأدوات — من: tools | ✅ جوّه موديول |
| FreeLineScreen | من شاشة الأدوات — من: tools | ✅ جوّه موديول |
| WallGuideScreen | من شاشة الحوائط: دليل الحوائط — من: walls | ✅ جوّه موديول |
| StartScreen | بداية التطبيق | ✅ جذر |
| DashboardScreen | الشاشة الرئيسية نفسها | ✅ جذر |
| ModulesPage | الشريط السفلي ← الموديولات، أو هيدر الدرج | ✅ جذر |
| ReportPage | مش شاشة: صفحة A4 للطبع | — |

## الحارس

`test/screen_reachability_test.dart`: أي كلاس جديد باسم `…Screen`/`…Page` في `lib` لازم يكون صف في `kNavCatalogue`، أو معرَّف في `kOpenedFrom` بمصدر موجود، أو في `kRoots`، أو مذكور في `kNotAScreen` بسبب. غير كده التست يفشل ويطبع أسماء الشاشات اليتيمة.
