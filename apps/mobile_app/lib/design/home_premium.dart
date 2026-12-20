// Home, on the splash's system: navy gradient ground, glass cards, a module
// grid where each tile carries its own gradient face, and a bottom bar.
//
// Honesty rules that survive the styling: a module that is not built is dimmed
// and says Not available, and the only verdict words on the screen are the
// sheet's.

import 'package:material_ui/material_ui.dart';

import '../beam_screen.dart';
import '../column_screen.dart';
import '../footing_screen.dart';
import '../pile_cap_screen.dart';
import '../slab_screen.dart';
import 'tokens.dart';

class HomePremium extends StatelessWidget {
  const HomePremium({super.key});

  static final List<_Module> _modules = [
    _Module('Beams', 'Flexure, shear, stirrups', Icons.horizontal_rule,
        const [Color(0xFF2F82FF), Color(0xFF1257D6)], (_) => const BeamScreen()),
    _Module('Slabs', 'Solid, flat, panel tables', Icons.grid_on,
        const [Color(0xFF3FA0FF), Color(0xFF1B62C9)], (_) => const SlabScreen()),
    _Module('Columns', 'Axial and biaxial', Icons.view_agenda_outlined,
        const [Color(0xFF4E7BFF), Color(0xFF2540B8)], (_) => const ColumnScreen()),
    _Module('Footings', 'Isolated footings', Icons.crop_square,
        const [Color(0xFF2E9BD6), Color(0xFF16618F)], (_) => const FootingScreen()),
    _Module('Pile cap', 'Caps and anchorage', Icons.apps,
        const [Color(0xFF3E86C9), Color(0xFF1D4E7A)], (_) => const PileCapScreen()),
    _Module('Steel', 'Steel structures', Icons.architecture,
        const [Color(0xFF3A4A5E), Color(0xFF1B2531)], null),
    _Module('Analysis', 'Frames and load cases', Icons.show_chart,
        const [Color(0xFF3A4A5E), Color(0xFF1B2531)], null),
    _Module('Reports', 'PDF and BOQ', Icons.description_outlined,
        const [Color(0xFF3A4A5E), Color(0xFF1B2531)], null),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MColors.navy950,
      bottomNavigationBar: const _Bar(),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF07172A), Color(0xFF0A1E33), Color(0xFF06121F)],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 32), children: [
            Row(children: [
              Image.asset('assets/brand/mark_small.png', width: 26, height: 26),
              const SizedBox(width: 10),
              const Text('Monsha',
                  style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.2)),
              const Spacer(),
              const Icon(Icons.settings_outlined, size: 20, color: Color(0xFF9FB3C8)),
            ]),
            const SizedBox(height: 20),
            _ProjectCard(),
            const SizedBox(height: 24),
            const Text('MODULES',
                style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 11,
                    letterSpacing: 2.4,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8CA0B8))),
            const SizedBox(height: 14),
            LayoutBuilder(builder: (context, c) {
              const gap = 14.0;
              final w = (c.maxWidth - gap) / 2;
              return Wrap(spacing: gap, runSpacing: gap, children: [
                for (final m in _modules) SizedBox(width: w, child: _Tile(module: m)),
              ]);
            }),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline, size: 16, color: Color(0xFFC77700)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN',
                    style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 10.5,
                        letterSpacing: 0.8,
                        height: 1.4,
                        color: Color(0xFFC7D4E4)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x1FFFFFFF), Color(0x05FFFFFF)],
        ),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 40, offset: const Offset(0, 18))],
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF06121F).withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(19),
        ),
        child: Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [Color(0xFF2F82FF), Color(0xFF1257D6)]),
            ),
            child: const Icon(Icons.folder_outlined, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
            Text('No project yet',
                style: TextStyle(
                    fontFamily: 'Manrope', fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
            SizedBox(height: 3),
            Text('ECP 203/2025',
                style: TextStyle(fontFamily: 'Manrope', fontSize: 11.5, color: Color(0xFF9FB3C8))),
          ]),
        ]),
      ),
    );
  }
}

class _Module {
  const _Module(this.title, this.subtitle, this.icon, this.gradient, this.builder);
  final String title, subtitle;
  final IconData icon;
  final List<Color> gradient;
  final WidgetBuilder? builder;
  bool get ready => builder != null;
}

class _Tile extends StatelessWidget {
  const _Tile({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) {
    final ready = module.ready;
    return Opacity(
      opacity: ready ? 1 : 0.5,
      child: GestureDetector(
        onTap: ready ? () => Navigator.of(context).push(MaterialPageRoute(builder: module.builder!)) : null,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white.withValues(alpha: 0.10), Colors.white.withValues(alpha: 0.03)],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 12))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: module.gradient),
                boxShadow: [BoxShadow(color: module.gradient.last.withValues(alpha: 0.5), blurRadius: 16, offset: const Offset(0, 8))],
                border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
              ),
              child: Icon(module.icon, color: Colors.white, size: 21),
            ),
            const SizedBox(height: 14),
            Text(module.title,
                style: const TextStyle(
                    fontFamily: 'Manrope', fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 3),
            Text(module.subtitle,
                maxLines: 2,
                style: const TextStyle(fontFamily: 'Manrope', fontSize: 11, height: 1.3, color: Color(0xFF9FB3C8))),
            if (!ready) ...[
              const SizedBox(height: 8),
              const Text('NOT AVAILABLE',
                  style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 9.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF8CA0B8))),
            ],
          ]),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF071322),
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: const [
            _BarItem(icon: Icons.home_rounded, label: 'Home', active: true),
            _BarItem(icon: Icons.folder_outlined, label: 'Projects'),
            _BarItem(icon: Icons.build_outlined, label: 'Tools'),
            _BarItem(icon: Icons.settings_outlined, label: 'Settings'),
          ]),
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({required this.icon, required this.label, this.active = false});
  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? MColors.blue500 : const Color(0xFF7C8FA6);
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 20, color: color),
      const SizedBox(height: 4),
      Text(label,
          style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 10,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: color)),
    ]);
  }
}
