// A DXF drawing in millimetres, and the text it becomes.
//
// Pure Dart: no Flutter, no packages. It is a writer for the small part of the
// DXF format a shop drawing needs, and it is deliberately narrow:
//
//   * AC1021 (AutoCAD 2007). The first version whose DXF is UTF-8, so a word in
//     Arabic can be written as itself rather than as a code page or an escape.
//     Anything from AutoCAD 2007 on opens it; R12 would reach further back but
//     cannot carry an Arabic character at all.
//   * $INSUNITS = 4. Every coordinate in this file is a millimetre, and the
//     file says so, so an insert into another drawing lands at the right size.
//   * Layers with their own colours, so bars, links, concrete, dimensions and
//     text can each be frozen, plotted or edited on their own.
//   * Real DIMENSION entities, not lines that look like dimensions: a man can
//     grab one in AutoCAD and it still measures the same thing.
//
// Nothing here knows what a column is. The element modules (column_dxf.dart and
// the ones that follow) build a drawing out of lines, circles, text and
// dimensions; this file only turns that drawing into DXF.

import 'dart:convert';
import 'dart:math' as math;

import '../drawing_units.dart';

/// The drawing's units, in the DXF $INSUNITS code. 4 is millimetres, and it is
/// the only value this module is allowed to write: a drawing in any other unit
/// would print a 400 mm column as 400 inches on a site copy.
const int kDxfMillimetres = 4;

/// One layer: the name a man sees in AutoCAD, and its colour.
class DxfLayer {
  const DxfLayer(
    this.name,
    this.color, {
    this.lineType = 'Continuous',
    this.lineWeightMm,
    this.trueColor,
  });

  final String name;

  /// An AutoCAD colour index: 1 red, 2 yellow, 3 green, 4 cyan, 5 blue,
  /// 6 magenta, 7 white/black, 8 grey, 9 light grey.
  ///
  /// 7 is white in model space on a black screen and black on paper, which is
  /// the sheet a fixer takes to site and the sheet an office printer makes in
  /// black and white. Colour on this drawing is not decoration: it says what a
  /// line is, and the palette is [kDxfPalette].
  final int color;

  /// The layer's colour as 24-bit RGB, when the index is not the colour wanted.
  /// AutoCAD writes both and plots the true colour, so a shade that has to be
  /// exact - the olive of a warning, which must print as a middle grey and not
  /// as a pale hairline - is set here and [color] stays the nearest index for a
  /// reader who opens the file in something that knows only the index.
  final int? trueColor;

  /// The linetype every entity on the layer takes unless it names its own.
  final String lineType;

  /// The printed width of every line on the layer, in mm, or null for the
  /// drawing's default. Colour carried the weight in these drawings before
  /// they were printed in one colour; the weight has to carry it now, or a
  /// bar and the concrete around it print as the same grey.
  final double? lineWeightMm;
}

/// The palette the sheets print in. Colour says what a line is, and nothing
/// else on a sheet is coloured to look nice.
///
/// * [kDxfBlack] - the geometry: outlines, dimensions, text, tables, the frame.
/// * [kDxfMainBarColor] - the main bars, bottom and top.
/// * [kDxfLinkColor] - the links and stirrups.
/// * [kDxfMeshColor] - the secondary steel and the mesh mats.
/// * [kDxfNoteColor] - the notes.
/// * [kDxfWarnColor] - a warning, and a conflict shown as a filled area.
///
/// Yellow (2) is not in the palette at all: it is AutoCAD's default model-space
/// colour, and on white paper it is nearly invisible.
const int kDxfBlack = 7;
const int kDxfMainBarColor = 1;
const int kDxfLinkColor = 5;

/// The links, as the exact RGB. Index 5 is a full blue, and its luminance (29)
/// is darker than the main bars' red (76): on a greyscale plot the links would
/// print heavier than the bars they hold, which is backwards. This blue prints
/// at 111, between the bars and the mesh.
const int kDxfLinkRgb = 0x008CFF;
const int kDxfMeshColor = 3;
const int kDxfNoteColor = 30;

/// The warning colour: a dark olive, written as true colour because the index
/// for it does not exist. AutoCAD's index 50 is not a khaki at all - it is
/// (255,255,0), plain yellow, which is the one colour this palette bans. The
/// index written beside the true colour is the orange of [kDxfNoteColor], so a
/// reader whose software ignores true colour still sees a colour from the
/// palette rather than yellow.
///
/// The RGB is chosen for the print, not the screen: (128,100,0) has a luminance
/// of 97, so on a greyscale plot it lands as a middle grey between the black
/// geometry and the white paper.
const int kDxfWarnColor = 30;
const int kDxfWarnRgb = 0x806400;

/// Every colour index a printed sheet may use. The warning's own shade is a
/// true colour on top of its index; see [kDxfWarnRgb].
const Set<int> kDxfPalette = {
  kDxfBlack,
  kDxfMainBarColor,
  kDxfLinkColor,
  kDxfMeshColor,
  kDxfNoteColor,
};

/// The colours that must never appear on a printed sheet. Yellow and its
/// index 50 are here twice over: 2 is the model-space default that made the
/// first sheets unreadable, and 50 is the same yellow under another number.
const Set<int> kDxfBannedColors = {2, 4, 6, 8, 9, 50};

/// A point in millimetres.
class DxfPoint {
  const DxfPoint(this.x, this.y);

  final double x;
  final double y;
}

/// How a text's [DxfPoint] is anchored to it.
enum DxfAlign {
  /// The point is the baseline start of the text.
  left,

  /// The point is the middle of the baseline.
  centre,

  /// The point is the baseline end of the text.
  right,
}

/// One entity, kept as data until the file is written.
sealed class DxfEntity {
  const DxfEntity(this.layer, {this.lineType});

  final String layer;

  /// The linetype the entity is drawn with, or null to take the layer's. A
  /// hidden edge or a line above the cut is DASHED because the entity says so,
  /// not because a reader guesses it from the drawing.
  final String? lineType;
}

class DxfLine extends DxfEntity {
  const DxfLine(this.a, this.b, {required String layer, super.lineType})
    : super(layer);

  final DxfPoint a;
  final DxfPoint b;
}

class DxfPolyline extends DxfEntity {
  const DxfPolyline(
    this.points, {
    required String layer,
    this.closed = true,
    super.lineType,
  }) : super(layer);

  final List<DxfPoint> points;
  final bool closed;
}

class DxfCircle extends DxfEntity {
  const DxfCircle(
    this.centre,
    this.radiusMm, {
    required String layer,
    super.lineType,
  }) : super(layer);

  final DxfPoint centre;
  final double radiusMm;
}

class DxfArc extends DxfEntity {
  const DxfArc(
    this.centre,
    this.radiusMm, {
    required this.startDeg,
    required this.endDeg,
    required String layer,
    super.lineType,
  }) : super(layer);

  final DxfPoint centre;
  final double radiusMm;
  final double startDeg;
  final double endDeg;
}

/// A filled shape: the arrowhead of a dimension, and nothing else so far.
///
/// DXF's SOLID takes four corners, and its third and fourth are crossed (1, 2,
/// 4, 3) so the fill does not pinch. [d] is null for a triangle.
class DxfSolid extends DxfEntity {
  const DxfSolid(
    this.a,
    this.b,
    this.c, {
    this.d,
    required String layer,
    super.lineType,
  }) : super(layer);

  final DxfPoint a;
  final DxfPoint b;
  final DxfPoint c;
  final DxfPoint? d;
}

class DxfText extends DxfEntity {
  const DxfText(
    this.text, {
    required this.at,
    required this.heightMm,
    required String layer,
    this.rotationDeg = 0,
    this.align = DxfAlign.left,
    super.lineType,
  }) : super(layer);

  final String text;
  final DxfPoint at;
  final double heightMm;
  final double rotationDeg;
  final DxfAlign align;
}

/// Which way a dimension measures.
enum DxfDimAxis {
  /// Along X: the extension lines run up to the dimension line.
  x,

  /// Along Y.
  y,

  /// Along the line between the two points, whatever its angle.
  aligned,
}

/// A real dimension entity: it measures the two points it was given, prints the
/// measurement, and can be edited in AutoCAD without losing what it measures.
class DxfDimension extends DxfEntity {
  const DxfDimension({
    required this.a,
    required this.b,
    required this.axis,
    required this.lineAtMm,
    required String layer,
    super.lineType,
    this.textHeightMm = 120,
    this.arrowMm = 50,
    this.textOverride,
    this.textOutside = false,
  }) : super(layer);

  /// The two points measured, in mm.
  final DxfPoint a;
  final DxfPoint b;
  final DxfDimAxis axis;

  /// Where the dimension line sits, as an offset from the measured points:
  /// for [DxfDimAxis.x] it is the y of the line, for [DxfDimAxis.y] the x, and
  /// for [DxfDimAxis.aligned] the perpendicular distance from the a-b line.
  final double lineAtMm;

  final double textHeightMm;
  final double arrowMm;

  /// Null prints the measurement itself (the DXF "<>" placeholder). A string
  /// prints that string instead, which is how a bar mark or a note is attached
  /// to a dimension.
  final String? textOverride;

  /// Puts the number on the far side of its own line instead of the near side.
  /// A dimension whose line sits to the right of the member puts its number
  /// back across the member otherwise, where the extension lines run through
  /// it: measured on a 450 mm column, a 140 mm-high "500" reached 17 mm past
  /// the outline and sat across its own extension line.
  final bool textOutside;

  /// The measurement this dimension prints, in mm. Written out here because the
  /// block's own text has to agree with it, and a test can hold the two.
  double get measuredMm => switch (axis) {
    DxfDimAxis.x => (b.x - a.x).abs(),
    DxfDimAxis.y => (b.y - a.y).abs(),
    DxfDimAxis.aligned => math.sqrt(
      math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2),
    ),
  };
}

/// A drawing in millimetres: the layers it uses and the entities on them.
///
/// Build it, then ask for [toDxf]. The same drawing can be written more than
/// once; nothing is consumed.
class DxfDocument {
  DxfDocument({
    this.title = '',
    this.paperWidthMm = 420,
    this.paperHeightMm = 297,
    this.plotScale = 100,
  });

  /// The paper the sheet plots on, in millimetres. Written into the file's
  /// Layout, so Plot in AutoCAD opens on the right paper instead of asking.
  final double paperWidthMm;
  final double paperHeightMm;

  /// 1:[plotScale] - the scale the sheet is drawn at. The Layout's viewport is
  /// opened at this scale, so a 1:100 sheet prints as a 1:100 sheet on the
  /// first Plot and not after a man has set the scale by hand.
  final double plotScale;

  /// Written into the drawing's comment header, so a man who opens the file
  /// knows what made it and what it is.
  final String title;

  /// Layer 0 always exists: it is the layer every DXF must have.
  final List<DxfLayer> layers = [const DxfLayer('0', 7)];

  final List<DxfEntity> entities = [];

  /// Adds a layer once. A second call with the same name is ignored, so an
  /// element module can declare the layers it needs without knowing whether
  /// another already did.
  void layer(
    String name,
    int color, {
    String lineType = 'Continuous',
    double? lineWeightMm,
    int? trueColor,
  }) {
    if (layers.any((l) => l.name == name)) return;
    layers.add(
      DxfLayer(
        name,
        color,
        lineType: lineType,
        lineWeightMm: lineWeightMm,
        trueColor: trueColor,
      ),
    );
  }

  void line(
    double x1,
    double y1,
    double x2,
    double y2, {
    required String layer,
    String? lineType,
  }) => entities.add(
    DxfLine(
      DxfPoint(x1, y1),
      DxfPoint(x2, y2),
      layer: layer,
      lineType: lineType,
    ),
  );

  /// A rectangle, as a closed polyline.
  void rect(double x, double y, double w, double h, {required String layer}) =>
      entities.add(
        DxfPolyline([
          DxfPoint(x, y),
          DxfPoint(x + w, y),
          DxfPoint(x + w, y + h),
          DxfPoint(x, y + h),
        ], layer: layer),
      );

  void polyline(
    List<DxfPoint> points, {
    required String layer,
    bool closed = true,
  }) => entities.add(DxfPolyline(points, layer: layer, closed: closed));

  void circle(double cx, double cy, double r, {required String layer}) =>
      entities.add(DxfCircle(DxfPoint(cx, cy), r, layer: layer));

  void arc(
    double cx,
    double cy,
    double r, {
    required double startDeg,
    required double endDeg,
    required String layer,
  }) => entities.add(
    DxfArc(
      DxfPoint(cx, cy),
      r,
      startDeg: startDeg,
      endDeg: endDeg,
      layer: layer,
    ),
  );

  void solid(
    DxfPoint a,
    DxfPoint b,
    DxfPoint c, {
    DxfPoint? d,
    required String layer,
  }) => entities.add(DxfSolid(a, b, c, d: d, layer: layer));

  void text(
    String s, {
    required double x,
    required double y,
    required double heightMm,
    required String layer,
    double rotationDeg = 0,
    DxfAlign align = DxfAlign.left,
  }) => entities.add(
    DxfText(
      s,
      at: DxfPoint(x, y),
      heightMm: heightMm,
      layer: layer,
      rotationDeg: rotationDeg,
      align: align,
    ),
  );

  void dimension({
    required DxfPoint a,
    required DxfPoint b,
    required DxfDimAxis axis,
    required double lineAtMm,
    required String layer,
    double textHeightMm = 120,
    double arrowMm = 50,
    String? textOverride,
    bool textOutside = false,
  }) => entities.add(
    DxfDimension(
      a: a,
      b: b,
      axis: axis,
      lineAtMm: lineAtMm,
      layer: layer,
      textHeightMm: textHeightMm,
      arrowMm: arrowMm,
      textOverride: textOverride,
      textOutside: textOutside,
    ),
  );

  /// Every word the drawing carries at one height: the height most of them are
  /// already written at.
  ///
  /// A drawing is authored with one text size - the size a man set on the
  /// board - but these drawings were built view by view, and the column's
  /// notes ended up at 140 units while its dimension numbers were at 50. A
  /// sheet that fits such a drawing on its smallest word prints the notes at
  /// 2.8 times the sheet's own text: a note three times the size of the note
  /// beside it does not read as emphasis, it reads as a mistake. Unifying first
  /// makes the fit mean one thing.
  ///
  /// The height kept is the one the most words are written at, so the words
  /// that move are the few, not the many.
  void unifyText() {
    final counts = <double, int>{};
    for (final e in entities) {
      final h = switch (e) {
        DxfText(:final heightMm) => heightMm,
        DxfDimension(:final textHeightMm) => textHeightMm,
        _ => 0.0,
      };
      if (h <= 0) continue;
      counts[h] = (counts[h] ?? 0) + 1;
    }
    if (counts.length < 2) return;
    var best = counts.keys.first;
    var bestCount = -1;
    for (final en in counts.entries) {
      if (en.value > bestCount) {
        bestCount = en.value;
        best = en.key;
      }
    }
    for (var i = 0; i < entities.length; i++) {
      final e = entities[i];
      if (e is DxfText) {
        if ((e.heightMm - best).abs() < 1e-9) continue;
        entities[i] = DxfText(
          e.text,
          at: e.at,
          heightMm: best,
          layer: e.layer,
          rotationDeg: e.rotationDeg,
          align: e.align,
          lineType: e.lineType,
        );
      } else if (e is DxfDimension) {
        if ((e.textHeightMm - best).abs() < 1e-9) continue;
        final k = best / e.textHeightMm;
        entities[i] = DxfDimension(
          a: e.a,
          b: e.b,
          axis: e.axis,
          lineAtMm: e.lineAtMm,
          layer: e.layer,
          lineType: e.lineType,
          textHeightMm: best,
          // The arrowhead follows its number, or a 2.5 mm number sits at the
          // head of a 7 mm arrow.
          arrowMm: e.arrowMm * k,
          textOverride: e.textOverride,
          textOutside: e.textOutside,
        );
      }
    }
  }

  /// Grows every text and every dimension's own text by [k], leaving the
  /// geometry where it is. A detail drawn at 1:1 and then placed on a sheet at
  /// a scale of its own has its words shrunk with it; this puts the words back
  /// at the size the sheet prints at, without moving a line.
  void scaleText(double k) {
    if (k == 1) return;
    for (var i = 0; i < entities.length; i++) {
      final e = entities[i];
      if (e is DxfText) {
        entities[i] = DxfText(
          e.text,
          at: e.at,
          heightMm: e.heightMm * k,
          layer: e.layer,
          rotationDeg: e.rotationDeg,
          align: e.align,
          lineType: e.lineType,
        );
      } else if (e is DxfDimension) {
        entities[i] = DxfDimension(
          a: e.a,
          b: e.b,
          axis: e.axis,
          lineAtMm: e.lineAtMm,
          layer: e.layer,
          textHeightMm: e.textHeightMm * k,
          arrowMm: e.arrowMm * k,
          textOverride: e.textOverride,
          textOutside: e.textOutside,
        );
      }
    }
  }

  /// Adds another drawing to this one, moved by [dx] and [dy]: the sheet of a
  /// set is an element's drawing placed at its own corner of the sheet.
  /// Adds [other]'s entities, moved and - when [scale] is not 1 - drawn at
  /// another size. A detail sheet takes an element's own drawing at 1:1 and puts
  /// it on a smaller sheet, so the move has to carry a scale or the detail does
  /// not fit: every coordinate, every radius, every text height and every
  /// dimension's own text and arrow scale together, so the drawing stays true.
  void addDrawing(
    DxfDocument other, {
    double dx = 0,
    double dy = 0,
    double scale = 1,
  }) {
    for (final l in other.layers) {
      layer(
        l.name,
        l.color,
        lineWeightMm: l.lineWeightMm,
        trueColor: l.trueColor,
      );
    }
    for (final e in other.entities) {
      entities.add(_translated(e, dx, dy, scale));
    }
  }

  /// One entity, moved. Dimensions carry their own placement, so the axis
  /// decides which of their numbers moves.
  DxfEntity _translated(DxfEntity e, double dx, double dy, double s) {
    DxfPoint p(DxfPoint q) => DxfPoint(dx + q.x * s, dy + q.y * s);
    return switch (e) {
      DxfLine(:final a, :final b, :final layer) => DxfLine(
        p(a),
        p(b),
        layer: layer,
        lineType: e.lineType,
      ),
      DxfPolyline(:final points, :final closed, :final layer) => DxfPolyline(
        points.map(p).toList(),
        layer: layer,
        closed: closed,
        lineType: e.lineType,
      ),
      DxfCircle(:final centre, :final radiusMm, :final layer) => DxfCircle(
        p(centre),
        radiusMm * s,
        layer: layer,
        lineType: e.lineType,
      ),
      DxfArc(
        :final centre,
        :final radiusMm,
        :final startDeg,
        :final endDeg,
        :final layer,
      ) =>
        DxfArc(
          p(centre),
          radiusMm * s,
          startDeg: startDeg,
          endDeg: endDeg,
          layer: layer,
          lineType: e.lineType,
        ),
      DxfSolid(:final a, :final b, :final c, :final d, :final layer) =>
        DxfSolid(p(a), p(b), p(c), d: d == null ? null : p(d), layer: layer),
      DxfText(
        :final text,
        :final at,
        :final heightMm,
        :final rotationDeg,
        :final align,
        :final layer,
      ) =>
        DxfText(
          text,
          at: p(at),
          heightMm: heightMm * s,
          layer: layer,
          rotationDeg: rotationDeg,
          align: align,
          lineType: e.lineType,
        ),
      DxfDimension(
        :final a,
        :final b,
        :final axis,
        :final lineAtMm,
        :final layer,
        :final textHeightMm,
        :final arrowMm,
        :final textOverride,
      ) =>
        DxfDimension(
          a: p(a),
          b: p(b),
          axis: axis,
          lineAtMm: switch (axis) {
            DxfDimAxis.x => dy + lineAtMm * s,
            DxfDimAxis.y => dx + lineAtMm * s,
            DxfDimAxis.aligned => lineAtMm * s,
          },
          layer: layer,
          textHeightMm: textHeightMm * s,
          arrowMm: arrowMm * s,
          // A scaled detail measures its own scaled geometry, so a dimension
          // left to print "<>" would print the size it was drawn at and not
          // the size the member is: 6113 mm becomes 611.3 at 1:10. The number
          // is fixed here, before the points move, and the dimension prints the
          // member's own length at whatever scale it is drawn.
          textOverride: textOverride ?? (s == 1 ? null : _mm(e.measuredMm)),
          textOutside: e.textOutside,
        ),
    };
  }

  /// The whole file as text. Callers write it as UTF-8 bytes: every non-ASCII
  /// character in this drawing is meant to be stored as itself.
  String toDxf() {
    final extent = _extent();
    final b = _DxfBuilder(
      title,
      paperWidthMm: paperWidthMm,
      paperHeightMm: paperHeightMm,
      plotScale: plotScale,
    );
    b.header(layers: layers, extent: extent);
    b.classes();
    b.tables(layers: layers, dimensionBlocks: _dimensionBlocks());
    b.blocks(_dimensionBlocks());
    b.entities(entities, _dimensionBlocks(), extent: extent);
    b.objects();
    return b.finish();
  }

  /// The drawing's own bounding box, for placing it on a set's sheet.
  ({double minX, double minY, double maxX, double maxY}) get extent =>
      _extent();

  /// The extent of the drawing's geometry: every entity except text. A drawing
  /// whose words are written by the sheet it lands on is measured by its lines,
  /// not by words it did not draw.
  ({double minX, double minY, double maxX, double maxY}) get geometryExtent =>
      _extent(includeText: false);

  /// The smallest text on the drawing, in drawing units. A drawing placed on a
  /// sheet at a scale of its own prints its words at that scale, so this is the
  /// number that decides whether the words are still readable on the paper.
  double get smallestText {
    var min = double.infinity;
    for (final e in entities) {
      final h = switch (e) {
        DxfText(:final heightMm) => heightMm,
        DxfDimension(:final textHeightMm) => textHeightMm,
        _ => double.infinity,
      };
      if (h < min) min = h;
    }
    return min.isFinite ? min : 0;
  }

  /// The drawing's own bounding box, so AutoCAD opens zoomed to the drawing
  /// rather than to the origin.
  ({double minX, double minY, double maxX, double maxY}) _extent({
    bool includeText = true,
  }) {
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    void take(double x, double y) {
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }

    for (final e in entities) {
      switch (e) {
        case DxfLine(:final a, :final b):
          take(a.x, a.y);
          take(b.x, b.y);
        case DxfPolyline(:final points):
          for (final p in points) {
            take(p.x, p.y);
          }
        case DxfCircle(:final centre, :final radiusMm):
          take(centre.x - radiusMm, centre.y - radiusMm);
          take(centre.x + radiusMm, centre.y + radiusMm);
        case DxfArc(:final centre, :final radiusMm):
          take(centre.x - radiusMm, centre.y - radiusMm);
          take(centre.x + radiusMm, centre.y + radiusMm);
        case DxfSolid(:final a, :final b, :final c, :final d):
          for (final p in [a, b, c, ?d]) {
            take(p.x, p.y);
          }
        case DxfText(:final at, :final heightMm, :final text, :final align):
          if (!includeText) continue;
          // The box the words occupy, not the point they are anchored at: a
          // right-aligned note grows leftwards, and a drawing measured by its
          // anchor claims a width it does not take and then runs off the paper
          // it is placed on.
          final w = text.length * heightMm * 0.7;
          final left = switch (align) {
            DxfAlign.right => at.x - w,
            DxfAlign.centre => at.x - w / 2,
            DxfAlign.left => at.x,
          };
          take(left, at.y);
          take(left + w, at.y + heightMm);
        case DxfDimension(
          :final a,
          :final b,
          :final axis,
          :final lineAtMm,
          :final textHeightMm,
          :final textOverride,
          :final measuredMm,
        ):
          take(a.x, a.y);
          take(b.x, b.y);
          var lineMidX = (a.x + b.x) / 2, lineMidY = (a.y + b.y) / 2;
          if (axis == DxfDimAxis.x) {
            take(a.x, lineAtMm);
            take(b.x, lineAtMm);
            lineMidY = lineAtMm;
          } else if (axis == DxfDimAxis.y) {
            take(lineAtMm, a.y);
            take(lineAtMm, b.y);
            lineMidX = lineAtMm;
          }
          if (!includeText) continue;
          // The number the dimension prints sits above its line, and a set that
          // places a caption against the box the lines make writes it across
          // the number: the words are part of the drawing's extent.
          final label = textOverride ?? dimText(measuredMm);
          final lw = label.length * textHeightMm * 0.7;
          take(lineMidX - lw / 2, lineMidY);
          take(lineMidX + lw / 2, lineMidY + textHeightMm * 1.6);
      }
    }
    if (minX == double.infinity) {
      return (minX: 0, minY: 0, maxX: 100, maxY: 100);
    }
    return (minX: minX, minY: minY, maxX: maxX, maxY: maxY);
  }

  /// One block per dimension, named *D1, *D2 ... in the order they appear.
  List<DxfDimension> _dimensionBlocks() =>
      entities.whereType<DxfDimension>().toList();
}

/// Writes the sections. Kept apart from the drawing so the drawing has no
/// group codes in it and the group codes are all in one place.
class _DxfBuilder {
  _DxfBuilder(
    this.title, {
    this.paperWidthMm = 420,
    this.paperHeightMm = 297,
    this.plotScale = 100,
  });

  final String title;

  /// The paper the Layout is set to, and the scale its viewport opens at.
  final double paperWidthMm;
  final double paperHeightMm;
  final double plotScale;
  final StringBuffer _out = StringBuffer();

  /// Handles are unique inside the file. They start above the small fixed
  /// handles the tables and the dimension blocks reserve (up to 0xFF), so a
  /// generated handle can never collide with a reserved one.
  int _handle = 0x1000;

  String _h() => (_handle++).toRadixString(16).toUpperCase();

  /// The handles the dimension blocks were given, in the order the dimension
  /// entities appear. They come from the same counter as every other handle in
  /// the file, so two things in one file can never be handed the same number:
  /// the earlier version reserved fixed ranges, and a sheet with more than
  /// sixteen dimensions ran one range into the next.
  final List<String> _dimRecords = [];
  final List<String> _dimHeaders = [];

  /// A group code and its value. Codes are right-aligned in three columns, the
  /// way AutoCAD's own files write them.
  /// A printed line width as the code the DXF's layer table carries:
  /// hundredths of a millimetre, snapped to the widths AutoCAD's own table
  /// offers. Null keeps -3, the drawing's default width.
  static int _lineWeightCode(double? mm) {
    if (mm == null || mm <= 0) return -3;
    const table = [
      0,
      5,
      9,
      13,
      15,
      18,
      20,
      25,
      30,
      35,
      40,
      50,
      53,
      60,
      70,
      80,
      90,
      100,
      106,
      120,
      140,
      158,
      200,
      211,
    ];
    final want = (mm * 100).round();
    var best = table.first;
    for (final v in table) {
      if ((v - want).abs() < (best - want).abs()) best = v;
    }
    return best;
  }

  void _g(int code, Object value) {
    _out
      ..writeln(code.toString().padLeft(3))
      ..writeln(value);
  }

  void _d(int code, double v) {
    if (v == v.roundToDouble() && v.abs() < 1e15) {
      _g(code, v.toStringAsFixed(1));
    } else {
      _g(code, v.toStringAsFixed(6));
    }
  }

  void _p(int base, double x, double y, [double z = 0]) {
    _d(base + 0, x);
    _d(base + 10, y);
    _d(base + 20, z);
  }

  void header({
    required List<DxfLayer> layers,
    required ({double minX, double minY, double maxX, double maxY}) extent,
  }) {
    _g(0, 'SECTION');
    _g(2, 'HEADER');
    _g(9, r'$ACADVER');
    _g(1, 'AC1021');
    _g(9, r'$DWGCODEPAGE');
    _g(3, 'ANSI_1252');
    _g(9, r'$INSUNITS');
    _g(70, kDxfMillimetres);
    _g(9, r'$MEASUREMENT');
    _g(70, 1);
    _g(9, r'$LUNITS');
    _g(70, 2);
    _g(9, r'$LUPREC');
    _g(70, 2);
    _g(9, r'$LTSCALE');
    _d(40, 1.0);
    _g(9, r'$TEXTSIZE');
    _d(40, 120.0);
    _g(9, r'$TEXTSTYLE');
    _g(7, 'Standard');
    _g(9, r'$CLAYER');
    _g(8, '0');
    _g(9, r'$DIMSTYLE');
    _g(2, 'Standard');
    // The dimension variables, so a dimension drawn here prints in millimetres
    // with no unit suffix, at a size that can be read on an A3 plot.
    _g(9, r'$DIMSCALE');
    _d(40, 1.0);
    // The annotation sizes are set for the scale these sheets are plotted at,
    // 1:50: a 120 mm text is 2.4 mm on paper and a 50 mm arrow is 1 mm. A
    // drawing left at AutoCAD's 2.5 mm defaults prints as a smudge at 1:50,
    // and a shop drawing is read on paper.
    _g(9, r'$DIMASZ');
    _d(40, 50.0);
    _g(9, r'$DIMTXT');
    _d(40, 120.0);
    _g(9, r'$DIMEXE');
    _d(40, 18.0);
    _g(9, r'$DIMEXO');
    _d(40, 25.0);
    _g(9, r'$DIMGAP');
    _d(40, 20.0);
    _g(9, r'$DIMDEC');
    _g(70, 0);
    _g(9, r'$DIMZIN');
    _g(70, 8);
    _g(9, r'$DIMLFAC');
    _d(40, 1.0);
    _g(9, r'$DIMLUNIT');
    _g(70, 2);
    _g(9, r'$EXTMIN');
    _p(10, extent.minX, extent.minY);
    _g(9, r'$EXTMAX');
    _p(10, extent.maxX, extent.maxY);
    _g(9, r'$LIMMIN');
    _p(10, extent.minX, extent.minY);
    _g(9, r'$LIMMAX');
    _p(10, extent.maxX, extent.maxY);
    _g(0, 'ENDSEC');
  }

  void classes() {
    // No custom classes: every entity here is a stock one. The section is still
    // written, because a reader that expects it should find it empty rather
    // than missing.
    _g(0, 'SECTION');
    _g(2, 'CLASSES');
    _g(0, 'ENDSEC');
  }

  // Handles for the fixed tables, kept so a record can point at its table.
  static const _vportTable = '8';
  static const _ltypeTable = '2';
  static const _layerTable = '1';
  static const _styleTable = '5';
  static const _viewTable = '7';
  static const _ucsTable = '6';
  static const _appidTable = '3';
  static const _dimstyleTable = '4';
  static const _blockRecordTable = '9';
  static const _modelSpaceRecord = '17';
  static const _paperSpaceRecord = '1B';
  static const _layoutDictionary = 'D';

  void tables({
    required List<DxfLayer> layers,
    required List<DxfDimension> dimensionBlocks,
  }) {
    _g(0, 'SECTION');
    _g(2, 'TABLES');

    // VPORT: one active viewport, looking at the drawing from the top.
    _g(0, 'TABLE');
    _g(2, 'VPORT');
    _g(5, _vportTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, 1);
    _g(0, 'VPORT');
    _g(5, _h());
    _g(330, _vportTable);
    _g(100, 'AcDbSymbolTableRecord');
    _g(100, 'AcDbViewportTableRecord');
    _g(2, '*Active');
    _g(70, 0);
    _p(10, 0, 0);
    _p(11, 1, 1);
    _p(12, 0, 0);
    _p(13, 0, 0);
    _p(14, 10, 10);
    _p(15, 10, 10);
    _p(16, 0, 0, 1);
    _p(17, 0, 0);
    _d(40, 1000);
    _d(41, 1.34);
    _d(42, 50);
    _d(43, 0);
    _d(44, 0);
    _d(50, 0);
    _d(51, 0);
    _g(71, 0);
    _g(72, 1000);
    _g(73, 1);
    _g(74, 3);
    _g(75, 0);
    _g(76, 0);
    _g(77, 0);
    _g(78, 0);
    _g(281, 0);
    _g(65, 0);
    _d(146, 0);
    _g(0, 'ENDTAB');

    // LTYPE: the three every file must carry.
    _g(0, 'TABLE');
    _g(2, 'LTYPE');
    _g(5, _ltypeTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, 5);
    for (final name in ['ByBlock', 'ByLayer', 'Continuous']) {
      _g(0, 'LTYPE');
      _g(5, _h());
      _g(330, _ltypeTable);
      _g(100, 'AcDbSymbolTableRecord');
      _g(100, 'AcDbLinetypeTableRecord');
      _g(2, name);
      _g(70, 0);
      _g(3, '');
      _g(72, 65);
      _g(73, 0);
      _d(40, 0);
    }
    // The two patterns the drawings use, with their own dash lengths so the
    // dashes look the same on every machine: DASHED for a hidden edge, HIDDEN
    // for a line above the cut, which is drawn lighter and shorter.
    for (final pattern in const [
      (name: 'DASHED', description: 'Dashed __ __ __', dashes: [12.0, -6.0]),
      (name: 'HIDDEN', description: 'Hidden _ _ _', dashes: [6.0, -3.0]),
    ]) {
      _g(0, 'LTYPE');
      _g(5, _h());
      _g(330, _ltypeTable);
      _g(100, 'AcDbSymbolTableRecord');
      _g(100, 'AcDbLinetypeTableRecord');
      _g(2, pattern.name);
      _g(70, 0);
      _g(3, pattern.description);
      _g(72, 65);
      _g(73, pattern.dashes.length);
      _d(40, pattern.dashes.fold<double>(0, (a, b) => a + b.abs()));
      for (final d in pattern.dashes) {
        _d(49, d);
      }
    }
    _g(0, 'ENDTAB');

    // LAYER: one record per layer, with its colour.
    _g(0, 'TABLE');
    _g(2, 'LAYER');
    _g(5, _layerTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, layers.length + 1);
    for (final l in [const DxfLayer('Defpoints', 7), ...layers]) {
      _g(0, 'LAYER');
      _g(5, _h());
      _g(330, _layerTable);
      _g(100, 'AcDbSymbolTableRecord');
      _g(100, 'AcDbLayerTableRecord');
      _g(2, l.name);
      _g(70, 0);
      _g(62, l.color);
      // 420 is the layer's true colour: AutoCAD plots it in preference to 62,
      // so the shade on paper is the one this file asked for.
      if (l.trueColor != null) _g(420, l.trueColor!);
      _g(6, l.lineType);
      if (l.name == 'Defpoints') _g(290, 0);
      _g(370, _lineWeightCode(l.lineWeightMm));
      _g(390, 'F'); // the default plot style handle, written below
    }
    _g(0, 'ENDTAB');

    // STYLE: the text style every file must carry. txt.shx is the font AutoCAD
    // has shipped since R12, so a machine that has never installed a font still
    // prints the drawing.
    _g(0, 'TABLE');
    _g(2, 'STYLE');
    _g(5, _styleTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, 1);
    _g(0, 'STYLE');
    _g(5, _h());
    _g(330, _styleTable);
    _g(100, 'AcDbSymbolTableRecord');
    _g(100, 'AcDbTextStyleTableRecord');
    _g(2, 'Standard');
    _g(70, 0);
    _d(40, 0);
    _d(41, 1);
    _d(50, 0);
    _g(71, 0);
    _d(42, 120);
    _g(3, 'txt');
    _g(4, '');
    _g(0, 'ENDTAB');

    // VIEW and UCS: empty tables, present because the format lists them.
    _g(0, 'TABLE');
    _g(2, 'VIEW');
    _g(5, _viewTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, 0);
    _g(0, 'ENDTAB');

    _g(0, 'TABLE');
    _g(2, 'UCS');
    _g(5, _ucsTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, 0);
    _g(0, 'ENDTAB');

    // APPID: ACAD, the one application every file registers.
    _g(0, 'TABLE');
    _g(2, 'APPID');
    _g(5, _appidTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, 1);
    _g(0, 'APPID');
    _g(5, _h());
    _g(330, _appidTable);
    _g(100, 'AcDbSymbolTableRecord');
    _g(100, 'AcDbRegAppTableRecord');
    _g(2, 'ACAD');
    _g(70, 0);
    _g(0, 'ENDTAB');

    // DIMSTYLE: Standard, in millimetres, with the arrow and text sizes the
    // header declares.
    _g(0, 'TABLE');
    _g(2, 'DIMSTYLE');
    _g(5, _dimstyleTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, 1);
    _g(100, 'AcDbDimStyleTable');
    _g(0, 'DIMSTYLE');
    _g(105, _h());
    _g(330, _dimstyleTable);
    _g(100, 'AcDbSymbolTableRecord');
    _g(100, 'AcDbDimStyleTableRecord');
    _g(2, 'Standard');
    _g(70, 0);
    _g(3, '');
    _g(4, '');
    _d(40, 1);
    _d(41, 50);
    _d(42, 25);
    _d(43, 150);
    _d(44, 30);
    _d(45, 0);
    _d(46, 0);
    _d(47, 0);
    _d(48, 0);
    _d(140, 120);
    _d(141, 120);
    _d(142, 0);
    _d(143, 1);
    _d(144, 1);
    _d(145, 0);
    _d(146, 1);
    _d(147, 20);
    _d(148, 0);
    _g(71, 0);
    _g(72, 0);
    _g(73, 0);
    _g(74, 0);
    _g(75, 0);
    _g(76, 0);
    _g(77, 1);
    _g(78, 8);
    _g(79, 0);
    _g(170, 0);
    _g(171, 3);
    _g(172, 1);
    _g(173, 0);
    _g(174, 0);
    _g(175, 0);
    _g(176, 0);
    _g(177, 0);
    _g(178, 0);
    _g(179, 2);
    _g(271, 2);
    _g(272, 2);
    _g(273, 2);
    _g(274, 3);
    _g(275, 0);
    _g(276, 0);
    _g(277, 2);
    _g(278, 44);
    _g(279, 0);
    _g(280, 0);
    _g(281, 0);
    _g(282, 0);
    _g(283, 0);
    _g(284, 8);
    _g(285, 0);
    _g(286, 0);
    _g(288, 0);
    _g(289, 3);
    _g(371, -2);
    _g(372, -2);
    _g(0, 'ENDTAB');

    // BLOCK_RECORD: the model space, the paper space, and one per dimension.
    _g(0, 'TABLE');
    _g(2, 'BLOCK_RECORD');
    _g(5, _blockRecordTable);
    _g(330, '0');
    _g(100, 'AcDbSymbolTable');
    _g(70, 2 + dimensionBlocks.length);
    _g(0, 'BLOCK_RECORD');
    _g(5, _modelSpaceRecord);
    _g(330, _blockRecordTable);
    _g(100, 'AcDbSymbolTableRecord');
    _g(100, 'AcDbBlockTableRecord');
    _g(2, '*Model_Space');
    _g(340, '0');
    _g(0, 'BLOCK_RECORD');
    _g(5, _paperSpaceRecord);
    _g(330, _blockRecordTable);
    _g(100, 'AcDbSymbolTableRecord');
    _g(100, 'AcDbBlockTableRecord');
    _g(2, '*Paper_Space');
    _g(340, '0');
    for (var i = 0; i < dimensionBlocks.length; i++) {
      final record = _h();
      _dimRecords.add(record);
      _g(0, 'BLOCK_RECORD');
      _g(5, record);
      _g(330, _blockRecordTable);
      _g(100, 'AcDbSymbolTableRecord');
      _g(100, 'AcDbBlockTableRecord');
      _g(2, _dimBlockName(i));
      _g(340, '0');
    }
    _g(0, 'ENDTAB');

    _g(0, 'ENDSEC');
  }

  static String _dimBlockName(int i) => '*D${i + 1}';

  void blocks(List<DxfDimension> dims) {
    _g(0, 'SECTION');
    _g(2, 'BLOCKS');

    _g(0, 'BLOCK');
    _g(5, _h());
    _g(330, _modelSpaceRecord);
    _g(100, 'AcDbEntity');
    _g(8, '0');
    _g(100, 'AcDbBlockBegin');
    _g(2, '*Model_Space');
    _g(70, 0);
    _p(10, 0, 0);
    _g(3, '*Model_Space');
    _g(1, '');
    _g(0, 'ENDBLK');
    _g(5, _h());
    _g(330, _modelSpaceRecord);
    _g(100, 'AcDbEntity');
    _g(8, '0');
    _g(100, 'AcDbBlockEnd');

    _g(0, 'BLOCK');
    _g(5, _h());
    _g(330, _paperSpaceRecord);
    _g(100, 'AcDbEntity');
    _g(8, '0');
    _g(100, 'AcDbBlockBegin');
    _g(2, '*Paper_Space');
    _g(70, 0);
    _p(10, 0, 0);
    _g(3, '*Paper_Space');
    _g(1, '');
    _g(0, 'ENDBLK');
    _g(5, _h());
    _g(330, _paperSpaceRecord);
    _g(100, 'AcDbEntity');
    _g(8, '0');
    _g(100, 'AcDbBlockEnd');

    for (var i = 0; i < dims.length; i++) {
      _dimensionBlock(i, dims[i]);
    }
    _g(0, 'ENDSEC');
  }

  /// The graphics of one dimension, in the block AutoCAD shows until it
  /// regenerates the dimension itself.
  void _dimensionBlock(int i, DxfDimension dim) {
    final record = _dimRecords[i];
    final header = _h();
    _dimHeaders.add(header);
    _g(0, 'BLOCK');
    _g(5, header);
    _g(330, record);
    _g(100, 'AcDbEntity');
    _g(8, dim.layer);
    _g(100, 'AcDbBlockBegin');
    _g(2, _dimBlockName(i));
    _g(70, 0);
    _p(10, 0, 0);
    _g(3, _dimBlockName(i));
    _g(1, '');

    final g = _dimGeometry(dim);
    for (final e in g) {
      _entity(e, owner: record);
    }

    _g(0, 'ENDBLK');
    _g(5, _h());
    _g(330, record);
    _g(100, 'AcDbEntity');
    _g(8, dim.layer);
    _g(100, 'AcDbBlockEnd');
  }

  /// Where a dimension's lines, arrows and text go, worked out once so the
  /// block and the measurement cannot disagree.
  List<DxfEntity> _dimGeometry(DxfDimension dim) {
    final out = <DxfEntity>[];
    final a = dim.a, b = dim.b;
    final arrow = dim.arrowMm;
    final textH = dim.textHeightMm;

    late DxfPoint a1, b1; // the points on the dimension line
    var angle = 0.0;

    switch (dim.axis) {
      case DxfDimAxis.x:
        a1 = DxfPoint(a.x, dim.lineAtMm);
        b1 = DxfPoint(b.x, dim.lineAtMm);
        angle = 0;
      case DxfDimAxis.y:
        a1 = DxfPoint(dim.lineAtMm, a.y);
        b1 = DxfPoint(dim.lineAtMm, b.y);
        angle = 90;
      case DxfDimAxis.aligned:
        final dx = b.x - a.x, dy = b.y - a.y;
        final len = math.sqrt(dx * dx + dy * dy);
        angle = math.atan2(dy, dx) * 180 / math.pi;
        // The perpendicular, to push the line out by lineAtMm.
        final nx = len == 0 ? 0.0 : -dy / len;
        final ny = len == 0 ? 0.0 : dx / len;
        a1 = DxfPoint(a.x + nx * dim.lineAtMm, a.y + ny * dim.lineAtMm);
        b1 = DxfPoint(b.x + nx * dim.lineAtMm, b.y + ny * dim.lineAtMm);
    }

    // The extension lines, from the measured points to just past the dimension
    // line.
    void extension(DxfPoint from, DxfPoint to) {
      final dx = to.x - from.x, dy = to.y - from.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len == 0) return;
      final overshoot = 8.0;
      out.add(
        DxfLine(
          from,
          DxfPoint(to.x + dx / len * overshoot, to.y + dy / len * overshoot),
          layer: dim.layer,
        ),
      );
    }

    extension(a, a1);
    extension(b, b1);
    out.add(DxfLine(a1, b1, layer: dim.layer));

    // The arrowheads, pointing outwards along the dimension line.
    final dx = b1.x - a1.x, dy = b1.y - a1.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len > 0) {
      final ux = dx / len, uy = dy / len;
      final px = -uy, py = ux;
      void arrowAt(DxfPoint tip, double sx, double sy) {
        out.add(
          DxfSolid(
            tip,
            DxfPoint(tip.x + sx * arrow, tip.y + sy * arrow),
            DxfPoint(
              tip.x + sx * arrow + px * arrow / 6,
              tip.y + sy * arrow + py * arrow / 6,
            ),
            layer: dim.layer,
          ),
        );
      }

      arrowAt(a1, ux, uy);
      arrowAt(b1, -ux, -uy);
    }

    // The text, at the middle of the dimension line, above it.
    final label = dim.textOverride ?? _mm(dim.measuredMm);
    final mid = DxfPoint((a1.x + b1.x) / 2, (a1.y + b1.y) / 2);
    final normal = DxfPoint(-(b1.y - a1.y), b1.x - a1.x);
    final nlen = math.sqrt(normal.x * normal.x + normal.y * normal.y);
    final off = nlen == 0
        ? const DxfPoint(0, 1)
        : DxfPoint(normal.x / nlen, normal.y / nlen);
    var rot = angle;
    // Keep the text upright: a dimension reading bottom-to-top is turned over
    // so it can be read from the left or the bottom of the sheet.
    if (rot > 90.0001) rot -= 180;
    if (rot < -90.0001) rot += 180;
    final side = dim.textOutside ? DxfPoint(-off.x, -off.y) : off;
    out.add(
      DxfText(
        label,
        at: DxfPoint(
          mid.x + side.x * (textH * 1.05 + 20),
          mid.y + side.y * (textH * 1.05 + 20),
        ),
        heightMm: textH,
        layer: dim.layer,
        rotationDeg: rot,
        align: DxfAlign.centre,
      ),
    );
    return out;
  }

  void entities(
    List<DxfEntity> list,
    List<DxfDimension> dims, {
    required ({double minX, double minY, double maxX, double maxY}) extent,
  }) {
    _g(0, 'SECTION');
    _g(2, 'ENTITIES');
    var dimIndex = 0;
    for (final e in list) {
      if (e is DxfDimension) {
        _dimensionEntity(dimIndex, e);
        dimIndex++;
      } else {
        _entity(e, owner: _modelSpaceRecord);
      }
    }
    _paperViewport(extent);
    _g(0, 'ENDSEC');
  }

  /// The viewport on the paper: the window through which the Layout shows the
  /// drawing, opened at the sheet's own scale.
  ///
  /// A Layout with no viewport is a blank sheet, and that is what these files
  /// were: a man opened the DXF, switched to Layout1 to print, and got white
  /// paper. The viewport covers the whole paper and looks at the drawing's own
  /// centre, at 1:[plotScale], so the paper is the sheet and Plot needs no
  /// setting up.
  void _paperViewport(
    ({double minX, double minY, double maxX, double maxY}) extent,
  ) {
    final cx = paperWidthMm / 2, cy = paperHeightMm / 2;
    final dx = (extent.minX + extent.maxX) / 2;
    final dy = (extent.minY + extent.maxY) / 2;
    // The window is the paper's own height at the sheet's scale, unless the
    // drawing is taller than that (a whole set stacked in one file), in which
    // case it opens on the whole thing rather than on its middle.
    final drawnH = extent.maxY - extent.minY;
    final viewH = math.max(paperHeightMm * plotScale, drawnH);
    _g(0, 'VIEWPORT');
    _g(5, _h());
    _g(330, _paperSpaceRecord);
    _g(100, 'AcDbEntity');
    _g(67, 1);
    _g(8, '0');
    _g(100, 'AcDbViewport');
    _p(10, cx, cy);
    _d(40, paperWidthMm);
    _d(41, paperHeightMm);
    _g(68, 2);
    _g(69, 3);
    _p(12, dx, dy);
    _p(13, 0, 0);
    _p(14, 10, 10);
    _p(15, 10, 10);
    _p(16, 0, 0, 1);
    _p(17, 0, 0);
    _d(42, 50);
    _d(43, 0);
    _d(44, 0);
    _d(45, viewH);
    _d(50, 0);
    _d(51, 0);
    _g(72, 100);
    _g(90, 0);
    _g(1, '');
    _g(281, 0);
    _g(71, 0);
    _g(74, 0);
    _p(110, 0, 0);
    _p(111, 1, 0);
    _p(112, 0, 1);
    _g(79, 0);
    _d(146, 0);
    _g(282, 0);
  }

  void _dimensionEntity(int i, DxfDimension dim) {
    final a = dim.a, b = dim.b;
    late DxfPoint a1, b1;
    var angle = 0.0;
    switch (dim.axis) {
      case DxfDimAxis.x:
        a1 = DxfPoint(a.x, dim.lineAtMm);
        b1 = DxfPoint(b.x, dim.lineAtMm);
        angle = 0;
      case DxfDimAxis.y:
        a1 = DxfPoint(dim.lineAtMm, a.y);
        b1 = DxfPoint(dim.lineAtMm, b.y);
        angle = 90;
      case DxfDimAxis.aligned:
        final dx = b.x - a.x, dy = b.y - a.y;
        final len = math.sqrt(dx * dx + dy * dy);
        angle = math.atan2(dy, dx) * 180 / math.pi;
        final nx = len == 0 ? 0.0 : -dy / len;
        final ny = len == 0 ? 0.0 : dx / len;
        a1 = DxfPoint(a.x + nx * dim.lineAtMm, a.y + ny * dim.lineAtMm);
        b1 = DxfPoint(b.x + nx * dim.lineAtMm, b.y + ny * dim.lineAtMm);
    }
    // The text midpoint, above the dimension line by the same amount the block
    // draws it: AutoCAD regenerates a dimension from this point, and a point on
    // the line puts the number through the line.
    final midLine = DxfPoint((a1.x + b1.x) / 2, (a1.y + b1.y) / 2);
    final nx = -(b1.y - a1.y), ny = b1.x - a1.x;
    final nlen = math.sqrt(nx * nx + ny * ny);
    final off = nlen == 0
        ? const DxfPoint(0, 1)
        : DxfPoint(nx / nlen, ny / nlen);
    final side = dim.textOutside ? DxfPoint(-off.x, -off.y) : off;
    final mid = DxfPoint(
      midLine.x + side.x * (dim.textHeightMm * 1.05 + 20),
      midLine.y + side.y * (dim.textHeightMm * 1.05 + 20),
    );

    _g(0, 'DIMENSION');
    _g(5, _h());
    _g(330, _modelSpaceRecord);
    _g(100, 'AcDbEntity');
    _g(8, dim.layer);
    if (dim.lineType != null) _g(6, dim.lineType!);
    _g(100, 'AcDbDimension');
    _g(2, _dimBlockName(i));
    _g(3, 'Standard');
    _p(10, midLine.x, midLine.y);
    _p(11, mid.x, mid.y);
    // 32 = the block is referenced, 64 = the dimension is "ordinate"? No: 0 is
    // rotated/linear and 1 aligned, plus 32 for the block reference.
    _g(70, (dim.axis == DxfDimAxis.aligned ? 1 : 0) + 32);
    _g(71, 5);
    _g(1, dim.textOverride ?? '<>');
    _g(100, 'AcDbAlignedDimension');
    _p(13, a.x, a.y);
    _p(14, b.x, b.y);
    _d(50, angle);
    _g(100, 'AcDbRotatedDimension');
  }

  void _entity(DxfEntity e, {required String owner}) {
    switch (e) {
      case DxfLine(:final a, :final b, :final layer):
        _g(0, 'LINE');
        _g(5, _h());
        _g(330, owner);
        _g(100, 'AcDbEntity');
        _g(8, layer);
        if (e.lineType != null) _g(6, e.lineType!);
        _g(100, 'AcDbLine');
        _p(10, a.x, a.y);
        _p(11, b.x, b.y);
      case DxfPolyline(:final points, :final closed, :final layer):
        _g(0, 'LWPOLYLINE');
        _g(5, _h());
        _g(330, owner);
        _g(100, 'AcDbEntity');
        _g(8, layer);
        if (e.lineType != null) _g(6, e.lineType!);
        _g(100, 'AcDbPolyline');
        _g(90, points.length);
        _g(70, closed ? 1 : 0);
        _d(43, 0);
        for (final p in points) {
          _d(10, p.x);
          _d(20, p.y);
        }
      case DxfCircle(:final centre, :final radiusMm, :final layer):
        _g(0, 'CIRCLE');
        _g(5, _h());
        _g(330, owner);
        _g(100, 'AcDbEntity');
        _g(8, layer);
        if (e.lineType != null) _g(6, e.lineType!);
        _g(100, 'AcDbCircle');
        _p(10, centre.x, centre.y);
        _d(40, radiusMm);
      case DxfArc(
        :final centre,
        :final radiusMm,
        :final startDeg,
        :final endDeg,
        :final layer,
      ):
        _g(0, 'ARC');
        _g(5, _h());
        _g(330, owner);
        _g(100, 'AcDbEntity');
        _g(8, layer);
        if (e.lineType != null) _g(6, e.lineType!);
        _g(100, 'AcDbCircle');
        _p(10, centre.x, centre.y);
        _d(40, radiusMm);
        _g(100, 'AcDbArc');
        _d(50, startDeg);
        _d(51, endDeg);
      case DxfSolid(:final a, :final b, :final c, :final d, :final layer):
        _g(0, 'SOLID');
        _g(5, _h());
        _g(330, owner);
        _g(100, 'AcDbEntity');
        _g(8, layer);
        if (e.lineType != null) _g(6, e.lineType!);
        _g(100, 'AcDbTrace');
        _p(10, a.x, a.y);
        _p(11, b.x, b.y);
        _p(12, c.x, c.y);
        final fourth = d ?? c;
        _p(13, fourth.x, fourth.y);
      case DxfText(
        :final text,
        :final at,
        :final heightMm,
        :final rotationDeg,
        :final align,
        :final layer,
      ):
        _g(0, 'TEXT');
        _g(5, _h());
        _g(330, owner);
        _g(100, 'AcDbEntity');
        _g(8, layer);
        if (e.lineType != null) _g(6, e.lineType!);
        _g(100, 'AcDbText');
        _p(10, at.x, at.y);
        _d(40, heightMm);
        _g(1, text);
        _d(50, rotationDeg);
        _g(7, 'Standard');
        _g(72, switch (align) {
          DxfAlign.left => 0,
          DxfAlign.centre => 1,
          DxfAlign.right => 2,
        });
        _p(11, at.x, at.y);
        _g(100, 'AcDbText');
        _g(73, 0);
      case DxfDimension():
        // Dimensions are written by _dimensionEntity, which needs the index of
        // the block they own. Reaching here is a programming error, and it is
        // loud rather than a silently missing dimension.
        throw StateError('a dimension must be written by _dimensionEntity');
    }
  }

  void objects() {
    final root = 'A';
    final groupDict = _h();
    final layoutDict = _layoutDictionary;
    final plotDict = 'F';
    final plotPlaceholder = '10';
    final layoutModel = _h();
    final layoutPaper = _h();

    _g(0, 'SECTION');
    _g(2, 'OBJECTS');
    _g(0, 'DICTIONARY');
    _g(5, root);
    _g(330, '0');
    _g(100, 'AcDbDictionary');
    _g(281, 1);
    _g(3, 'ACAD_GROUP');
    _g(350, groupDict);
    _g(3, 'ACAD_LAYOUT');
    _g(350, layoutDict);
    _g(3, 'ACAD_PLOTSTYLENAME');
    _g(350, plotDict);

    _g(0, 'DICTIONARY');
    _g(5, groupDict);
    _g(330, root);
    _g(100, 'AcDbDictionary');
    _g(281, 1);

    _g(0, 'DICTIONARY');
    _g(5, layoutDict);
    _g(330, root);
    _g(100, 'AcDbDictionary');
    _g(281, 1);
    _g(3, 'Model');
    _g(350, layoutModel);
    _g(3, 'Layout1');
    _g(350, layoutPaper);

    _g(0, 'ACDBDICTIONARYWDFLT');
    _g(5, plotDict);
    _g(330, root);
    _g(100, 'AcDbDictionary');
    _g(281, 1);
    _g(3, 'Normal');
    _g(350, plotPlaceholder);
    _g(100, 'AcDbDictionaryWithDefault');
    _g(340, plotPlaceholder);

    _g(0, 'ACDBPLACEHOLDER');
    _g(5, plotPlaceholder);
    _g(330, plotDict);

    _layout(layoutModel, 'Model', 1, _modelSpaceRecord);
    _layout(layoutPaper, 'Layout1', 0, _paperSpaceRecord);

    _g(0, 'ENDSEC');
  }

  void _layout(String handle, String name, int tabOrder, String blockRecord) {
    final paperName = paperWidthMm > 500
        ? 'A2'
        : (paperWidthMm > 400 ? 'A3' : 'A4');
    _g(0, 'LAYOUT');
    _g(5, handle);
    _g(330, _layoutDictionary);
    _g(100, 'AcDbPlotSettings');
    _g(1, '');
    _g(4, paperName);
    _g(6, '');
    _d(40, 7.5);
    _d(41, 20);
    _d(42, 7.5);
    _d(43, 20);
    _d(44, paperWidthMm);
    _d(45, paperHeightMm);
    _d(46, 0);
    _d(47, 0);
    _d(48, 0);
    _d(49, 0);
    _d(140, 0);
    _d(141, 0);
    _d(142, 1);
    _d(143, 1);
    _g(70, 1024);
    _g(72, 1);
    _g(73, 0);
    _g(74, 5);
    _g(7, '');
    _g(75, 16);
    _g(76, 0);
    _g(77, 2);
    _g(78, 300);
    _d(147, 1);
    _d(148, 0);
    _d(149, 0);
    _g(100, 'AcDbLayout');
    _g(1, name);
    _g(70, 1);
    _g(71, tabOrder);
    _p(10, 0, 0);
    _p(11, paperWidthMm, paperHeightMm);
    _p(12, 0, 0);
    _d(32, 0);
    _d(14, 1e20);
    _d(24, 1e20);
    _d(34, 1e20);
    _d(15, -1e20);
    _d(25, -1e20);
    _d(35, -1e20);
    _d(146, 0);
    _p(13, 0, 0);
    _p(16, 1, 0, 1);
    _p(17, 0, 1);
    // One viewport on the paper, and it is the sheet: without it the Layout
    // opens as a blank page and Plot prints white. The model tab carries a
    // viewport as well - AutoCAD's own files always have one there - so the
    // count is one for either layout.
    _g(76, 1);
    _g(330, blockRecord);
  }

  String finish() {
    _g(0, 'EOF');
    return _out.toString();
  }
}

/// A length as a dimension prints it: whole millimetres, no decimals, no unit
/// suffix, because the drawing's unit is the millimetre and a suffix on every
/// number is noise on a shop drawing.
String _mm(double v) => dimText(v);

/// The bytes of a drawing, ready to write to a file. UTF-8, because the file
/// says AC1021 and every reader of AC1021 reads UTF-8.
List<int> dxfBytes(DxfDocument doc) => utf8.encode(doc.toDxf());
