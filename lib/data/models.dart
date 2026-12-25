import 'package:flutter/widgets.dart';

enum PlanLayer { grid, slabs, beams, columns, dims }

enum DonutMode { concrete, steel, cement }

enum CheckStatus { ok, review, info, fail }

/// One labelled share of a composition (e.g. "Slabs 126.0 m3").
class Slice {
  const Slice(this.en, this.ar, this.value);

  final String en;
  final String ar;
  final double value;

  String label(bool isAr) => isAr ? ar : en;
}

class NavItem {
  const NavItem(this.id, this.icon, this.en, this.ar);

  final String id;
  final IconData icon;
  final String en;
  final String ar;

  String label(bool isAr) => isAr ? ar : en;
}

class NavGroup {
  const NavGroup(this.en, this.ar, this.items);

  final String en;
  final String ar;
  final List<NavItem> items;

  String label(bool isAr) => isAr ? ar : en;
}

/// One row of the "Design checks" table.
class CheckRow {
  const CheckRow({
    required this.en,
    required this.ar,
    required this.value,
    required this.limit,
    required this.status,
    this.ratio,
    this.noteEn = '',
    this.noteAr = '',
  });

  final String en;
  final String ar;
  final String value;
  final String limit;

  /// demand / capacity in 0..1 (null = no bar).
  final double? ratio;
  final CheckStatus status;
  final String noteEn;
  final String noteAr;

  String label(bool isAr) => isAr ? ar : en;
  String note(bool isAr) => isAr ? noteAr : noteEn;
}

/// One range-bar indicator (value against the usual range).
class Indicator {
  const Indicator({
    required this.en,
    required this.ar,
    required this.value,
    required this.unit,
    required this.scaleMin,
    required this.scaleMax,
    required this.typicalMin,
    required this.typicalMax,
    required this.status,
    this.decimals = 1,
  });

  final String en;
  final String ar;
  final double value;
  final String unit;
  final double scaleMin;
  final double scaleMax;
  final double typicalMin;
  final double typicalMax;
  final CheckStatus status;
  final int decimals;

  String label(bool isAr) => isAr ? ar : en;
}

/// Number formatting without the intl package: 4186.86 -> "4,187".
String fmtNum(double v, [int decimals = 0]) {
  final String s = v.toStringAsFixed(decimals);
  final List<String> parts = s.split('.');
  String intPart = parts[0];
  final bool neg = intPart.startsWith('-');
  if (neg) intPart = intPart.substring(1);
  final StringBuffer b = StringBuffer();
  for (int i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) b.write(',');
    b.write(intPart[i]);
  }
  final String res = (neg ? '-' : '') + b.toString();
  return parts.length > 1 ? '$res.${parts[1]}' : res;
}
