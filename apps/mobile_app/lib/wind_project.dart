// The wind inputs the project holds.
//
// The page kept its inputs in the widget and nowhere else, so every number it
// showed died with the screen: a project could not print the wind sheet, the
// report set could not reach it, and closing the page threw away the site the
// engineer had picked. The seismic page stores one blob under one key and this
// is the same shape, for the same two reasons: the page reopens on what he left
// it with, and a design that only exists on the screen cannot leave the phone.
//
// A blob, not twenty keys: the input is one object, and a reader of the project
// file should see it as one. Nothing here computes; it encodes and decodes.

import 'dart:convert';

import 'wind_engine.dart';
import 'wind_tables.dart';
import 'wind_special.dart';

/// The module name in the project file.
const String kWindModule = 'wind';

/// The one key the input is stored under.
const String kWindInputKey = 'input';

T? _enumOf<T extends Enum>(List<T> values, Object? name) {
  if (name is! String) return null;
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

double? _d(Object? v) => v is num ? v.toDouble() : null;
bool _b(Object? v) => v is bool && v;

/// Everything the wind page holds: the ordinary building, and the one special
/// case it is showing beside it. The special case is not part of [WindInputs] -
/// it is a second question asked of the same q - so it is carried beside it
/// rather than folded into it.
class WindPage {
  const WindPage({
    this.inputs = const WindInputs(),
    this.caseName,
    this.fenceSupport,
    this.chimneyShape,
    this.chimneyState,
    this.vaultPosition,
    this.domeZone,
    this.canopyPosition,
    this.towerShape,
    this.frameShape,
    this.caseNumbers = const <String, double>{},
  });

  final WindInputs inputs;

  /// The special case as the page names it: the enum's own name, or null for
  /// the ordinary building alone.
  final String? caseName;

  final WindFenceSupport? fenceSupport;
  final WindChimneyShape? chimneyShape;
  final WindChimneyState? chimneyState;
  final WindVaultPosition? vaultPosition;
  final WindDomeZone? domeZone;
  final WindCanopyPosition? canopyPosition;
  final WindTowerShape? towerShape;
  final WindFrameShape? frameShape;

  /// The special case's own numbers, keyed the way the page keys them.
  final Map<String, double> caseNumbers;
}

/// The page as the project stores it.
String encodeWindPage(WindPage page) {
  final i = page.inputs;
  return jsonEncode({
    'route': i.route?.name,
    'site': i.site?.name,
    'terrain': i.terrain?.name,
    'exposure': i.exposure?.name,
    'height': i.heightM,
    'length': i.lengthM,
    'width': i.widthM,
    'direction': i.direction?.name,
    'kind': i.buildingKind?.name,
    'slope': i.roofSlopeDeg,
    'bays': i.roofBays?.name,
    'openings': i.openings?.name,
    'cs': i.csEntered,
    'material': i.material?.name,
    'separated': i.separatedStoreys,
    'lattice': i.latticeTower,
    'internalZ': i.internalHeightM,
    'case': page.caseName,
    'fenceSupport': page.fenceSupport?.name,
    'chimneyShape': page.chimneyShape?.name,
    'chimneyState': page.chimneyState?.name,
    'vaultPosition': page.vaultPosition?.name,
    'domeZone': page.domeZone?.name,
    'canopyPosition': page.canopyPosition?.name,
    'towerShape': page.towerShape?.name,
    'frameShape': page.frameShape?.name,
    'caseNumbers': page.caseNumbers,
  });
}

/// The page back, or null when the project holds none. Null is not an empty
/// page: a project that has never opened the wind page has no wind design, and
/// the page opens on its refusals rather than on a set of zeroes.
WindPage? decodeWindPage(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  Map<String, dynamic> m;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    m = Map<String, dynamic>.from(decoded);
  } catch (_) {
    return null;
  }
  final numbers = <String, double>{};
  final rawNumbers = m['caseNumbers'];
  if (rawNumbers is Map) {
    for (final entry in rawNumbers.entries) {
      final v = _d(entry.value);
      if (v != null) numbers['${entry.key}'] = v;
    }
  }
  return WindPage(
    inputs: WindInputs(
      route: _enumOf(WindRoute.values, m['route']),
      site: _enumOf(WindSite.values, m['site']),
      terrain: _enumOf(WindTerrain.values, m['terrain']),
      exposure: _enumOf(WindExposure.values, m['exposure']),
      heightM: _d(m['height']),
      lengthM: _d(m['length']),
      widthM: _d(m['width']),
      direction: _enumOf(WindDirection.values, m['direction']),
      buildingKind: _enumOf(WindBuildingKind.values, m['kind']),
      roofSlopeDeg: _d(m['slope']),
      roofBays: _enumOf(WindRoofBays.values, m['bays']),
      openings: _enumOf(WindOpenings.values, m['openings']),
      csEntered: _d(m['cs']),
      material: _enumOf(WindStructureMaterial.values, m['material']),
      separatedStoreys: _b(m['separated']),
      latticeTower: _b(m['lattice']),
      internalHeightM: _d(m['internalZ']),
    ),
    caseName: m['case'] is String ? m['case'] as String : null,
    fenceSupport: _enumOf(WindFenceSupport.values, m['fenceSupport']),
    chimneyShape: _enumOf(WindChimneyShape.values, m['chimneyShape']),
    chimneyState: _enumOf(WindChimneyState.values, m['chimneyState']),
    vaultPosition: _enumOf(WindVaultPosition.values, m['vaultPosition']),
    domeZone: _enumOf(WindDomeZone.values, m['domeZone']),
    canopyPosition: _enumOf(WindCanopyPosition.values, m['canopyPosition']),
    towerShape: _enumOf(WindTowerShape.values, m['towerShape']),
    frameShape: _enumOf(WindFrameShape.values, m['frameShape']),
    caseNumbers: numbers,
  );
}
