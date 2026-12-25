// The material cost card: the six quantities the design produced, the prices he
// entered, and the product of the two.
//
// The card shows a line with no price as "not priced" and leaves it out of the
// total, and it says how many lines that is: a total that quietly counted an
// unpriced line at zero would be a number he could carry into a quotation.

import 'package:material_ui/material_ui.dart';

import '../app_route.dart';
import '../app_state.dart';
import '../design/system/components.dart';
import '../design/system/tokens.dart';
import '../l10n.dart';
import 'cost_prices_screen.dart';
import 'material_cost.dart';
import 'project_cost.dart';

/// The card's quantities are a whole design - the footings, the schedule and
/// the takeoff - so they are worked out once per change of the project, not on
/// every frame. The same key the dashboard uses: the project and its revision.
String? _cachedKey;
ProjectCost? _cachedCost;

ProjectCost _costFor(String key) {
  if (_cachedKey == key && _cachedCost != null) return _cachedCost!;
  final cost = projectCost();
  _cachedKey = key;
  _cachedCost = cost;
  return cost;
}

/// The English keys, so the l10n guard can find them and the Arabic dictionary
/// carries each one.
String costItemName(CostItem item) => switch (item) {
  CostItem.concrete => tr('Concrete'),
  CostItem.steel => tr('Steel'),
  CostItem.cement => tr('Cement'),
  CostItem.sand => tr('Sand'),
  CostItem.dolomite => tr('Dolomite'),
  CostItem.brick => tr('Brick'),
};

String costUnitName(CostItem item) => switch (item) {
  CostItem.concrete => tr('m3'),
  CostItem.steel => tr('ton'),
  CostItem.cement => tr('bag'),
  CostItem.sand => tr('m3'),
  CostItem.dolomite => tr('m3'),
  CostItem.brick => tr('pcs'),
};

/// The four columns of the card are on one line of a phone, so the numbers are
/// set at the table's size rather than the card's display size: a 15 px figure
/// in the fourth column pushed the row off the screen edge.
TextStyle _cell(Palette p) => Type.value(p).copyWith(fontSize: 12.5);

TextStyle _cellMuted(Palette p) =>
    _cell(p).copyWith(color: p.textSecondary, fontWeight: FontWeight.w600);

/// The number as the card prints it: a quantity to two places, a price with no
/// trailing zeros. Tabular figures come from the style.
String costNumber(double v, {int places = 2}) {
  if (v == v.roundToDouble() && v.abs() < 1e15) {
    return v.toStringAsFixed(0);
  }
  return v.toStringAsFixed(places);
}

class MaterialCostCard extends StatelessWidget {
  const MaterialCostCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.valueRevision,
      builder: (context, revision, _) {
        final key = '${identityHashCode(AppState.instance.project)}|$revision';
        final cost = _costFor(key);
        final prices = projectPrices();
        final material = cost.withPrices(prices);
        final unpriced = material?.unpriced ?? const <CostItem>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AstructSectionLabel(
              text: tr('Material cost'),
              // Counted off the lines themselves: a line with no quantity and
              // no price is neither priced nor waiting for a price, and a fixed
              // six would have called it priced.
              trailing: material == null
                  ? null
                  : trf('{0} of {1} priced', [
                      '${material.pricedLines.length}',
                      '${material.lines.length}',
                    ]),
            ),
            const SizedBox(height: Space.sm),
            AstructCard(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.lg,
                vertical: Space.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (material == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Space.sm),
                      child: Text(
                        cost.missingReason == null
                            ? tr('No quantities yet')
                            : trf('Not computed: {0}', [cost.missingReason!]),
                        style: Type.body(p).copyWith(color: p.textSecondary),
                      ),
                    )
                  else ...[
                    _CostHeader(),
                    for (var i = 0; i < material.lines.length; i++) ...[
                      _CostLineTile(line: material.lines[i]),
                      if (i != material.lines.length - 1)
                        Divider(height: 1, color: p.border),
                    ],
                    Divider(height: 1, color: p.textPrimary),
                    _TotalRow(
                      total: material.total,
                      anythingPriced: material.pricedLines.isNotEmpty,
                    ),
                    if (unpriced.isNotEmpty) ...[
                      const SizedBox(height: Space.sm),
                      Text(
                        trf('Not in the total, no price yet: {0}', [
                          unpriced.map(costItemName).join(' · '),
                        ]),
                        style: Type.caption(p),
                      ),
                    ],
                    const SizedBox(height: Space.sm),
                    Text(
                      tr('Quantity estimate - not a construction take-off'),
                      style: Type.caption(p),
                    ),
                    if (cost.note != null) ...[
                      const SizedBox(height: Space.sm),
                      Text(cost.note!, style: Type.caption(p)),
                    ],
                    const SizedBox(height: Space.md),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context)
                            .push(appRoute((_) => const CostPricesScreen())),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.textPrimary,
                          foregroundColor: p.surface,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          tr('Enter the prices'),
                          style: const TextStyle(
                            fontFamily: Type.ui,
                            fontFamilyFallback: Type.arabicFallback,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The four column names, once above the rows, so a number under "الإجمالي" is
/// not guessed at from its position.
class _CostHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(tr('Item'), style: Type.label(p))),
          Expanded(
            flex: 4,
            child: Text(
              tr('Quantity'),
              textAlign: TextAlign.end,
              style: Type.label(p),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              tr('Price'),
              textAlign: TextAlign.end,
              style: Type.label(p),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              tr('Amount'),
              textAlign: TextAlign.end,
              style: Type.label(p),
            ),
          ),
        ],
      ),
    );
  }
}

/// One material: what it is, how much of it, what it costs each, and the
/// product. Four numbers in a row, right-aligned, so a column of them can be
/// read down.
class _CostLineTile extends StatelessWidget {
  const _CostLineTile({required this.line});

  final CostLine line;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm + 2),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              costItemName(line.item),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Type.body(p).copyWith(color: p.textSecondary),
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // The quantity and its unit share one column: at the phone's
                // width a long figure with a long unit overflows it, so the
                // figure takes what it needs and the unit gives way.
                Flexible(
                  child: Text(
                    costNumber(line.quantity, places: 2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: _cell(p),
                  ),
                ),
                ),
                const SizedBox(width: Space.xs),
                Text(costUnitName(line.item), style: Type.unit(p)),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              line.price == null ? '—' : costNumber(line.price!, places: 2),
              textAlign: TextAlign.end,
              style: _cellMuted(p),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              line.amount == null
                  ? tr('not priced')
                  : costNumber(line.amount!, places: 0),
              textAlign: TextAlign.end,
              style: line.amount == null ? Type.caption(p) : Type.value(p),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.total, required this.anythingPriced});

  /// Null when nothing is priced: there is nothing to add up, and a printed
  /// zero would read as a building that costs nothing.
  final double? total;

  /// False when not one line has a price: the total then says it has nothing to
  /// total, because a printed 0 is a cost, and no cost has been entered.
  final bool anythingPriced;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.md),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tr('Total'),
              style: Type.body(p).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (total == null)
            Text(
              tr('Nothing to total yet'),
              style: Type.caption(p).copyWith(fontWeight: FontWeight.w600),
            )
          else
            Text(
              costNumber(total!, places: 0),
              style: Type.value(p).copyWith(fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}
