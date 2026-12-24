import 'dimension.dart';
import 'quantity.dart';

/// A named display unit: a factor to SI and a symbol.
class Unit {
  final String symbol;
  final double toSi;
  final Dimension dimension;
  const Unit(this.symbol, this.toSi, this.dimension);

  Quantity of(double value) => Quantity(value * toSi, dimension);
  double from(Quantity q) {
    if (q.dimension != dimension) {
      throw ArgumentError('cannot express ${q.dimension} in $symbol');
    }
    return q.si / toSi;
  }
}

/// Units used across the workbook. Everything is SI internally: N, mm, MPa, m.
class Units {
  static const Unit metre = Unit('m', 1.0, Dimension.length);
  static const Unit millimetre = Unit('mm', 1e-3, Dimension.length);
  static const Unit newton = Unit('N', 1.0, Dimension.force);
  static const Unit kilonewton = Unit('kN', 1e3, Dimension.force);
  static const Unit megaNewton = Unit('MN', 1e6, Dimension.force);
  static const Unit pascal = Unit('Pa', 1.0, Dimension.stress);
  static const Unit kilopascal = Unit('kPa', 1e3, Dimension.stress);
  static const Unit megapascal = Unit('MPa', 1e6, Dimension.stress);
  static const Unit newtonMillimetre = Unit('N·mm', 1.0, Dimension.moment);
  static const Unit kilonewtonMetre = Unit('kN·m', 1e3, Dimension.moment);
  static const Unit squareMillimetre = Unit('mm²', 1e-6, Dimension.area);
  static const Unit kilogram = Unit('kg', 1.0, Dimension.mass);
  static const Unit second = Unit('s', 1.0, Dimension.time);
  static const Unit radian = Unit('rad', 1.0, Dimension.none);
  static const Unit millimetreFourth = Unit(
    'mm⁴',
    1e-12,
    Dimension.secondMomentOfArea,
  );

  /// All units known to the converter, for round-trip tests and UI lists.
  static const List<Unit> all = [
    metre,
    millimetre,
    newton,
    kilonewton,
    megaNewton,
    pascal,
    kilopascal,
    megapascal,
    newtonMillimetre,
    kilonewtonMetre,
    squareMillimetre,
    kilogram,
    second,
    radian,
    millimetreFourth,
  ];

  static Unit bySymbol(String symbol) => all.firstWhere(
    (u) => u.symbol == symbol,
    orElse: () => throw ArgumentError.value(symbol, 'symbol', 'unknown unit'),
  );
}
