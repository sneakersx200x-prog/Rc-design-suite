/// Base dimensions of the SI system plus angle (treated as dimensionless but
/// tracked so that a moment and a force cannot be added by accident).
enum BaseDimension {
  length,
  mass,
  time,
  temperature,
  current,
  amount,
  luminous,
  angle,
}

/// An exponent vector over [BaseDimension]. Immutable.
class Dimension {
  final Map<BaseDimension, int> _e;
  const Dimension._(this._e);

  static const Dimension none = Dimension._({});
  static const Dimension length = Dimension._({BaseDimension.length: 1});
  static const Dimension mass = Dimension._({BaseDimension.mass: 1});
  static const Dimension time = Dimension._({BaseDimension.time: 1});
  static const Dimension force = Dimension._({
    BaseDimension.mass: 1,
    BaseDimension.length: 1,
    BaseDimension.time: -2,
  });

  /// Stress and pressure: N/mm^2 == MPa.
  static const Dimension stress = Dimension._({
    BaseDimension.mass: 1,
    BaseDimension.length: -1,
    BaseDimension.time: -2,
  });
  static const Dimension area = Dimension._({BaseDimension.length: 2});
  static const Dimension volume = Dimension._({BaseDimension.length: 3});
  static const Dimension moment = Dimension._({
    BaseDimension.mass: 1,
    BaseDimension.length: 2,
    BaseDimension.time: -2,
  });
  static const Dimension secondMomentOfArea = Dimension._({
    BaseDimension.length: 4,
  });

  Dimension operator *(Dimension o) {
    final m = Map<BaseDimension, int>.from(_e);
    o._e.forEach((k, v) => m[k] = (m[k] ?? 0) + v);
    m.removeWhere((_, v) => v == 0);
    return Dimension._(m);
  }

  Dimension operator /(Dimension o) {
    final m = Map<BaseDimension, int>.from(_e);
    o._e.forEach((k, v) => m[k] = (m[k] ?? 0) - v);
    m.removeWhere((_, v) => v == 0);
    return Dimension._(m);
  }

  Dimension pow(int n) {
    final m = <BaseDimension, int>{};
    _e.forEach((k, v) => m[k] = v * n);
    m.removeWhere((_, v) => v == 0);
    return Dimension._(m);
  }

  bool get isDimensionless => _e.isEmpty;

  @override
  bool operator ==(Object other) => other is Dimension && _same(other);

  bool _same(Dimension o) {
    if (o._e.length != _e.length) return false;
    for (final k in _e.keys) {
      if (o._e[k] != _e[k]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hashAll(_e.entries.map((e) => '${e.key.name}^${e.value}'));

  @override
  String toString() {
    if (_e.isEmpty) return '1';
    final parts =
        _e.entries
            .map((e) => e.value == 1 ? e.key.name : '${e.key.name}^${e.value}')
            .toList()
          ..sort();
    return parts.join('.');
  }
}
