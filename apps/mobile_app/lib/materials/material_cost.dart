// What the building costs in materials: the quantities the engines produced,
// the prices the man enters, and the product of the two.
//
// Nothing here is typed in as a quantity and nothing here is a default price. A
// quantity with no design behind it is not printed, and a line with no price is
// shown as unpriced rather than multiplied by a number nobody entered - a total
// that quietly counts an unpriced line at zero is a total that is wrong in the
// direction that costs him money.

import 'quantity_board.dart';

/// The six things the card prices, in the order the sheet's bill lists them.
enum CostItem { concrete, steel, cement, sand, dolomite, brick }

/// The unit each line is sold in. Concrete and the aggregates by the cubic
/// metre, steel by the tonne, cement by the bag, brick by the piece.
extension CostItemUnit on CostItem {
  String get unit => switch (this) {
    CostItem.concrete => 'm3',
    CostItem.steel => 'ton',
    CostItem.cement => 'bag',
    CostItem.sand => 'm3',
    CostItem.dolomite => 'm3',
    CostItem.brick => 'pcs',
  };

  /// The key the price is stored under in the project, so a saved project
  /// written by an older build still reads.
  String get key => switch (this) {
    CostItem.concrete => 'price_concrete_m3',
    CostItem.steel => 'price_steel_ton',
    CostItem.cement => 'price_cement_bag',
    CostItem.sand => 'price_sand_m3',
    CostItem.dolomite => 'price_dolomite_m3',
    CostItem.brick => 'price_brick_pcs',
  };
}

/// The quantities the design produced, in the units the card prints.
class MaterialQuantities {
  const MaterialQuantities({
    required this.concreteM3,
    required this.steelTon,
    required this.cementBags,
    required this.sandM3,
    required this.dolomiteM3,
    required this.bricks,
  });

  final double concreteM3;
  final double steelTon;
  final double cementBags;
  final double sandM3;
  final double dolomiteM3;
  final double bricks;

  double of(CostItem item) => switch (item) {
    CostItem.concrete => concreteM3,
    CostItem.steel => steelTon,
    CostItem.cement => cementBags,
    CostItem.sand => sandM3,
    CostItem.dolomite => dolomiteM3,
    CostItem.brick => bricks,
  };

  bool get any => concreteM3 > 0 || steelTon > 0 || bricks > 0;

  /// The same six numbers, read off the results board's own tiles.
  ///
  /// This is the constructor the card uses. The card and the tiles are two
  /// views of one page, and a page cannot carry two answers for one quantity:
  /// reading the tiles makes them equal by construction instead of by both
  /// paths happening to run the same arithmetic. A tile with no figure is zero
  /// here, which the card prints as "not computed" rather than as a zero.
  factory MaterialQuantities.fromBoard(QuantityBoard board) {
    double? v(String key) => board.tile(key)?.value;
    return MaterialQuantities(
      concreteM3: v('concrete') ?? 0,
      steelTon: v('steel') ?? 0,
      cementBags: v('cement') ?? 0,
      sandM3: v('sand') ?? 0,
      dolomiteM3: v('gravel') ?? 0,
      bricks: v('brick') ?? 0,
    );
  }
}

/// The prices the man entered. Null is "he has not said", which is not zero.
class MaterialPrices {
  const MaterialPrices(this.prices);

  const MaterialPrices.empty() : prices = const {};

  /// The module the prices are stored under in the project.
  static const String module = 'cost';

  final Map<CostItem, double?> prices;

  double? operator [](CostItem item) => prices[item];

  bool get any => prices.values.any((v) => v != null);

  int get entered => prices.values.where((v) => v != null).length;

  MaterialPrices withPrice(CostItem item, double? price) =>
      MaterialPrices({...prices, item: price});

  /// The project's own storage: one key per item, a number or absent.
  Map<String, Object?> toJson() => {
    for (final item in CostItem.values)
      if (prices[item] != null) item.key: prices[item],
  };

  static MaterialPrices fromJson(Map<String, Object?>? json) {
    if (json == null) return const MaterialPrices.empty();
    final out = <CostItem, double?>{};
    for (final item in CostItem.values) {
      final v = json[item.key];
      if (v is num && v > 0) out[item] = v.toDouble();
    }
    return MaterialPrices(out);
  }
}

/// One line of the card: what it is, how much of it, what it costs each, and
/// the product. [amount] is null when there is no price, and the line prints
/// "unpriced" instead of a zero.
class CostLine {
  const CostLine({
    required this.item,
    required this.quantity,
    required this.price,
  });

  final CostItem item;
  final double quantity;
  final double? price;

  String get unit => item.unit;

  /// A line the design produced. A zero quantity is a design that has not
  /// made the element, not an element worth nothing.
  bool get computed => quantity > 0;

  bool get priced => price != null && quantity > 0;

  double? get amount => priced ? quantity * price! : null;
}

/// The whole card: six lines and the total of the ones that carry a price.
class MaterialCost {
  const MaterialCost({required this.quantities, required this.prices});

  final MaterialQuantities quantities;
  final MaterialPrices prices;

  static MaterialCost of(MaterialQuantities q, MaterialPrices p) =>
      MaterialCost(quantities: q, prices: p);

  List<CostLine> get lines => [
    for (final item in CostItem.values)
      CostLine(item: item, quantity: quantities.of(item), price: prices[item]),
  ];

  /// The lines a bill can actually add up: a quantity with a price behind it.
  List<CostLine> get pricedLines => lines.where((l) => l.priced).toList();

  /// Null when no line carries a price: there is nothing to add up, and a
  /// printed zero would read as a building that costs nothing.
  double? get total => pricedLines.isEmpty
      ? null
      : pricedLines.fold<double>(0.0, (sum, line) => sum + (line.amount ?? 0));

  /// The lines still waiting for a price, in the reader's words. A total that
  /// leaves a line out has to say which line it left out.
  List<CostItem> get unpriced => [
    for (final l in lines)
      if (l.quantity > 0 && l.price == null) l.item,
  ];

  bool get complete => unpriced.isEmpty && pricedLines.isNotEmpty;
}
