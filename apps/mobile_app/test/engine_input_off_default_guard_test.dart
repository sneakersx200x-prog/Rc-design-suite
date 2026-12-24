import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// This is a reviewed inventory of engine-facing input contracts. The source
// scan below discovers every default-bearing Input/Inputs/Config class in the
// engine files and fails if the inventory drifts. Defaults come from those
// constructors; witnesses are only typed constructor calls or the few
// explicitly inventoried input-copy methods in test/.
const _inventory = <String, List<String>>{
  'lib/aggregate_engine.dart': ['AggregateInputs'],
  'lib/beam_design.dart': ['BeamDesignInputs'],
  'lib/column_engine.dart': ['ColumnsConfig'],
  'lib/combined_footing_engine.dart': ['CombinedFootingInput'],
  'lib/cover_inputs.dart': ['CoverInputs'],
  'lib/footing_engine.dart': ['FootingsConfig', 'FootingInput'],
  'lib/geotech_engine.dart': ['FoundationInputs', 'PileInputs'],
  'lib/layout_engine.dart': ['SiteInput'],
  'lib/levels.dart': ['LevelsInput'],
  'lib/loads_engine.dart': ['LoadsInputs'],
  'lib/pile_cap_engine.dart': ['PileCapInput'],
  'lib/portal_frame_engine.dart': ['PortalFrameInput'],
  'lib/punching_engine.dart': ['PunchConfig', 'PunchInput'],
  'lib/seismic_engine.dart': ['SeismicInput'],
  'lib/slab_engine.dart': ['SlabInputs'],
  'lib/stair_engine.dart': ['StairInput'],
  'lib/stair_space.dart': ['StairSpaceInput'],
  'lib/torsion_engine.dart': ['TorsionInputs'],
  'lib/wall_engine.dart': ['WallInput'],
  'lib/walls_engine.dart': ['WallInput'],
  'lib/wind_engine.dart': ['WindInputs'],
  'lib/wind_special.dart': ['WindChimneyInputs', 'WindTowerInputs'],
};

const _inputMethods = <String, List<String>>{
  'lib/cover_inputs.dart:CoverInputs': ['withGeometry'],
  'lib/combined_footing_engine.dart:CombinedFootingInput': ['copyWith'],
};

// Separate from the coverage scan: these are known screen-to-engine default
// collisions. The value is checked against the constructor default, while the
// source path records where the screen-side value comes from. This list is
// deliberately reviewable rather than guessed from unrelated equal literals.
const _screenDefaultPairs =
    <String, ({String source, String evidence, String value})>{
  'lib/footing_engine.dart:FootingsConfig.minThicknessMm': (
    source: 'lib/footings_project.dart',
    evidence: 'this.config = const FootingsConfig()',
    value: '400',
  ),
  'lib/combined_footing_engine.dart:CombinedFootingInput.minThicknessMm': (
    source: 'lib/combined_footing_project.dart',
    evidence: 'input = input ?? const CombinedFootingInput()',
    value: '300',
  ),
  'lib/combined_footing_engine.dart:CombinedFootingInput.qAllKnm2': (
    source: 'lib/combined_footing_project.dart',
    evidence: 'input = input ?? const CombinedFootingInput()',
    value: '200',
  ),
  'lib/cover_inputs.dart:CoverInputs.aggregateSizeMm': (
    source: 'lib/app_state.dart',
    evidence: "aggregateSizeMm: a.number('cover', 'aggregateSize', 20)",
    value: '20',
  ),
};

class _InputField {
  const _InputField(this.source, this.type, this.name, this.defaultValue);
  final String source;
  final String type;
  final String name;
  final String defaultValue;
  String get key => '$source:$type.$name';
}

class _Witness {
  const _Witness(this.file, this.value);
  final String file;
  final String value;
}

String _readConstructorBody(String source, String type) {
  final classStart = RegExp('\\bclass\\s+${RegExp.escape(type)}\\s*\\{')
      .firstMatch(source);
  if (classStart == null) return '';
  final marker = RegExp(
    '^\\s*(?:const\\s+)?${RegExp.escape(type)}\\s*\\(\\s*\\{',
    multiLine: true,
  );
  final match = marker.firstMatch(source.substring(classStart.end));
  if (match == null) return '';
  final open = source.indexOf('{', classStart.end + match.start);
  if (open < 0) return '';
  final close = _matching(source, open, '{', '}');
  return close < 0 ? '' : source.substring(open + 1, close);
}

String _withoutComments(String source) {
  final out = StringBuffer();
  var i = 0;
  var quote = '';
  var escaped = false;
  while (i < source.length) {
    final c = source[i];
    if (quote.isNotEmpty) {
      out.write(c);
      if (escaped) {
        escaped = false;
      } else if (c == '\\') {
        escaped = true;
      } else if (c == quote) {
        quote = '';
      }
      i++;
    } else if (c == "'" || c == '"') {
      quote = c;
      out.write(c);
      i++;
    } else if (c == '/' && i + 1 < source.length && source[i + 1] == '/') {
      while (i < source.length && source[i] != '\n') {
        out.write(' ');
        i++;
      }
    } else if (c == '/' && i + 1 < source.length && source[i + 1] == '*') {
      out.write('  ');
      i += 2;
      while (i + 1 < source.length && !(source[i] == '*' && source[i + 1] == '/')) {
        out.write(source[i] == '\n' ? '\n' : ' ');
        i++;
      }
      if (i + 1 < source.length) {
        out.write('  ');
        i += 2;
      }
    } else {
      out.write(c);
      i++;
    }
  }
  return out.toString();
}

int _matching(String text, int start, String left, String right) {
  var depth = 0;
  var quote = '';
  var escaped = false;
  for (var i = start; i < text.length; i++) {
    final c = text[i];
    if (quote.isNotEmpty) {
      if (escaped) {
        escaped = false;
      } else if (c == '\\') {
        escaped = true;
      } else if (c == quote) {
        quote = '';
      }
      continue;
    }
    if (c == "'" || c == '"') {
      quote = c;
    } else if (c == left) {
      depth++;
    } else if (c == right && --depth == 0) {
      return i;
    }
  }
  return -1;
}

List<String> _splitTopLevel(String text) {
  final out = <String>[];
  var start = 0;
  var parens = 0, braces = 0, brackets = 0;
  var quote = '';
  var escaped = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quote.isNotEmpty) {
      if (escaped) {
        escaped = false;
      } else if (c == '\\') {
        escaped = true;
      } else if (c == quote) {
        quote = '';
      }
      continue;
    }
    if (c == "'" || c == '"') {
      quote = c;
    } else if (c == '(') {
      parens++;
    } else if (c == ')') {
      parens--;
    } else if (c == '{') {
      braces++;
    } else if (c == '}') {
      braces--;
    } else if (c == '[') {
      brackets++;
    } else if (c == ']') {
      brackets--;
    } else if (c == ',' && parens == 0 && braces == 0 && brackets == 0) {
      out.add(text.substring(start, i).trim());
      start = i + 1;
    }
  }
  final last = text.substring(start).trim();
  if (last.isNotEmpty) out.add(last);
  return out;
}

Map<String, String> _namedParameters(String body) {
  final result = <String, String>{};
  for (final item in _splitTopLevel(body)) {
    final m = RegExp(
      r'^\s*(?:required\s+)?(?:this\.)?(\w+)\s*(?:=|:)\s*(.+)$',
      dotAll: true,
    ).firstMatch(item);
    if (m != null) result[m.group(1)!] = m.group(2)!.trim();
  }
  return result;
}

Map<String, String> _defaults(String source, String type) {
  final body = _readConstructorBody(source, type);
  final result = _namedParameters(body);
  for (final item in _splitTopLevel(body)) {
    final bare = RegExp(r'^\s*(required\s+)?this\.(\w+)\s*$').firstMatch(item);
    if (bare != null && bare.group(1) == null) {
      result.putIfAbsent(bare.group(2)!, () => 'null');
    }
  }
  return result;
}

String _canonical(String value) {
  final v = value.trim().replaceFirst(RegExp(r'^const\s+'), '');
  final number = double.tryParse(v);
  if (number != null) return 'number:${number.toString()}';
  if (v == 'true' || v == 'false' || v == 'null') return v;
  if (v.length >= 2 && (v[0] == "'" || v[0] == '"') && v[v.length - 1] == v[0]) {
    return 'string:${v.substring(1, v.length - 1)}';
  }
  return v.replaceAll(RegExp(r'\s+'), '');
}

bool _literalEnough(String value) {
  final v = value.trim().replaceFirst(RegExp(r'^const\s+'), '');
  return double.tryParse(v) != null ||
      v == 'true' || v == 'false' || v == 'null' ||
      (v.length >= 2 && (v[0] == "'" || v[0] == '"') && v[v.length - 1] == v[0]) ||
      RegExp(r'^[A-Za-z_]\w*\.[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*$').hasMatch(v) ||
      (v.startsWith('[') && v.endsWith(']')) ||
      (v.startsWith('{') && v.endsWith('}'));
}

List<bool> _codePositions(String source) {
  final result = List<bool>.filled(source.length, true);
  var quote = '';
  var escaped = false;
  for (var i = 0; i < source.length; i++) {
    final c = source[i];
    if (quote.isNotEmpty) {
      result[i] = false;
      if (escaped) {
        escaped = false;
      } else if (c == '\\') {
        escaped = true;
      } else if (c == quote) {
        quote = '';
      }
    } else if (c == "'" || c == '"') {
      quote = c;
      result[i] = false;
    }
  }
  return result;
}

Iterable<_Witness> _constructorWitnesses(
  String source,
  String type,
  String file,
  String prefix,
) sync* {
  final code = _withoutComments(source);
  final positions = _codePositions(code);
  final qualifier = prefix.isEmpty ? '' : '${RegExp.escape(prefix)}\\.';
  final call = RegExp('\\b$qualifier${RegExp.escape(type)}\\s*\\(');
  for (final m in call.allMatches(code)) {
    if (!positions[m.start]) continue;
    if (prefix.isEmpty && m.start > 0 && code[m.start - 1] == '.') continue;
    final open = code.indexOf('(', m.start);
    final close = _matching(code, open, '(', ')');
    if (close < 0) continue;
    for (final entry in _namedParameters(code.substring(open + 1, close)).entries) {
      if (_literalEnough(entry.value)) yield _Witness(file, entry.key + ':' + entry.value);
    }
  }
}

Iterable<_Witness> _methodWitnesses(
  String source,
  String type,
  String method,
  String file,
  String prefix,
) sync* {
  final code = _withoutComments(source);
  final positions = _codePositions(code);
  final qualifier = prefix.isEmpty ? '' : '${RegExp.escape(prefix)}\\.';
  final typeUse = RegExp('\\b$qualifier${RegExp.escape(type)}\\b')
      .allMatches(code)
      .any((m) => positions[m.start]);
  if (!typeUse) return;
  final call = RegExp('\\.${RegExp.escape(method)}\\s*\\(');
  for (final m in call.allMatches(code)) {
    if (!positions[m.start]) continue;
    final open = code.indexOf('(', m.start);
    final close = _matching(code, open, '(', ')');
    if (close < 0) continue;
    for (final entry in _namedParameters(code.substring(open + 1, close)).entries) {
      if (_literalEnough(entry.value)) yield _Witness(file, entry.key + ':' + entry.value);
    }
  }
}

String? _importAlias(String testSource, String sourcePath) {
  final name = sourcePath.substring('lib/'.length);
  for (final line in testSource.split('\n')) {
    if (!(line.contains('package:astruct/$name') ||
        line.contains('../lib/$name') ||
        line.contains('../../lib/$name'))) {
      continue;
    }
    return RegExp(r'\bas\s+(\w+)').firstMatch(line)?.group(1) ?? '';
  }
  return null;
}

void main() {
  test('every inventoried default is exercised off-default in a test', () {
    final fields = <_InputField>[];
    final witnesses = <String, List<_Witness>>{};
    final inventoryClasses = <String>{};

    for (final entry in _inventory.entries) {
      final file = File(entry.key);
      expect(file.existsSync(), isTrue, reason: 'inventory source ${entry.key}');
      final source = _withoutComments(file.readAsStringSync());
      for (final type in entry.value) {
        inventoryClasses.add('${entry.key}:$type');
        final defaults = _defaults(source, type);
        expect(defaults, isNotEmpty, reason: '$type constructor defaults found');
        for (final field in defaults.entries) {
          fields.add(_InputField(entry.key, type, field.key, field.value));
        }
      }
    }

    for (final entity in Directory('test').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = _withoutComments(entity.readAsStringSync());
      for (final entry in _inventory.entries) {
        final prefix = _importAlias(source, entry.key);
        if (prefix == null) continue;
        for (final type in entry.value) {
          final classKey = '${entry.key}:$type';
          for (final witness in _constructorWitnesses(
            source,
            type,
            entity.path,
            prefix,
          )) {
            final colon = witness.value.indexOf(':');
            final field = witness.value.substring(0, colon);
            final value = witness.value.substring(colon + 1);
            final key = '$classKey.$field';
            witnesses.putIfAbsent(key, () => []).add(_Witness(witness.file, value));
          }
          for (final method in _inputMethods[classKey] ?? const <String>[]) {
            for (final witness in _methodWitnesses(
              source,
              type,
              method,
              entity.path,
              prefix,
            )) {
              final colon = witness.value.indexOf(':');
              final field = witness.value.substring(0, colon);
              final value = witness.value.substring(colon + 1);
              final key = '$classKey.$field';
              witnesses.putIfAbsent(key, () => []).add(_Witness(witness.file, value));
            }
          }
        }
      }
    }

    final discovered = <String>{};
    final engineFiles = Directory('lib').listSync().whereType<File>().where(
      (f) => f.path.endsWith('_engine.dart') ||
          f.path.endsWith('beam_design.dart') ||
          f.path.endsWith('cover_inputs.dart') ||
          f.path.endsWith('levels.dart') ||
          f.path.endsWith('stair_space.dart') ||
          f.path.endsWith('wind_special.dart'),
    );
    for (final file in engineFiles) {
      final source = _withoutComments(file.readAsStringSync());
      for (final match in RegExp(
        r'\bclass\s+(\w+(?:Input|Inputs|Config))\s*\{',
      ).allMatches(source)) {
        final type = match.group(1)!;
        if (_defaults(source, type).isNotEmpty) {
          discovered.add('${file.path}:$type');
        }
      }
    }
    expect(
      inventoryClasses,
      unorderedEquals(discovered),
      reason: 'review the hand-kept engine input inventory when source types change',
    );

    final gaps = <String>[];
    for (final field in fields) {
      final offDefault = (witnesses[field.key] ?? const <_Witness>[]).where(
        (w) => _canonical(w.value) != _canonical(field.defaultValue),
      ).toList();
      if (offDefault.isEmpty) {
        gaps.add('${field.key}=${field.defaultValue}');
      }
    }

    final duplicates = <String>[];
    for (final pair in _screenDefaultPairs.entries) {
      final field = fields.where((f) => f.key == pair.key);
      expect(field, isNotEmpty, reason: 'screen mapping must name inventoried input');
      expect(
        File(pair.value.source).readAsStringSync(),
        contains(pair.value.evidence),
        reason: 'screen source evidence for ${pair.key}',
      );
      if (_canonical(field.first.defaultValue) == _canonical(pair.value.value)) {
        duplicates.add(
          '${pair.key}=${pair.value.value} supplied by ${pair.value.source}',
        );
      }
    }

    // ignore: avoid_print
    print('engine input inventory: ${fields.length} defaulted fields across ${inventoryClasses.length} input types');
    // ignore: avoid_print
    print('off-default coverage gaps (${gaps.length}): ${gaps.join('; ')}');
    // ignore: avoid_print
    print('screen/default collisions (${duplicates.length}): ${duplicates.join('; ')}');

    expect(gaps, isEmpty, reason: 'defaulted engine inputs need a typed test constructor with a non-default literal; gaps: ${gaps.join('; ')}');
  });
}
