// The home screen: his mark, his name, and the modules that actually work.
//
// Every card states what it is honestly. A module that is not built says so on
// the card and cannot be opened; nothing on this grid looks usable and then is
// not.

import 'package:material_ui/material_ui.dart';

import 'beam_screen.dart';
import 'column_screen.dart';
import 'design/tokens.dart';
import 'design/widgets.dart';
import 'footing_screen.dart';
import 'pile_cap_screen.dart';
import 'slab_screen.dart';

class ModuleEntry {
  const ModuleEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.builder,
    this.ready = false,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final WidgetBuilder? builder;
  final bool ready;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static final List<ModuleEntry> modules = [
    ModuleEntry(
        title: 'Beams',
        subtitle: 'Flexure, shear and stirrups',
        icon: Icons.horizontal_rule,
        ready: true,
        builder: (_) => const BeamScreen()),
    ModuleEntry(
        title: 'Slabs',
        subtitle: 'Solid, flat and panel tables',
        icon: Icons.grid_on,
        ready: true,
        builder: (_) => const SlabScreen()),
    ModuleEntry(
        title: 'Columns',
        subtitle: 'Axial and biaxial',
        icon: Icons.view_agenda_outlined,
        ready: true,
        builder: (_) => const ColumnScreen()),
    ModuleEntry(
        title: 'Footings',
        subtitle: 'Isolated footings',
        icon: Icons.crop_square,
        ready: true,
        builder: (_) => const FootingScreen()),
    ModuleEntry(
        title: 'Pile cap',
        subtitle: 'Pile caps and anchorage',
        icon: Icons.apps,
        ready: true,
        builder: (_) => const PileCapScreen()),
    const ModuleEntry(
        title: 'Steel design',
        subtitle: 'Steel structures',
        icon: Icons.architecture),
    const ModuleEntry(
        title: 'Structural analysis',
        subtitle: 'Frames and load cases',
        icon: Icons.show_chart),
    const ModuleEntry(
        title: 'Reports',
        subtitle: 'PDF and BOQ',
        icon: Icons.description_outlined),
    const ModuleEntry(
        title: 'Combined footing',
        subtitle: 'Two columns on one base',
        icon: Icons.crop_landscape),
  ];

  @override
  Widget build(BuildContext context) {
    final ready = modules.where((m) => m.ready).toList();
    final later = modules.where((m) => !m.ready).toList();
    return Scaffold(
      backgroundColor: MColors.page,
      bottomNavigationBar: const _NavBar(),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _Header(),
          Padding(
            padding: const EdgeInsets.fromLTRB(MSpace.lg, MSpace.xl, MSpace.lg, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('MODULES', style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.1,
                  color: MColors.muted)),
              const SizedBox(height: MSpace.md),
              for (final m in ready) ...[
                _ModuleCard(entry: m),
                const SizedBox(height: MSpace.md),
              ],
              const SizedBox(height: MSpace.lg),
              const Text('NOT BUILT YET', style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.1,
                  color: MColors.muted)),
              const SizedBox(height: MSpace.md),
              for (final m in later) ...[
                _ModuleCard(entry: m),
                const SizedBox(height: MSpace.md),
              ],
              const SizedBox(height: MSpace.lg),
              const MCard(
                child: Row(children: [
                  Icon(Icons.info_outline, size: 18, color: MColors.review),
                  SizedBox(width: MSpace.md),
                  Expanded(
                    child: Text(
                      'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN. '
                      'The workbook remains the reference for every design.',
                      style: TextStyle(fontSize: 12, color: MColors.inkSoft, height: 1.35),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: MSpace.xxl),
            ]),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [MColors.navy950, MColors.navy900, MColors.navy800],
        ),
        borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(MRadius.xl), bottomRight: Radius.circular(MRadius.xl)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(MSpace.lg, MSpace.md, MSpace.lg, MSpace.xl),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Image.asset('assets/brand/mark.png', width: 30, height: 30),
              const SizedBox(width: MSpace.md),
              const Text('Monsha',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
              const Spacer(),
              const Icon(Icons.settings_outlined, color: Color(0xFFB9C7D8), size: 22),
            ]),
            const SizedBox(height: MSpace.lg),
            Container(
              padding: const EdgeInsets.all(MSpace.lg),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(MRadius.lg),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(MRadius.md)),
                  child: const Icon(Icons.folder_outlined, color: Colors.white, size: 22),
                ),
                const SizedBox(width: MSpace.md),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  Text('No project yet',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
                  SizedBox(height: 2),
                  Text('ECP 203/2025', style: TextStyle(fontSize: 12, color: Color(0xFF9FB3C8))),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.entry});
  final ModuleEntry entry;

  @override
  Widget build(BuildContext context) {
    final available = entry.ready && entry.builder != null;
    return Opacity(
      opacity: available ? 1 : 0.55,
      child: MCard(
        onTap: available ? () => Navigator.of(context).push(MaterialPageRoute(builder: entry.builder!)) : null,
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
                color: available ? MColors.blue100 : MColors.page,
                borderRadius: BorderRadius.circular(MRadius.md)),
            child: Icon(entry.icon, size: 22, color: available ? MColors.blue600 : MColors.muted),
          ),
          const SizedBox(width: MSpace.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(entry.title, style: MType.heading),
              const SizedBox(height: 2),
              Text(entry.subtitle, style: MType.caption),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: available ? MColors.passSoft : MColors.page,
                borderRadius: BorderRadius.circular(MRadius.sm)),
            child: Text(available ? 'Ready' : 'Not available',
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700,
                    color: available ? MColors.pass : MColors.muted)),
          ),
        ]),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar();

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      backgroundColor: Colors.white,
      indicatorColor: MColors.blue100,
      selectedIndex: 0,
      height: 66,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.folder_outlined), label: 'Projects'),
        NavigationDestination(icon: Icon(Icons.build_outlined), label: 'Tools'),
        NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
      ],
    );
  }
}
