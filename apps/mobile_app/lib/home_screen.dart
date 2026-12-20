import 'package:material_ui/material_ui.dart';

import 'beam_screen.dart';
import 'column_screen.dart';
import 'footing_screen.dart';
import 'painters.dart';
import 'pile_cap_screen.dart';
import 'slab_screen.dart';
import 'theme.dart';

enum ModuleState {
  implemented('متاح | ready'),
  inProgress('قيد الإنشاء | in progress'),
  notStarted('لم يبدأ | not started');

  const ModuleState(this.label);
  final String label;

  bool get openable => this == ModuleState.implemented;
  Color get color {
    switch (this) {
      case ModuleState.implemented:
        return cPass;
      case ModuleState.inProgress:
        return cReview;
      case ModuleState.notStarted:
        return const Color(0xFF5A6B7B);
    }
  }
}

class ModuleEntry {
  const ModuleEntry(this.ar, this.en, this.state, this.sketch,
      [this.builder]);
  final String ar;
  final String en;
  final ModuleState state;
  final CustomPainter sketch;
  final WidgetBuilder? builder;
}

class HomeSection {
  const HomeSection(this.ar, this.en, this.entries);
  final String ar;
  final String en;
  final List<ModuleEntry> entries;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static final List<HomeSection> sections = [
    HomeSection('العناصر الإنشائية', 'Elements', [
      ModuleEntry('البلاطات', 'Slabs', ModuleState.implemented,
          const SlabSectionPainter(), (_) => const SlabScreen()),
      ModuleEntry('الكمرات', 'Beams', ModuleState.implemented,
          const BeamSectionPainter(), (_) => const BeamScreen()),
      ModuleEntry('الأعمدة', 'Columns', ModuleState.implemented,
          const ColumnSectionPainter(), (_) => const ColumnScreen()),
      ModuleEntry('قواعد منفصلة', 'Footings', ModuleState.implemented,
          const FootingPlanPainter(), (_) => const FootingScreen()),
      ModuleEntry('كاب الخوازيق', 'Pile cap', ModuleState.implemented,
          const PileCapPainter(), (_) => const PileCapScreen()),
      const ModuleEntry('قاعدة مشتركة',
          'Combined', ModuleState.notStarted,
          CombinedFootingPainter()),
      const ModuleEntry('حوائط استنادية', 'Retaining',
          ModuleState.notStarted, RetainingWallPainter()),
      const ModuleEntry('السلالم', 'Stairs', ModuleState.notStarted,
          StairPainter()),
      const ModuleEntry('الخزانات', 'Tanks', ModuleState.notStarted,
          TankPainter()),
    ]),
    HomeSection('الأحمال والتحليل', 'Loads and analysis', [
      const ModuleEntry('الأحمال', 'Loads', ModuleState.notStarted,
          LoadsPainter()),
      const ModuleEntry('التحليل', 'Analysis',
          ModuleState.notStarted, LoadsPainter()),
    ]),
    HomeSection('الكميات والمخرجات', 'Quantities and output', [
      const ModuleEntry('الكميات', 'BOQ',
          ModuleState.notStarted, BoqPainter()),
      const ModuleEntry('التقرير', 'Report', ModuleState.notStarted,
          ReportPainter()),
    ]),
    HomeSection('الإعدادات', 'Settings', [
      const ModuleEntry('الإعدادات', 'Settings', ModuleState.notStarted,
          SettingsPainter()),
      const ModuleEntry('عن البرنامج', 'About', ModuleState.notStarted,
          AboutPainter()),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cNav,
        // The app is MANSHA. The product line stays under it, because this is
        // the same product as the workbook, not a new one.
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('منشأ',
                style: TextStyle(fontSize: 20, color: cGold, height: 1.1)),
            Text('RC Design Suite',
                style: TextStyle(fontSize: 11, color: kCoverFace, height: 1.1)),
          ],
        ),
      ),
      // The workbook's own credit line, word for word, muted so it reads as a
      // credit and not as a control. It sits outside the scroll view so it is
      // on screen without scrolling.
      bottomNavigationBar: Container(
        color: cNav,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: const SafeArea(
          top: false,
          child: Text(
            '© م. عبدالرحمن ممدوح خلف — كود: 52022085',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: kCoverFace, height: 1.4),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A1A00),
              border: Border.all(color: cReview),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\n'
              'معظم الوحدات تحت التطوير. المتاح الآن: البلاطات والكمرات والأعمدة.',
              style: TextStyle(color: cReview, fontSize: 12, height: 1.5),
            ),
          ),
          const SizedBox(height: 18),
          for (final section in sections) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 6),
              child: Text('${section.ar} | ${section.en}',
                  style: const TextStyle(
                      color: cGold, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            for (final e in section.entries) _tile(context, e),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, ModuleEntry e) {
    final ready = e.state.openable;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: ready ? cPanel : const Color(0xFF0E1A24),
        borderRadius: BorderRadius.circular(6),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: ready && e.builder != null
              ? () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: e.builder!))
              : null,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(width: 3, color: e.state.color),
                const SizedBox(width: 8),
                Opacity(
                  opacity: ready ? 1.0 : 0.45,
                  child: ModuleSketch(e.sketch),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${e.ar} | ${e.en}',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            color: ready ? Colors.white : const Color(0xFF8AA0B4),
                            fontSize: 13,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          e.state.label,
                          style: TextStyle(color: e.state.color, fontSize: 9.5),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10, left: 10),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: e.state.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}