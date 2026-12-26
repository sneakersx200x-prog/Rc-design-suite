// What stiffness the frame was solved on, in words the report, the card and
// the drawings can all print.
//
// No Flutter import, so every surface reads the same sentence. The numbers come
// from the project's own ColumnsConfig: a project may declare its own stiffness
// and the clause's numbers are only the default, so a sentence that printed
// 0.70 for a building solved on 0.60 would be describing a different analysis.
//
// Digits are Western in both languages on purpose: his workbook, his reports
// and his drawings write 0.70, and a screen that writes ٠.٧٠ beside a drawing
// labelled 550 makes him convert in his head.

/// The report's sentence: what the joint moments on the sheet were solved on,
/// and why the number is on the page at all.
String stiffnessReportLine(
  double columnFactor,
  double beamFactor, {
  bool arabic = false,
}) {
  final c = columnFactor.toStringAsFixed(2);
  final b = beamFactor.toStringAsFixed(2);
  if (arabic) {
    return 'العزوم على الورقة دي عزوم الإطار ثلاثي الأبعاد، محلولة على صلابة البند 8-7-1 من '
        'الكود المصري وليس على المقطع الكامل: أعمدة $c Ig، وكمرات $b Ig '
        'بمشاركة البلاطة، ومساحة محورية A_g. الإطار على المقطع غير المتشقق بيحط '
        'عزم مختلف عند كل وصلة، فالأرقام دي بتاعة الصلابة دي ومش بتاعة غيرها.';
  }
  return 'The joint moments on this sheet are the 3D frame\'s, solved on the ECP 201 '
      'cl 8-7-1 stiffness and not on the gross section: columns $c Ig, beams '
      '$b Ig with the slab\'s participation, axial area A_g. A frame on the '
      'uncracked section puts a different moment at every joint, so these '
      'numbers belong to this stiffness and to no other.';
}

/// The same fact for a project that declared its own stiffness. It must not be
/// described by the clause's defaults, and the difference has to be named:
/// it moves every joint moment on the sheet.
String stiffnessOwnReportLine(
  double columnFactor,
  double beamFactor, {
  required double clauseColumn,
  required double clauseBeam,
  bool arabic = false,
}) {
  final c = columnFactor.toStringAsFixed(2);
  final b = beamFactor.toStringAsFixed(2);
  final cc = clauseColumn.toStringAsFixed(2);
  final cb = clauseBeam.toStringAsFixed(2);
  if (arabic) {
    return 'المشروع ده بيعلن صلابة من عنده، مش صلابة البند: أعمدة $c Ig، '
        'وكمرات $b Ig. وأرقام البند 8-7-1 الافتراضية هي $cc و$cb، '
        'والفرق بيحرّك كل عزم وصلة على الورقة.';
  }
  return 'This project declares its own stiffness, not the clause\'s: columns '
      '$c Ig, beams $b Ig. ECP 201 cl 8-7-1\'s defaults are $cc and $cb, and '
      'the difference moves every joint moment on the sheet.';
}

/// The card's line: one row, under the moments it describes.
String stiffnessCardLine(
  double columnFactor,
  double beamFactor, {
  bool arabic = false,
}) {
  final c = columnFactor.toStringAsFixed(2);
  final b = beamFactor.toStringAsFixed(2);
  if (arabic) {
    return 'العزوم محلولة على صلابة 8-7-1 · أعمدة $c Ig · كمرات $b Ig · '
        'المساحة المحورية = الكلية';
  }
  return 'Moments solved on 8-7-1 stiffness · columns $c Ig · beams $b Ig · '
      'A_eff = A_g';
}

/// Which of the two report sentences this project gets.
String stiffnessLineFor(
  double columnFactor,
  double beamFactor, {
  required double clauseColumn,
  required double clauseBeam,
  bool arabic = false,
}) {
  final own =
      (columnFactor - clauseColumn).abs() > 1e-9 ||
      (beamFactor - clauseBeam).abs() > 1e-9;
  return own
      ? stiffnessOwnReportLine(
          columnFactor,
          beamFactor,
          clauseColumn: clauseColumn,
          clauseBeam: clauseBeam,
          arabic: arabic,
        )
      : stiffnessReportLine(columnFactor, beamFactor, arabic: arabic);
}
