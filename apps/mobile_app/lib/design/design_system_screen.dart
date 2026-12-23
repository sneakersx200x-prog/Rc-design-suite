// The design system, shown as a screen so it can be looked at and compared
// against the mockup instead of described in a message.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'widgets.dart';

class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MColors.page,
      appBar: AppBar(
        backgroundColor: MColors.navy900,
        foregroundColor: Colors.white,
        title: const Text(
          'Design system',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.all(MSpace.lg),
        children: [
          _section('Colour'),
          SizedBox(height: MSpace.md),
          Wrap(
            spacing: MSpace.sm,
            runSpacing: MSpace.sm,
            children: [
              _Swatch('navy950', MColors.navy950, '0x06121F'),
              _Swatch('navy900', MColors.navy900, '0x0A1E33'),
              _Swatch('navy800', MColors.navy800, '0x12304E'),
              _Swatch('blue600', MColors.blue600, '0x1E6FF3'),
              _Swatch('page', MColors.page, '0xF3F6FB'),
              _Swatch('card', MColors.card, '0xFFFFFF'),
              _Swatch('ink', MColors.ink, '0x0C1A2A'),
              _Swatch('muted', MColors.muted, '0x6B7C90'),
              _Swatch('review', context.palette.review, '0xC77700'),
              _Swatch('fail', context.palette.fail, '0xC0392B'),
              _Swatch('pass', context.palette.pass, '0x17794B'),
            ],
          ),
          const SizedBox(height: MSpace.xl),
          _section('Type'),
          MCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Display 30', style: MType.display),
                const SizedBox(height: MSpace.sm),
                const Text('Title 22', style: MType.title),
                const SizedBox(height: MSpace.sm),
                const Text('Heading 17', style: MType.heading),
                const SizedBox(height: MSpace.sm),
                const Text(
                  'Body 15, the sentence a value is explained in.',
                  style: MType.body,
                ),
                const SizedBox(height: MSpace.sm),
                const Text('LABEL 13', style: MType.label),
                const SizedBox(height: MSpace.sm),
                const Text(
                  'Caption 12, the cell reference sits here.',
                  style: MType.caption,
                ),
                const SizedBox(height: MSpace.sm),
                const Text('1,234.56', style: MType.mono),
              ],
            ),
          ),
          const SizedBox(height: MSpace.xl),
          _section('Status, in the sheet\'s own words'),
          const SizedBox(height: MSpace.md),
          MCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MStatusChip(
                  text: 'REVIEW | numerical checks OK;beam code/detailing unverified',
                ),
                const SizedBox(height: MSpace.sm),
                MStatusChip(
                  text:
                      'REVIEW | numerical checks OK;beam code/detailing unverified | '
                      'FAIL FIRE: cover 25 < 30 mm (Table 2-26, p 2-39, 2 h)',
                ),
                const SizedBox(height: MSpace.sm),
                const MStatusChip(
                  text: 'CLEAN is only drawn when the sheet says pass.',
                ),
              ],
            ),
          ),
          const SizedBox(height: MSpace.xl),
          _section('Values'),
          MCard(
            child: Row(
              children: const [
                Expanded(
                  child: MValueTile(
                    label: 'd bottom',
                    value: '459',
                    unit: 'mm',
                    source: 'AN10',
                  ),
                ),
                SizedBox(width: MSpace.lg),
                Expanded(
                  child: MValueTile(
                    label: 'As,min',
                    value: '353.5',
                    unit: 'mm²',
                    source: 'AS10',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: MSpace.xl),
          _section('Action'),
          MPrimaryButton(
            label: 'Calculate',
            icon: Icons.calculate_outlined,
            onPressed: () {},
          ),
          const SizedBox(height: MSpace.xxl),
        ],
      ),
    );
  }

  Widget _section(String t) => Text(
    t.toUpperCase(),
    style: MType.label.copyWith(letterSpacing: 1.1, fontSize: 12),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color, this.hex);
  final String name;
  final Color color;
  final String hex;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 152,
      padding: const EdgeInsets.all(MSpace.md),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(MRadius.md),
        border: Border.all(color: MColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 28,
            child: Text(
              name,
              style: TextStyle(
                color: color.computeLuminance() > 0.5
                    ? MColors.ink
                    : Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            hex,
            style: TextStyle(
              color: color.computeLuminance() > 0.5
                  ? MColors.muted
                  : const Color(0xFF9FB3C8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
