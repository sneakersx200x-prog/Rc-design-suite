import 'dimension.dart';

/// A physical quantity held in SI base units.
///
/// Adding or comparing quantities of different dimension throws: a silent
/// mismatch is the class of error this type exists to prevent.
class Quantity implements Comparable<Quantity> {
  final double si;
  final Dimension dimension;

  const Quantity(this.si, this.dimension);

  factory Quantity.zero(Dimension d) => Quantity(0, d);

  Quantity operator +(Quantity o) {
    _requireSame(o);
    return Quantity(si + o.si, dimension);
  }

  Quantity operator -(Quantity o) {
    _requireSame(o);
    return Quantity(si - o.si, dimension);
  }

  Quantity operator -() => Quantity(-si, dimension);

  Quantity operator *(double k) => Quantity(si * k, dimension);

  Quantity operator /(double k) {
    if (k == 0) throw ArgumentError.value(k, 'k', 'division by zero');
    return Quantity(si / k, dimension);
  }

  Quantity multiply(Quantity o) => Quantity(si * o.si, dimension * o.dimension);

  Quantity divide(Quantity o) {
    if (o.si == 0) throw ArgumentError.value(o.si, 'o', 'division by zero');
    return Quantity(si / o.si, dimension / o.dimension);
  }

  bool isSameDimension(Quantity o) => dimension == o.dimension;

  void _requireSame(Quantity o) {
    if (dimension != o.dimension) {
      throw ArgumentError(
          'dimension mismatch: ${dimension} vs ${o.dimension}');
    }
  }

  bool equalsWithin(Quantity o, double toleranceSi) {
    _requireSame(o);
    return (si - o.si).abs() <= toleranceSi;
  }

  @override
  int compareTo(Quantity o) {
    _requireSame(o);
    return si.compareTo(o.si);
  }

  @override
  bool operator ==(Object other) =>
      other is Quantity && other.si == si && other.dimension == dimension;

  @override
  int get hashCode => Object.hash(si, dimension);

  @override
  String toString() => '$si [${dimension.toString()}]';
}
