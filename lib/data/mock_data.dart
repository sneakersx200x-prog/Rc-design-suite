import 'models.dart';

/// Sample project. Every number below is copied from the Excel workbook
/// ("RC Design Suite - Professional Edition", sheets Home / BOQ / Warnings),
/// project "Sample residential building", dated 2026-11-06.
/// Replace with live calculation results when the engine is wired in.
class Sample {
  Sample._();

  static const String projectEn = 'Sample residential building';
  static const String projectAr = 'مبنى سكني نموذجي';
  static const String designerEn = 'Eng. Abdelrahman Mamdouh Khalaf';
  static const String designerAr = 'م. عبدالرحمن ممدوح خلف';
  static const String date = '2026-11-06';

  // Building
  static const int floors = 5;
  static const int maxFloors = 6;
  static const double planW = 15.0; // m
  static const double planD = 12.0; // m
  static const double planArea = 180.0; // m2
  static const List<double> baysX = <double>[5, 5, 5];
  static const List<double> baysY = <double>[6, 6];
  static const int columnsPerFloor = 12;
  static const int columnGroups = 2;
  static const int footingCount = 12;
  static const double builtArea = 900.0; // m2, all floors
  static const List<double> levels = <double>[0, 3.5, 6.5, 9.5, 12.5, 15.5];
  static const int slabMm = 140;
  static const int beamMm = 700;
  static const int columnMm = 500;

  /// Cumulative grid-line positions in metres: [0, 5, 10, 15] and [0, 6, 12].
  static List<double> get gridX => _cumulative(baysX);
  static List<double> get gridY => _cumulative(baysY);

  static List<double> _cumulative(List<double> bays) {
    final List<double> out = <double>[0.0];
    double acc = 0.0;
    for (final double b in bays) {
      acc += b;
      out.add(acc);
    }
    return out;
  }

  // Main quantities (BOQ)
  static const double concreteM3 = 275.00959;
  static const double steelT = 25.6191854069194;
  static const double cementBags = 4186.85921307672; // 50 kg bags
  static const double cementT = 209.342960653836;
  static const double sandM3 = 356.738988001774;
  static const double gravelM3 = 249.937020518914;
  static const double bricks = 86415.976331361;

  // Indicators
  static const double concretePerM2 = 0.366521944421695;
  static const double steelPerM3 = 71.9116195736111;
  static const double steelPerM2 = 26.3571866326331;
  static const double mixCement = 417.094455852156; // kg/m3
  static const double waterCement = 0.47;

  // Status
  static const int reviewCount = 4;
  static const int numericFailures = 0;
  static const String qa = '376 / 376';

  // ---- compositions (all real) -------------------------------------------

  static const List<Slice> concreteByElement = <Slice>[
    Slice('Slabs', 'البلاطات', 126.0),
    Slice('Beams', 'الكمرات', 53.2875),
    Slice('Columns', 'الأعمدة', 36.7075),
    Slice('Footings', 'القواعد', 52.78959),
    Slice('Tie beams', 'كمرات الربط', 6.225),
  ];

  /// Reinforcing steel after waste, tonnes, by bar diameter.
  static const List<Slice> steelByDiameter = <Slice>[
    Slice('Φ8', 'Φ8', 3.20921),
    Slice('Φ10', 'Φ10', 9.34107),
    Slice('Φ12', 'Φ12', 0.98950),
    Slice('Φ16', 'Φ16', 9.39040),
    Slice('Φ20', 'Φ20', 2.68900),
  ];

  /// Cement tonnes by use.
  static const List<Slice> cementByUse = <Slice>[
    Slice('Concrete', 'الخرسانة', 144.73185),
    Slice('Masonry', 'المباني', 18.86179),
    Slice('Plaster', 'المحارة', 35.66806),
    Slice('Floors', 'الأرضيات', 10.08126),
  ];

  static const List<Slice> sandByUse = <Slice>[
    Slice('Concrete', 'الخرسانة', 143.61301),
    Slice('Mortars', 'المونة', 159.12598),
    Slice('Fill', 'الردم', 54.0),
  ];

  static const List<Slice> bricksSplit = <Slice>[
    Slice('External', 'خارجي', 68298.8166),
    Slice('Internal', 'قواطيع', 18117.1598),
  ];

  /// Aggregates in concrete: gravel vs sand-in-concrete (m3).
  static const List<Slice> aggregates = <Slice>[
    Slice('Gravel', 'الزلط', 249.93702),
    Slice('Sand in concrete', 'رمل الخرسانة', 143.61301),
  ];

  // ---- design checks (Warnings sheet) ------------------------------------

  static const List<CheckRow> checks = <CheckRow>[
    CheckRow(
      en: 'Floors vs allowed',
      ar: 'عدد الأدوار مقابل المسموح',
      value: '5',
      limit: '≤ 6',
      ratio: 0.833,
      status: CheckStatus.ok,
    ),
    CheckRow(
      en: 'Slab thickness',
      ar: 'سمك البلاطة',
      value: '140 mm',
      limit: '≥ 134.7',
      ratio: 0.962,
      status: CheckStatus.ok,
    ),
    CheckRow(
      en: 'Deepest beam',
      ar: 'أكبر عمق كمرة',
      value: '700 mm',
      limit: '≤ 900',
      ratio: 0.778,
      status: CheckStatus.ok,
    ),
    CheckRow(
      en: 'Footings / plan area',
      ar: 'مساحة القواعد ÷ المسقط',
      value: '0.411',
      limit: '≤ 0.50',
      ratio: 0.822,
      status: CheckStatus.ok,
    ),
    CheckRow(
      en: 'Cement in mix',
      ar: 'الأسمنت في الخلطة',
      value: '417 kg/m³',
      limit: '≤ 450',
      ratio: 0.927,
      status: CheckStatus.review,
      noteEn: 'Indicative mix, not approved',
      noteAr: 'خلطة استرشادية غير معتمدة',
    ),
    CheckRow(
      en: 'Slab flexure / shear',
      ar: 'انحناء وقص البلاطات',
      value: '0 fails',
      limit: 'open',
      status: CheckStatus.review,
      noteEn: 'Review not complete',
      noteAr: 'المراجعة غير مكتملة',
    ),
    CheckRow(
      en: 'Beam warnings',
      ar: 'تحذيرات الكمرات',
      value: '17 cases',
      limit: '0 fails',
      status: CheckStatus.review,
      noteEn: 'Cases to review',
      noteAr: 'حالات تحتاج مراجعة',
    ),
    CheckRow(
      en: 'Column warnings',
      ar: 'تحذيرات الأعمدة',
      value: '24 cases',
      limit: '0 fails',
      status: CheckStatus.review,
      noteEn: 'Cases to review',
      noteAr: 'حالات تحتاج مراجعة',
    ),
  ];

  // ---- indicators (BOQ section 6) ----------------------------------------

  static const List<Indicator> indicators = <Indicator>[
    Indicator(
      en: 'Concrete per m²',
      ar: 'خرسانة / م²',
      value: concretePerM2,
      unit: 'm³/m²',
      scaleMin: 0.0,
      scaleMax: 0.5,
      typicalMin: 0.20,
      typicalMax: 0.35,
      status: CheckStatus.info,
      decimals: 3,
    ),
    Indicator(
      en: 'Steel per m³ concrete',
      ar: 'حديد / م³ خرسانة',
      value: steelPerM3,
      unit: 'kg/m³',
      scaleMin: 0,
      scaleMax: 200,
      typicalMin: 80,
      typicalMax: 150,
      status: CheckStatus.info,
    ),
    Indicator(
      en: 'Steel per m²',
      ar: 'حديد / م²',
      value: steelPerM2,
      unit: 'kg/m²',
      scaleMin: 0,
      scaleMax: 60,
      typicalMin: 20,
      typicalMax: 45,
      status: CheckStatus.ok,
    ),
  ];
}
