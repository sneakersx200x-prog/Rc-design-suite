import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'tokens.dart';

/// The band an indicator's value falls in, as the deck's card draws it: a
/// value below the reference band, inside it, or above it.
///
/// The band is a fact about the pair (value, band), never a property of the
/// value alone, so it is computed here and nowhere else. A value with no band
/// has no band state at all - it is not "inside" by default, because a green
/// row that was never compared to anything is a claim nobody made.
enum QuantityBand { below, inside, above }

/// One line of the quantity indicators: a name, the number the engine produced
/// with its unit, and the reference band that number is read against.
///
/// Nothing on this class is typed by hand at the call site. [value] comes from
/// an engine; [min] and [max] come with [rangeSource], the document that band
/// belongs to. An indicator whose engine has no number for it carries a null
/// [value] and prints "not computed" - not a zero, which would read as a
/// result that was computed and came out empty.
class QuantityIndicator {
  const QuantityIndicator({
    required this.nameEn,
    required this.nameAr,
    required this.unitEn,
    required this.unitAr,
    this.value,
    this.min,
    this.max,
    this.rangeSourceEn,
    this.rangeSourceAr,
    this.noteEn,
    this.noteAr,
    this.decimals = 2,
  }) : assert(
         (min == null && max == null) ||
             (min != null && max != null && rangeSourceEn != null),
         'A band needs both ends and the source it was read from: a range '
         'with no document behind it is an invented number.',
       );

  final String nameEn;
  final String nameAr;

  /// The unit the value is printed in, beside the number.
  final String unitEn;
  final String unitAr;

  /// The engine's own number, or null when no engine produced one.
  final double? value;

  /// The reference band, both ends or neither.
  final double? min;
  final double? max;

  /// The document the band was read from - the sheet, a code clause, the deck.
  /// Required with a band so a reader can go and check it.
  final String? rangeSourceEn;
  final String? rangeSourceAr;

  /// One short line under the row, when the number needs a caveat.
  final String? noteEn;
  final String? noteAr;

  /// How many decimals the value is printed with.
  final int decimals;

  bool get computed => value != null;

  bool get hasBand => min != null && max != null;

  /// The band the value falls in, or null when there is nothing to compare.
  QuantityBand? get band {
    final v = value;
    if (v == null || !hasBand) return null;
    if (v < min!) return QuantityBand.below;
    if (v > max!) return QuantityBand.above;
    return QuantityBand.inside;
  }
}

/// The deck's Quantity indicators card (p.07): a title, one small line under
/// it, then one row per indicator - name, value with its unit, and a band bar
/// in three states.
///
/// Every number in the rows was computed by the engine that owns it. This
/// widget divides and prints; it never invents, so an indicator the engines
/// cannot answer arrives here with a null value and leaves the card saying
/// "not computed" in grey.
class QuantityIndicatorsCard extends StatelessWidget {
  const QuantityIndicatorsCard({
    super.key,
    required this.indicators,
    this.titleEn = 'Quantity indicators',
    this.titleAr = 'مؤشرات الكميات',
    this.subtitleEn = 'Per square metre and per cubic metre, from the project engine',
    this.subtitleAr = 'لكل متر مربع ولكل متر مكعب، من محرك المشروع',
  });

  final List<QuantityIndicator> indicators;
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pickText(titleAr, titleEn),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      pickText(subtitleAr, subtitleEn),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 11,
                        color: p.muted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: p.hairline),
          for (var i = 0; i < indicators.length; i++) ...[
            _Row(indicator: indicators[i]),
            if (i != indicators.length - 1) Divider(height: 1, color: p.hairline),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.indicator});

  final QuantityIndicator indicator;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final i = indicator;
    final state = i.band;
    final colour = switch (state) {
      QuantityBand.below => p.review,
      QuantityBand.inside => p.pass,
      QuantityBand.above => p.fail,
      null => p.muted,
    };
    final nameStyle = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 13,
      color: p.ink,
    );
    final valueStyle = nameStyle.copyWith(
      fontWeight: FontWeight.w800,
      color: i.computed ? p.ink : p.muted,
    );
    final small = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 10,
      color: p.muted,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                flex: 6,
                child: Text(
                  pickText(i.nameAr, i.nameEn),
                  style: nameStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 5,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          i.computed ? _number(i.value!, i.decimals) : '—',
                          style: i.computed
                              ? valueStyle
                              : valueStyle.copyWith(color: p.muted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ),
                    if (i.computed) ...[
                      const SizedBox(width: 4),
                      Flexible(
                        child: Directionality(
                          // The unit is Arabic letters in the Arabic card: it
                          // takes the sentence's own direction, or the slash
                          // turns the two metres around.
                          textDirection: isArabic
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          child: Text(
                            pickText(i.unitAr, i.unitEn),
                            style: valueStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _BandChip(state: state, colour: colour, computed: i.computed),
            ],
          ),
          const SizedBox(height: 6),
          if (i.hasBand)
            _BandBar(indicator: i, colour: colour)
          else
            Row(
              children: [
                Flexible(
                  child: Text(
                    i.computed
                        ? pickText(
                            'النطاق: مش من مصدر، فمفيش مقارنة',
                            'band: no source, so nothing is compared',
                          )
                        : pickText(
                            'المحرك لسه مالوش مدخل للمؤشر ده',
                            'the engine has no input for this yet',
                          ),
                    style: small,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          if (i.noteEn != null || i.noteAr != null) ...[
            const SizedBox(height: 3),
            Row(
              children: [
                Flexible(
                  child: Text(
                    pickText(i.noteAr ?? '', i.noteEn ?? ''),
                    style: small,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The band bar: a track, the reference band drawn inside it, and a marker at
/// the value. The marker is clamped to the track, so a value far outside the
/// band still sits on the bar and its chip carries the word.
class _BandBar extends StatelessWidget {
  const _BandBar({required this.indicator, required this.colour});

  final QuantityIndicator indicator;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final i = indicator;
    final min = i.min!;
    final max = i.max!;
    final span = (max - min).abs();
    // Half a span of air on each side of the band: a value on the edge is not
    // pinned to the end of the track, and one just outside it still reads as
    // just outside rather than as a lost marker.
    final pad = span == 0 ? 1.0 : span * 0.5;
    final lo = min - pad;
    final hi = max + pad;
    final width = hi - lo;
    double at(double v) => ((v - lo) / width).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 8,
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final left = at(min) * w;
              final right = at(max) * w;
              final marker = at(i.value!) * w;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.fill,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: p.hairline),
                      ),
                    ),
                  ),
                  Positioned(
                    left: left,
                    width: (right - left).clamp(1.0, w),
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.pass.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Positioned(
                    left: (marker - 1.5).clamp(0.0, w - 3),
                    width: 3,
                    top: -2,
                    bottom: -2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colour,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Flexible(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${_plain(min)} – ${_plain(max)}',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 10,
                    color: p.muted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${pickText('مرجع: ', 'reference: ')}'
                '${pickText(i.rangeSourceAr ?? i.rangeSourceEn!, i.rangeSourceEn!)}',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 10,
                  color: p.muted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BandChip extends StatelessWidget {
  const _BandChip({
    required this.state,
    required this.colour,
    required this.computed,
  });

  final QuantityBand? state;
  final Color colour;
  final bool computed;

  @override
  Widget build(BuildContext context) {
    final label = !computed
        ? pickText('مش محسوب', 'not computed')
        : switch (state) {
            QuantityBand.below => pickText('تحت المدى', 'below'),
            QuantityBand.inside => pickText('داخل المدى', 'inside'),
            QuantityBand.above => pickText('فوق المدى', 'above'),
            null => pickText('بدون نطاق', 'no band'),
          };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colour.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: colour,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// The three numbers the deck's card shows, built from what the engines
/// already produce: the concrete volume, the steel weight and the built area.
///
/// A null input stays null: the card says "not computed" rather than dividing
/// by a zero or printing a rate that no engine produced. The bands are left
/// empty here on purpose - the app has no sheet cell or code clause behind a
/// steel rate band, so the card says so instead of drawing one.
class QuantityIndicators {
  const QuantityIndicators._();

  static List<QuantityIndicator> fromEngine({
    double? concreteM3,
    double? steelKg,
    double? builtAreaM2,
    double? builtVolumeM3,
  }) {
    final area = (builtAreaM2 != null && builtAreaM2 > 0) ? builtAreaM2 : null;
    final concrete = concreteM3;
    final concretePerArea = (concrete != null && area != null)
        ? concrete / area
        : null;
    final steelPerConcrete = (steelKg != null && concrete != null && concrete > 0)
        ? steelKg / concrete
        : null;
    return [
      QuantityIndicator(
        nameEn: 'Concrete',
        nameAr: 'الخرسانة',
        unitEn: 'm³/m²',
        unitAr: 'م³/م²',
        value: concretePerArea,
        decimals: 3,
        noteEn: 'concrete volume over built area',
        noteAr: 'حجم الخرسانة على المساحة المبنية',
      ),
      QuantityIndicator(
        nameEn: 'Reinforcement',
        nameAr: 'الحديد',
        unitEn: 'kg/m³',
        unitAr: 'كجم/م³',
        value: steelPerConcrete,
        decimals: 1,
        noteEn: 'steel weight over concrete volume',
        noteAr: 'وزن الحديد على حجم الخرسانة',
      ),
      QuantityIndicator(
        nameEn: 'Built volume',
        nameAr: 'الحجم المبني',
        unitEn: 'm³',
        unitAr: 'م³',
        value: builtVolumeM3,
        decimals: 1,
      ),
    ];
  }
}

/// A number as the card prints it: Latin digits, a dot, and the decimals the
/// indicator asked for. Arabic-Indic digits are the input's business, not the
/// display's - a rate is read the same way in both languages.
String _number(double v, int decimals) => v.toStringAsFixed(decimals);

/// A band end as a reader writes it: 80, not 80.0. The band belongs to its
/// document, so it is printed the way that document prints it.
String _plain(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
