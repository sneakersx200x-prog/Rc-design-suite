import 'cover_inputs.dart';
import 'l10n.dart';

// The cover sentences in the chosen language. They live here rather than on
// CoverInputs because that file is the engine and stays free of the app's
// language state; the numbers are the engine's own and only the words change.

/// The one-line verdict per element: his value, the requirement, and which
/// route closes it, if any.
String coverVerdictLine(CoverInputs covers, CoverField f) {
  String cite() => f.tableName.isEmpty
      ? arName(f.table)
      : '${arName(f.table)}, ${arName(f.tableName)}';
  final label = tr(f.label);
  final got = f.mm.toStringAsFixed(0);
  if (covers.prestressed) {
    return trf(
      '{0}: prestressed member. The reinforced rows do not apply: its fire rows are the lower block '
      'of {1} and {2}, neither of which is transcribed, so no fire verdict is claimed',
      [label, arName('جدول 2-25'), arName('جدول 2-7')],
    );
  }
  if (!f.fireValueTranscribed && f.key != 'footing') {
    return trf(
      '{0} {1} mm: no fire row is transcribed at {2} h, so no fire verdict is claimed ({3})',
      [label, got, covers.fireHours.toString(), cite()],
    );
  }
  if (!f.fireApplies) {
    return trf(
      '{0} {1} mm: no fire requirement applies, and no fire verdict is claimed',
      [label, got],
    );
  }
  final req = f.fireMinimumMm.toStringAsFixed(0);
  if (f.meetsOnPlainCover) {
    return trf(
      '{0} {1} mm meets the {2} mm required at 2 h on plain cover ({3})',
      [label, got, req, cite()],
    );
  }
  if (f.meetsWithPlaster) {
    return trf(
      '{0} {1} mm is below the {2} mm required at 2 h, and closes only through plaster: {3} mm of '
      '{4} adds {5} mm, so {6} mm equivalent against {2} mm ({7})',
      [
        label,
        got,
        req,
        f.plasterMm.toStringAsFixed(0),
        tr(f.plasterType.label),
        f.plasterEquivalentMm.toStringAsFixed(1),
        f.effectiveCoverMm.toStringAsFixed(1),
        cite(),
      ],
    );
  }
  return trf(
    '{0} {1} mm is below the {2} mm required at 2 h, and plaster does not close it: {3} mm '
    'equivalent against {2} mm ({4})',
    [label, got, req, f.effectiveCoverMm.toStringAsFixed(1), cite()],
  );
}

/// The durability requirement beside the fire one: the cover has to meet the
/// greater of the two.
String coverDurabilityLine(CoverInputs covers, CoverField f) {
  if (!f.durabilitySet) {
    return trf(
      '{0} durability: not set. {1} to {2} print {3} {4}. Until the value is read off the table no '
      'durability verdict is claimed',
      [
        tr(f.label),
        arName('جدول 2-21'),
        arName('2-23'),
        tr(covers.exposure.label),
        sym(covers.exposure.printedRange),
      ],
    );
  }
  final fire = f.fireApplies ? f.fireMinimumMm : 0.0;
  return trf(
    '{0} durability {1} mm ({2}, {3} to {4}: {5}) against fire {6} mm, so {7} governs at {8} mm',
    [
      tr(f.label),
      f.durabilityMinimumMm.toStringAsFixed(0),
      tr(covers.exposure.label),
      arName('جدول 2-21'),
      arName('2-23'),
      sym(covers.exposure.printedRange),
      fire.toStringAsFixed(0),
      tr(f.durabilityGoverns ? 'durability' : 'fire'),
      f.governingCoverMm.toStringAsFixed(0),
    ],
  );
}
