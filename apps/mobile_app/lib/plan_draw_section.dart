import 'package:flutter/material.dart';

import 'design/system/tokens.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'plan_editor.dart';
import 'wall_engine.dart';
import 'walls_store.dart';

/// The plan, drawn by hand, inside the plan tab.
///
/// The walls the project already holds are on the surface when it opens, and a
/// line he draws and calls a wall is written back to the same list the walls
/// screen reads: the plan is a second view of the data, not a second copy of
/// it. A column or a beam is not written yet - the grid places the columns -
/// and the section says so rather than pretending the line went somewhere.
class PlanDrawSection extends StatefulWidget {
  const PlanDrawSection({super.key, this.height = 220});

  final double height;

  @override
  State<PlanDrawSection> createState() => _PlanDrawSectionState();
}

class _PlanDrawSectionState extends State<PlanDrawSection> {
  /// The walls the project holds, as lines on the surface.
  List<PlanDrawnLine> _fromProject = const [];

  /// The lines he has drawn since the section opened.
  List<PlanDrawnLine> _drawn = const [];

  String? _note;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final walls = projectWalls() ?? const <WallInput>[];
    _fromProject = [
      for (final w in walls)
        if (w.x0 != null && w.y0 != null && w.x1 != null && w.y1 != null)
          PlanDrawnLine(
            a: Offset(w.x0!, w.y0!),
            b: Offset(w.x1!, w.y1!),
            kind: PlanLineKind.wall,
          ),
    ];
  }

  /// Writes the last line as a wall: the same row the walls screen designs,
  /// with the place it was drawn at and the defaults a new row starts with.
  void _writeWall() {
    final line = _drawn.isEmpty ? null : _drawn.last;
    if (line == null) return;
    final walls = projectWalls() ?? const <WallInput>[];
    final written = [...walls, wallFromLine(line, walls.length + 1)];
    saveWalls(written);
    // A write with no project open is a write nowhere, and the section says so
    // rather than reporting a wall that is not there.
    final after = projectWalls();
    if (after == null || after.length == walls.length) {
      setState(() {
        _note = tr('no project open: the wall was not written');
      });
      return;
    }
    setState(() {
      _drawn = const [];
      _note = trf('written as {0}, {1} m long', [
        wallFromLine(line, walls.length + 1).id,
        line.lengthM.toStringAsFixed(2),
      ]);
      _reload();
    });
  }

  void _notStored(PlanLineKind kind) {
    setState(() {
      _note = kind == PlanLineKind.column
          ? tr('the grid places the columns: a drawn column is not stored yet')
          : tr(
              'the beams run between the columns: a drawn beam is not stored yet',
            );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette.asPalette;
    final pending = _drawn.isEmpty ? null : _drawn.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: widget.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: p.textSecondary.withValues(alpha: 0.35),
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: PlanEditor(
                initial: _fromProject,
                onChanged: (lines) => setState(() => _drawn = lines),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (pending != null)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                trf('the line is {0} m: what is it?', [
                  pending.lengthM.toStringAsFixed(2),
                ]),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              _kindChip(p, tr('wall'), () => _writeWall()),
              _kindChip(p, tr('column'), () => _notStored(PlanLineKind.column)),
              _kindChip(p, tr('beam'), () => _notStored(PlanLineKind.beam)),
            ],
          )
        else
          Text(
            _note ??
                trf('{0} walls in this project, drawn above', [
                  '${_fromProject.length}',
                ]),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
        if (pending != null && _note != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _note!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _kindChip(Palette p, String label, VoidCallback tap) =>
      GestureDetector(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: p.textPrimary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.textPrimary.withValues(alpha: 0.25)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
        ),
      );
}

/// The wall a drawn line becomes: the row the walls screen designs, with the
/// place it was drawn at and the defaults a new row starts with. Its length is
/// the line's own, in millimetres, so the drawing and the design cannot
/// disagree about how long the wall is.
WallInput wallFromLine(PlanDrawnLine line, int n) => WallInput(
  id: 'W$n',
  x0: line.a.dx,
  y0: line.a.dy,
  x1: line.b.dx,
  y1: line.b.dy,
  t: 200,
  length: line.lengthM * 1000,
  height: 3000,
  lf: 3000,
  bracing: 1,
  support: 1,
  rhoPct: 0.6,
  puKn: 0,
  m2Knm: 0,
  m1Knm: 0,
  k: 0.8,
);
