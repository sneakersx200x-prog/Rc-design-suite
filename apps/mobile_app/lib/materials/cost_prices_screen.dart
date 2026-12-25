// The prices screen: the six numbers only he knows.
//
// Each field writes into the project as it is typed, so a price is kept even if
// the screen is left by the back gesture rather than a button, and the card
// behind it follows on the same frame. A field cleared back to empty removes
// the price: zero is a price a man could mean, and "not entered" is not.

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../design/sheet_scaffold.dart';
import '../design/system/components.dart';
import '../design/system/tokens.dart';
import '../l10n.dart';
import '../number_input.dart';
import 'cost_card.dart';
import 'material_cost.dart';
import 'project_cost.dart';

class CostPricesScreen extends StatefulWidget {
  const CostPricesScreen({super.key});

  @override
  State<CostPricesScreen> createState() => _CostPricesScreenState();
}

class _CostPricesScreenState extends State<CostPricesScreen> {
  /// The quantities once: a price does not change what the building takes, and
  /// the chain behind these numbers runs a whole design. Reading it on every
  /// keystroke would make the field lag behind his typing.
  late final ProjectCost _cost = projectCost();

  late final Map<CostItem, TextEditingController> _fields = {
    for (final item in CostItem.values)
      item: TextEditingController(text: _initial(item)),
  };

  static String _initial(CostItem item) {
    final price = projectPrices()[item];
    if (price == null) return '';
    return costNumber(price, places: 2);
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _write(CostItem item, String raw) {
    // The digits an Arabic keyboard produces are turned into the ones Dart
    // parses; a field holding something that is not a number keeps the text he
    // typed and stores nothing.
    final value = parseNumber(raw);
    setProjectPrice(item, value);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.valueRevision,
      builder: (context, revision, _) {
        final material = _cost.withPrices(projectPrices());
        return SheetScaffold(
          title: tr('Material prices'),
          subtitle: tr('COST / PRICES'),
          tabs: const [],
          tabIndex: 0,
          onTab: (_) {},
          children: [
            Text(
              tr(
                'The quantities are the design\'s. The prices are yours, and they '
                'are saved with this project.',
              ),
              style: Type.caption(p),
            ),
            const SizedBox(height: Space.md),
            AstructCard(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.lg,
                vertical: Space.sm,
              ),
              child: Column(
                children: [
                  for (var i = 0; i < CostItem.values.length; i++) ...[
                    _PriceField(
                      item: CostItem.values[i],
                      controller: _fields[CostItem.values[i]]!,
                      onChanged: (v) => _write(CostItem.values[i], v),
                    ),
                    if (i != CostItem.values.length - 1)
                      Divider(height: 1, color: p.border),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Space.md),
            AstructCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('Total'),
                          style: Type.body(p)
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        material == null
                            ? '—'
                            : material.total == null
                            ? tr('Nothing to total yet')
                            : costNumber(material.total!, places: 0),
                        style: Type.value(p)
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  if (material != null && material.unpriced.isNotEmpty) ...[
                    const SizedBox(height: Space.sm),
                    Text(
                      trf('Not in the total, no price yet: {0}', [
                        material.unpriced.map(costItemName).join(' · '),
                      ]),
                      style: Type.caption(p),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Space.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: FilledButton.styleFrom(
                  backgroundColor: p.textPrimary,
                  foregroundColor: p.surface,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  tr('Done'),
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
        );
      },
    );
  }
}

/// One material's price: the name, the unit it is sold in, and the field.
class _PriceField extends StatelessWidget {
  const _PriceField({
    required this.item,
    required this.controller,
    required this.onChanged,
  });

  final CostItem item;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(costItemName(item), style: Type.body(p)),
                Text(
                  trf('per {0}', [costUnitName(item)]),
                  style: Type.caption(p),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.md),
          Expanded(
            flex: 4,
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textAlign: TextAlign.end,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: Type.value(p),
              decoration: InputDecoration(
                isDense: true,
                hintText: tr('not entered'),
                hintStyle: Type.caption(p),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: p.border),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
