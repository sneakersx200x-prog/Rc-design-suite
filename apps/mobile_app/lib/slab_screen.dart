import 'package:material_ui/material_ui.dart';

import 'painters.dart';
import 'panel_screen.dart';
import 'slab_engine.dart';
import 'app_state.dart';
import 'port_notice.dart';
import 'theme.dart';

class SlabScreen extends StatefulWidget {
  const SlabScreen({super.key});

  @override
  State<SlabScreen> createState() => _SlabScreenState();
}

class _SlabScreenState extends State<SlabScreen> {
  final _fcu = TextEditingController(text: AppState.instance.text('slab', 'fcu', 30));
  final _fy = TextEditingController(text: AppState.instance.text('slab', 'fy', 400));
  final _cover = TextEditingController(text: AppState.instance.text('slab', 'cover', 20));
  final _db = TextEditingController(text: AppState.instance.text('slab', 'barDia', 10));
  final _t = TextEditingController(text: AppState.instance.text('slab', 'thickness', 140));

  @override
  void dispose() {
    for (final c in [_fcu, _fy, _cover, _db, _t]) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  SlabInputs get _inputs => SlabInputs(
        fcu: _v(_fcu),
        fy: _v(_fy),
        cover: _v(_cover),
        barDiameter: _v(_db),
        thickness: _v(_t),
      );

  @override
  Widget build(BuildContext context) {
    final results = _inputs.results;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: cNav,
        title: const Text('بلاطة مصمتة | Solid slab',
            style: TextStyle(fontSize: 16, color: cGold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PortNotice(),
          const SizedBox(height: 8),
          _banner(),
          const SizedBox(height: 16),
          _section('المدخلات | Inputs'),
          _field('مقاومة الخرسانة fcu | Concrete fcu', _fcu, 'MPa', 'fcu'),
          _field('إجهاد الحديد fy | Steel fy', _fy, 'MPa', 'fy'),
          _field('الغطاء الصافي | Clear cover', _cover, 'mm', 'cover'),
          _field('قطر السيخ الأساسي | Main bar diameter', _db, 'mm', 'barDia'),
          _field('سماكة البلاطة | Slab thickness', _t, 'mm', 'thickness'),
          const SizedBox(height: 16),
          _section('النتائج | Results'),
          Container(
            height: 150,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 22),
            decoration: BoxDecoration(
              color: cPanel,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF1E3A52)),
            ),
            child: CustomPaint(
              painter: SlabSectionPainter(
                thicknessMm: _inputs.isValid ? _inputs.thickness : null,
                coverMm: _inputs.isValid ? _inputs.cover : null,
                barDiameterMm: _inputs.isValid ? _inputs.barDiameter : null,
                // Bar spacing is not calculated yet, so the drawing says so
                // instead of showing a plausible spacing.
                spacingMm: null,
                showDimensions: true,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          ...results.map(_resultCard),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _inputs.isValid
                  ? () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => PanelScreen(inputs: _inputs)))
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: cGold,
                side: const BorderSide(color: cGold),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              label: const Text('لوحة البحور | Panel table'),
            ),
          ),
          const SizedBox(height: 24),
          _footer(),
        ],
      ),
    );
  }

  Widget _banner() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF2A1A00),
          border: Border.all(color: cReview),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\n'
          'هذه الشاشة تعرض الحساب كما ورد في الشيت، وليست تحققاً من الكود.',
          style: TextStyle(color: cReview, fontSize: 12, height: 1.5),
        ),
      );

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title,
            style: const TextStyle(
                color: cGold, fontSize: 15, fontWeight: FontWeight.w600)),
      );

  Widget _field(String label, TextEditingController c, String unit, String key) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: '$label  [$unit]',
            labelStyle: const TextStyle(color: Color(0xFF9FB3C8), fontSize: 13),
            filled: true,
            fillColor: cPanel,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
          ),
          onChanged: (v) {
            AppState.instance.touch('slab', key, double.tryParse(v.trim()));
            setState(() {});
          },
        ),
      );

  Color _stateColor(Verification v) {
    switch (v) {
      case Verification.codeVerified:
        return cPass;
      case Verification.arithmeticOnly:
        return cGold;
      case Verification.review:
        return cReview;
      case Verification.invalid:
        return cFail;
    }
  }

  Widget _resultCard(Computed r) {
    final color = _stateColor(r.state);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cPanel,
        borderRadius: BorderRadius.circular(6),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(r.label,
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: color),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(r.state.label,
                    style: TextStyle(color: color, fontSize: 10)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            r.unit.isEmpty ? r.value : '${r.value}  ${r.unit}',
            style: TextStyle(
                color: color, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(r.formula,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  color: Color(0xFF9FB3C8), fontSize: 11)),
          const SizedBox(height: 2),
          Text(r.note,
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: Color(0xFF6E8399), fontSize: 10)),
        ],
      ),
    );
  }

  Widget _footer() => const Text(
        'المصدر: build311-1d4c9d8e.xlsx، ورقة البلاطات Slabs. '
        'كل معادلة منقولة من نص المعادلة في الملف، ولم تُراجع ضد نص الكود المطبوع بعد.',
        style: TextStyle(color: Color(0xFF6E8399), fontSize: 11, height: 1.6),
      );
}