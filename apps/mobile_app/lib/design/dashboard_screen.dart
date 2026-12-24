import 'package:flutter/material.dart';

import 'material_tokens.dart';
import 'tokens.dart';

/// The dashboard's first slice: the sidebar, the top bar and the six material
/// cards on the project's own numbers.
///
/// Built behind `DASHBOARD_ONLY` so it can be rendered and photographed from a
/// real build before it replaces the home screen: a screen that exists only in
/// a test has never been seen by anyone, and a test's font draws a different
/// picture from the one the phone shows.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.concreteM3,
    required this.steelKg,
    required this.formworkM2,
    required this.footings,
  });

  final double concreteM3;
  final double steelKg;
  final double formworkM2;
  final int footings;

  static const bool enabled = bool.fromEnvironment('DASHBOARD_ONLY');

  static const _groups = ['DESIGN', 'DRAWINGS', 'PROJECT'];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final note = '$footings footings, from the engine';
    final cards = <Widget>[
      MaterialCard(
        name: 'Concrete',
        colour: MaterialTokens.concrete,
        icon: Icons.view_in_ar_outlined,
        value: concreteM3,
        secondary: steelKg > 0 && concreteM3 > 0
            ? '${(steelKg / concreteM3).toStringAsFixed(1)} kg steel / m³'
            : null,
        unit: 'm³',
        note: note,
        width: 358,
      ),
      MaterialCard(
        name: 'Steel',
        colour: MaterialTokens.steel,
        icon: Icons.blur_on_outlined,
        value: steelKg,
        secondary: concreteM3 > 0
            ? '${(steelKg / concreteM3).toStringAsFixed(1)} kg / m³ concrete'
            : null,
        unit: 'kg',
        note: note,
        width: 358,
      ),
      MaterialCard(
        name: 'Formwork',
        colour: MaterialTokens.formwork,
        icon: Icons.dashboard_customize_outlined,
        value: formworkM2,
        secondary: concreteM3 > 0
            ? '${(formworkM2 / concreteM3).toStringAsFixed(2)} m² / m³ concrete'
            : null,
        unit: 'm²',
        note: note,
        width: 358,
      ),
      MaterialCard(
        name: 'Excavation',
        colour: MaterialTokens.excavation,
        icon: Icons.terrain_outlined,
        value: null,
        unit: 'm³',
        note: 'not computed',
        width: 358,
      ),
      MaterialCard(
        name: 'Aggregate',
        colour: MaterialTokens.aggregate,
        icon: Icons.grain_outlined,
        value: null,
        unit: 'm³',
        note: 'not computed',
        width: 358,
      ),
      MaterialCard(
        name: 'Cement',
        colour: MaterialTokens.cement,
        icon: Icons.inventory_2_outlined,
        value: null,
        unit: 'kg',
        note: 'not computed',
        width: 358,
      ),
    ];
    return Scaffold(
      backgroundColor: p.ground,
      drawer: Drawer(
        width: 280,
        backgroundColor: p.ground,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            children: [
              Text(
                'ASTRUCT',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 22),
              for (final group in _groups) ...[
                Text(
                  group,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 9,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w700,
                    color: p.mutedDeep,
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 60,
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.hairline)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Builder(
                    builder: (ctx) => IconButton(
                      icon: Icon(Icons.menu, size: 18, color: p.ink),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Dashboard',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'REVIEW',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 9,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                      color: p.muted,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  for (final c in cards) ...[c, const SizedBox(height: 12)],
                  _EmptyPanel(
                    title: 'LIVE PLAN',
                    why: 'the plan editor is not wired into this screen yet',
                    colour: p.hairline,
                  ),
                  const SizedBox(height: 12),
                  _EmptyPanel(
                    title: 'CHECKS',
                    why: 'the checks table is not wired into this screen yet',
                    colour: p.hairline,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A panel that says what is missing instead of drawing an empty box.
class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.title,
    required this.why,
    required this.colour,
  });

  final String title;
  final String why;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 120,
      decoration: BoxDecoration(
        border: Border.all(color: colour),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 9,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
              color: p.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            why,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 9.5,
              color: p.mutedDeep,
            ),
          ),
        ],
      ),
    );
  }
}
