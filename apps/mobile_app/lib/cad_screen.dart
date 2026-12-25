// The project's AutoCAD page: the shop drawing set, sheet by sheet and as one
// file.
//
// This is the only door to the DXF. Before it the set existed and could not be
// reached: two builders - one that laid every member drawing on a grid, one
// that drew the sheets - sat in the code with no screen behind either, and the
// only DXF a man could get out of the app was one element at a time, with no
// frame, no title block and no schedule. The sheets were built, tested and
// unreachable.
//
// The page does not draw anything itself. Every row is a sheet the set builds
// from the project's own engines, and the button writes exactly that sheet, so
// the file a man sends is the file the tests measured.

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/sheet_body_scaffold.dart';
import 'design/system/tokens.dart';
import 'design/tokens.dart';
import 'dxf/dxf_action.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_set_app.dart';
import 'dxf/shop_set.dart';
import 'l10n.dart';
import 'report/no_project_dialog.dart';

class CadScreen extends StatefulWidget {
  const CadScreen({super.key, this.buildSheets = appShopSheets});

  final List<ShopSheetEntry> Function() buildSheets;

  @override
  State<CadScreen> createState() => _CadScreenState();
}

class _CadScreenState extends State<CadScreen> {
  Future<List<ShopSheetEntry>>? _sheets;
  Object? _sourceProject;
  int? _sourceRevision;
  String? _exporting;

  String get _project => AppState.instance.projectName ?? '';
  bool get _busy => _exporting != null;

  Future<List<ShopSheetEntry>> _sheetsAt(int revision) {
    final project = AppState.instance.project;
    if (_sheets == null ||
        _sourceRevision != revision ||
        !identical(_sourceProject, project)) {
      _sourceProject = project;
      _sourceRevision = revision;
      // The loading state can paint before the engines run. A synchronous
      // builder error then reaches the retry state instead of the page shell.
      _sheets = Future(widget.buildSheets);
    }
    return _sheets!;
  }

  Future<void> _save(
    String id,
    String member,
    Future<List<int>> Function() build,
  ) async {
    if (_busy) return;
    setState(() => _exporting = id);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final saved = await DxfAction.save(
        fileName: DxfAction.fileName(member, _project),
        build: build,
      );
      if (!saved.shared && mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              tr('The drawing is saved, but the share sheet did not open'),
            ),
            content: SingleChildScrollView(
              child: SelectableText('${saved.path}\n\n${saved.shareError}'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(tr('Close')),
              ),
            ],
          ),
        );
      } else {
        messenger?.showSnackBar(
          SnackBar(content: Text(trf('Saved: {0}', [saved.path]))),
        );
      }
    } catch (e) {
      if (mounted) {
        await showExportFailure(
          context,
          e,
          title: tr('The drawing could not be made'),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = null);
    }
  }

  Future<void> _saveSet(List<ShopSheetEntry> sheets) {
    final project = _project;
    return _save(
      'set',
      'Shop drawings - all sheets',
      () async => dxfBytes(shopSet(sheets, projectName: project)),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: AppState.instance.valueRevision,
    builder: (context, revision, _) => _page(context, _sheetsAt(revision)),
  );

  Widget _page(BuildContext context, Future<List<ShopSheetEntry>> sheetsAt) {
    final p = context.palette.asPalette;
    final onExport = p.brand.computeLuminance() > 0.18
        ? const Color(0xFF09090B)
        : const Color(0xFFFFFFFF);
    final accent = ModuleInk.on(ModuleInk.autocad, context.palette);
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    return SheetBodyScaffold(
      title: t('AutoCAD drawings', 'لوحات الأوتوكاد'),
      subtitle: t(
        'SHOP DRAWINGS / DXF FOR AUTOCAD',
        'الشوب دروينج / DXF لأوتوكاد',
      ),
      body: FutureBuilder<List<ShopSheetEntry>>(
        future: sheetsAt,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return _message(
              p,
              t('Preparing the drawings…', 'بنجهّز اللوحات…'),
              action: const CircularProgressIndicator(),
            );
          }
          if (snap.hasError) {
            return _message(
              p,
              t(
                'The drawing list could not be prepared.',
                'قائمة اللوحات ما اتحضرتش.',
              ),
              action: OutlinedButton(
                onPressed: () => setState(() => _sheets = null),
                child: Text(t('Try again', 'جرّب تاني')),
              ),
            );
          }
          final sheets = snap.data ?? const <ShopSheetEntry>[];
          if (sheets.isEmpty) {
            return _message(
              p,
              t(
                'No drawings for this project yet. Enter the project data to build the set.',
                'مفيش لوحات للمشروع لسه. كمّل بيانات المشروع عشان يتجهّز الطقم.',
              ),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.surface,
                    border: Border.all(color: p.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _project.isEmpty
                              ? t(
                                  'Sample drawings (no project open)',
                                  'لوحات مثال (مفيش مشروع مفتوح)',
                                )
                              : _project,
                          style: Type.title(p),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          t(
                            'One DXF file for the whole set.',
                            'ملف DXF واحد للطقم كامل.',
                          ),
                          style: Type.caption(p),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          onPressed: _busy ? null : () => _saveSet(sheets),
                          style: FilledButton.styleFrom(
                            backgroundColor: p.brand,
                            foregroundColor: onExport,
                          ),
                          icon: _exporting == 'set'
                              ? _spinner()
                              : const Icon(Icons.download_outlined),
                          label: Text(
                            _exporting == 'set'
                                ? tr('Making the set…')
                                : trf('EXPORT THE WHOLE SET  ({0} SHEETS)', [
                                    '${sheets.length}',
                                  ]),
                            style: Type.body(p).copyWith(
                              color: _busy ? p.textSecondary : onExport,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                  itemCount: sheets.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, i) {
                    final s = sheets[i];
                    final w = s.sheet.paperWidthMm, h = s.sheet.paperHeightMm;
                    final paper = switch ((w, h)) {
                      (594.0, 420.0) || (420.0, 594.0) => 'A2',
                      (420.0, 297.0) || (297.0, 420.0) => 'A3',
                      (297.0, 210.0) || (210.0, 297.0) => 'A4',
                      _ => '${_number(w)} × ${_number(h)} mm',
                    };
                    return Material(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(10),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        key: ValueKey('cad-sheet-${s.number}'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        onTap: _busy
                            ? null
                            : () => _save(
                                s.number,
                                '${s.number} ${s.title}',
                                () async => dxfBytes(s.sheet),
                              ),
                        leading: Text(
                          s.number,
                          textDirection: TextDirection.ltr,
                          style: Type.value(p)
                              .copyWith(fontSize: 12, color: accent),
                        ),
                        title: Text(s.title, style: Type.body(p)),
                        subtitle: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            '$paper · 1:${_number(s.sheet.plotScale)}',
                            textDirection: TextDirection.ltr,
                            style: Type.caption(p),
                          ),
                        ),
                        trailing: _exporting == s.number
                            ? _spinner()
                            : Tooltip(
                                message: t(
                                  'Export this sheet',
                                  'صدّر اللوحة دي',
                                ),
                                child: Icon(
                                  Icons.download_outlined,
                                  size: 19,
                                  color: _busy ? p.textSecondary : accent,
                                ),
                              ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _number(double n) => n == n.roundToDouble() ? '${n.round()}' : '$n';

  Widget _spinner() => const SizedBox.square(
    dimension: 16,
    child: CircularProgressIndicator(strokeWidth: 2),
  );

  Widget _message(Palette p, String message, {Widget? action}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, style: Type.body(p), textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action],
        ],
      ),
    ),
  );
}
