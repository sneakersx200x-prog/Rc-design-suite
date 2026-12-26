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

import 'design/tokens.dart';

import 'app_state.dart';
import 'design/sheet_body_scaffold.dart';
import 'design/system/tokens.dart';
import 'dxf/dxf_action.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_set_app.dart';
import 'dxf/shop_set.dart';
import 'l10n.dart';
import 'report/no_project_dialog.dart';

/// One sheet of the set, as the page lists it.
typedef CadSheetRow = ({String number, String title, String paper, int scale});

class CadScreen extends StatefulWidget {
  const CadScreen({super.key});

  @override
  State<CadScreen> createState() => _CadScreenState();
}

class _CadScreenState extends State<CadScreen> {
  /// The sheets, built once. Building them reads the project's engines, which
  /// is what makes the numbers on them the project's numbers, so the list is
  /// built from the same call that exports them and never from a table of
  /// names: a sheet that is listed is a sheet that exists.
  late final Future<List<ShopSheetEntry>> _sheets = Future.value(
    appShopSheets(),
  );

  bool _busy = false;

  String get _project => AppState.instance.projectName ?? '';

  Future<void> _save(String member, Future<List<int>> Function() build) async {
    setState(() => _busy = true);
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
        setState(() => _busy = false);
        await showExportFailure(
          context,
          e,
          title: tr('The drawing could not be made'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveSet(List<ShopSheetEntry> sheets) => _save(
    'Shop drawings - all sheets',
    () async => dxfBytes(shopSet(sheets, projectName: _project)),
  );

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final ar = AppState.instance.language == 'ar';
    String t(String en, String arText) => ar ? arText : en;
    return SheetBodyScaffold(
      title: t('AutoCAD drawings', 'لوحات الأوتوكاد'),
      subtitle: t(
        'SHOP DRAWINGS / DXF FOR AUTOCAD',
        'الشوب دروينج / DXF لأوتوكاد',
      ),
      body: FutureBuilder<List<ShopSheetEntry>>(
        future: _sheets,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          // The sheet set is read off the project. A read that failed must not
          // print "the set has no sheets yet", which sends the reader to enter
          // numbers he has already entered.
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  t(
                    'The sheet set could not be read. Try again; if it keeps '
                        'failing, the project file is the thing to look at.',
                    'طقم اللوحات مقدرش يتقرا. جرّب تاني؛ ولو فضل يفشل، '
                        'فملف المشروع هو اللي محتاج نظرة.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: lineHeight(1.5),
                    color: p.textSecondary,
                  ),
                ),
              ),
            );
          }
          final sheets = snap.data ?? const <ShopSheetEntry>[];
          if (sheets.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  t(
                    'The set has no sheets yet: open a project and enter its '
                        'numbers, and the sheets it can draw appear here.',
                    'الطقم لسه مفيهوش لوحات: افتح مشروع وادخل أرقامه، '
                        'واللوحات اللي يقدر يرسمها تظهر هنا.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: lineHeight(1.5),
                    color: p.textSecondary,
                  ),
                ),
              ),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : () => _saveSet(sheets),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.brand,
                      foregroundColor: p.surface,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      _busy
                          ? tr('Making the set…')
                          : trf('EXPORT THE WHOLE SET  ({0} SHEETS)', [
                              '${sheets.length}',
                            ]),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: track(0.6),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
                child: Text(
                  t(
                    'One file: every sheet stacked in its own frame, at 1:100 '
                        'on A3 (the column sheets on A2). The Layout opens at '
                        'the sheet size, so Plot prints it as it is.',
                    'ملف واحد: كل لوحة في إطارها، بمقياس 1:100 على A3 '
                        '(ولوحات الأعمدة على A2). اللوحة بتفتح بمقاس الورق، '
                        'فالطباعة تطلع زي ما هي.',
                  ),
                  style: TextStyle(
                    fontSize: 11.5,
                    height: lineHeight(1.5),
                    color: p.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: sheets.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: p.border),
                  itemBuilder: (context, i) {
                    final s = sheets[i];
                    final paper = s.sheet.paperWidthMm > 500 ? 'A2' : 'A3';
                    return ListTile(
                      onTap: _busy
                          ? null
                          : () => _save(
                              '${s.number} ${s.title}',
                              () async => dxfBytes(s.sheet),
                            ),
                      title: Text(
                        '${s.number}   ${s.title}',
                        style: TextStyle(fontSize: 12.5, color: p.textPrimary),
                      ),
                      subtitle: Text(
                        '$paper   ${t('1:100', '١:١٠٠')}   '
                        '${s.sheet.entities.length} ${t('items', 'عنصر')}',
                        style: TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                      trailing: Icon(
                        Icons.ios_share,
                        size: 18,
                        color: p.textSecondary,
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
}
