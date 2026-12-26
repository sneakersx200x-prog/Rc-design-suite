import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/design/tokens.dart' as sheet;

/// The app, as the app builds it, for a golden.
///
/// A golden that pumps a bare `MaterialApp` renders Material's default light
/// theme, not the app's. That is how the 3D tab came out a white panel in a
/// black screen and three defects were chased that only existed here: the block
/// asked the theme for its brightness, the theme said light, and the sheet
/// chrome around it was still dark. Every golden now pumps through this, with
/// the app's own theme, its own fonts and its own palette publication, so a
/// recorded screen is the screen.
/// The palette published above the navigator, exactly as the app root does it.
///
/// A golden that pumps a bare MaterialApp has no scope above it and every
/// screen would paint the default dark palette, whatever theme the MaterialApp
/// was handed. This is the one line of the app root a test has to reproduce.
Widget appSheetScope(BuildContext context, Widget? child) =>
    sheetScopeFor(Theme.of(context).brightness, child);

/// A scope with an explicit brightness, for a test that deliberately hands the
/// sheet a palette the Material theme does not agree with.
Widget sheetScopeFor(Brightness brightness, Widget? child) => sheet.SheetScope(
  palette: brightness == Brightness.light
      ? sheet.SheetPalette.light
      : sheet.SheetPalette.dark,
  child: child ?? const SizedBox.shrink(),
);

Widget appFrame(
  Widget home, {
  Brightness brightness = Brightness.dark,
  String? language,
}) {
  // The app's language, set here because nothing else set it.
  //
  // This harness already drew the reader's direction from `isArabic`, but no
  // test ever made `isArabic` true, so every screen whose body is Arabic by
  // construction - the sheet screens are - drew an English status chip on top
  // of it. `INVALID INPUT` in red on an Arabic screen was the visible one.
  // `ElementStatus.label()` is `tr(en)`, and `tr` returns English when
  // `isArabic` is false: the string was translated all along
  // (lib/l10n.dart:1922), and the frame was not.
  //
  // The language is set only when a test asks for one, and that is the whole
  // point of the parameter being nullable. A test that set its own language in
  // setUp keeps it. Forcing a default here got it wrong in both directions in
  // one night: forcing 'ar' turned 142 English finders across 67 files into
  // zero matches, and forcing 'en' took the Arabic away from 61 finders across
  // 38 files that had set it themselves. The harness owns the frame, not the
  // language.
  //
  // The frames that are about the Arabic app pass language: 'ar' and get it;
  // when every test that looks for an English string has been converted to the
  // Arabic the app actually prints, the frames can default to 'ar' again, and
  // that conversion is the work that owns this line.
  if (language != null) AppState.instance.setLanguage(language);
  return MaterialApp(
    title: 'ASTRUCT',
    debugShowCheckedModeBanner: false,
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    // The app root publishes the tree's brightness so every sheet screen
    // paints the palette it is actually drawn in.
    // The app root wraps the tree in the reader's direction, above the
    // navigator, so a pushed screen is in the same direction as the one it came
    // from (main.dart). This harness did not, so every golden in the repo
    // showed an LTR page no user ever sees: an Arabic line with its bullets on
    // the wrong side, and a layout that measured something else.
    builder: (context, child) => appSheetScope(
      context,
      Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
    home: home,
  );
}

/// The survey the engineer enters, at his sheet's numbers.
///
/// A project opens with no benchmark. The mark's level, its backsight and the
/// two readings are his inputs now: until he types them the instrument height
/// is unknown and every level that hangs off it is null, because a datum the
/// app opened on is not a datum he set. A test that needs a building with
/// levels enters the survey here. These are the numbers the app used to open
/// on - BM1 +12.500, backsight 1.420, ground 2.315, finished floor 1.905 - so
/// the figures the suite already holds (HI +13.920, NGL +11.605, FFL +12.015,
/// column length 16.91) are the same figures. The column length follows the
/// footing thickness of cl. 6-7-1 (p.6-69), 500 mm on this project: it read
/// 16.696 while the thickness was the 714 mm of the 40 phi dowel rule, which
/// cl. 4-2-5-1-c (p.4-51) sets on anchorage and not on the concrete's depth.
void enterSurvey({
  double bmLevel = 12.5,
  double backsight = 1.420,
  double nglReading = 2.315,
  double fflReading = 1.905,
  double foundingDepth = 1.500,
  double slopeX = 0.0,
  double slopeY = 0.0,
}) {
  AppState.instance.touch('levels', 'bmLevel', bmLevel);
  AppState.instance.touch('levels', 'backsight', backsight);
  AppState.instance.touch('levels', 'nglReading', nglReading);
  AppState.instance.touch('levels', 'fflReading', fflReading);
  // The depth the footings found and the fall of the site are his too, and
  // they are what the bottom of the footing and every column length hang off.
  // A flat site is a fact he states, not one the app assumes.
  AppState.instance.touch('levels', 'foundingDepth', foundingDepth);
  AppState.instance.touch('levels', 'slopeX', slopeX);
  AppState.instance.touch('levels', 'slopeY', slopeY);
}

/// The cover and durability inputs he enters, at his file's values.
///
/// A project opens with none of them, and every screen that computes a cover -
/// the slabs, the beams, the columns, the footings, the stairs - refuses and
/// names which one is missing until they are set. A test that needs a design
/// enters them here.
void enterCover({
  double slab = 20,
  double beam = 25,
  double column = 25,
  double footing = 40,
  double slabThickness = 140,
  double columnLeast = 400,
  double fireHours = 2,
  String exposure = 'carbonation',
  String aggregate = 'carbonate',
  double aggregateSize = 20,
}) {
  AppState.instance.touch('cover', 'slab', slab);
  AppState.instance.touch('cover', 'beam', beam);
  AppState.instance.touch('cover', 'column', column);
  AppState.instance.touch('cover', 'footing', footing);
  AppState.instance.touch('cover', 'slabThickness', slabThickness);
  AppState.instance.touch('cover', 'columnLeast', columnLeast);
  AppState.instance.touch('cover', 'fireHours', fireHours);
  AppState.instance.touch('cover', 'exposure', exposure);
  AppState.instance.touch('cover', 'aggregate', aggregate);
  AppState.instance.touch('cover', 'aggregateSize', aggregateSize);
}

/// The seven loads he enters, at his file's values.
///
/// A project opens with no loads now: the seven are his facts, so until he
/// types them there is no design load and the slabs and beams refuse with a
/// reason instead of designing on the app's own numbers. A test that needs a
/// building designed enters them here. These are the numbers his workbook
/// holds, so the figures the suite already holds do not move.
void enterLoads({
  double gConc = 25,
  double finishes = 1.995,
  double plaster = 0.4,
  double partitions = 1,
  double extra = 0,
  double roofFinishes = 2,
  double live = 2,
  double roofLive = 2,
}) {
  AppState.instance.touch('loads', 'gConc', gConc);
  AppState.instance.touch('loads', 'finishes', finishes);
  AppState.instance.touch('loads', 'plaster', plaster);
  AppState.instance.touch('loads', 'partitions', partitions);
  AppState.instance.touch('loads', 'extra', extra);
  AppState.instance.touch('loads', 'roofFinishes', roofFinishes);
  AppState.instance.touch('loads', 'live', live);
  AppState.instance.touch('loads', 'roofLive', roofLive);
}

/// The footings screen's three inputs, at the sample's own numbers.
///
/// A footing is sized on the soil report's pressure, the project's two grades
/// and the dead/live split the design divides by. The design refuses without all
/// three, so a test that needs a footing depth, and the column length that hangs
/// off it, enters them here. The numbers are [sampleFootingsConfig]'s - the
/// parity sample's, named as the sample's - not a default the app holds.
void enterFootingInputs({
  double qAllow = 250,
  double fcu = 30,
  double fy = 400,
}) {
  final ratio = sampleFootingsConfig.serviceRatio!;
  FootingsProject.shared
    ..setAllowableBearing(qAllow)
    ..setFoundingDepth(1.5)
    ..setMaterials(fcu: fcu, fy: fy)
    ..setServiceRatio(ServiceRatio(ratio: ratio, raw: ratio, capped: false));
}

/// The footings screen's rows, designed on the load the chain gives them now.
///
/// A project opened through [AppState.startProjectIfNone] seeds its footings at
/// the moment it opens, and the loads are entered after that, so every row is
/// designed on nothing and Pu prints 0 - a design that is a number but not this
/// building's. Re-seeding after the loads is what puts the chain's load on the
/// row; the soil is then written into the fresh object, which seeding replaces.
void enterFootingsFromModel({
  double qAllow = 250,
  double fcu = 30,
  double fy = 400,
}) {
  // Until it stops moving, and not once: the load a column carries includes
  // its own weight, which is its length, which is the footing's thickness,
  // which is the design the soil gives. Seeding before the soil is set designs
  // on no thickness and the rows come back light; and the screen then says so,
  // row by row, that the chain gives a load the row was not designed on.
  for (var pass = 0; pass < 6; pass++) {
    enterFootingInputs(qAllow: qAllow, fcu: fcu, fy: fy);
    if (AppState.instance.reseedFootingsFromChain().isEmpty) break;
  }
  enterFootingInputs(qAllow: qAllow, fcu: fcu, fy: fy);
}

/// The whole of what a screen that designs needs, in one call.
///
/// A screen with no project, no survey, no loads or no cover does not design:
/// it names what is missing. A test that asserts a figure, or records a
/// picture, on a screen opened without these is measuring its own gap - which
/// is how three slab masters and the hall frame master turned out to be
/// pictures of refusals.
void enterDesignInputs({String project = 'design'}) {
  AppState.instance.startProjectIfNone(project);
  enterSurvey();
  enterCover();
  enterLoads();
  // The rows on the load the chain gives them, not on nothing: a project seeds
  // its footings when it opens, which is before any fixture has entered the
  // loads, and a row designed on nothing prints Pu 0 under a pad at the minimum
  // size - a screen that looks designed and is not.
  enterFootingsFromModel();
  // The two strengths and the bar: enterCover() enters the covers, not these.
  AppState.instance.touch('slab', 'fcu', 30.0);
  AppState.instance.touch('slab', 'fy', 400.0);
  AppState.instance.touch('slab', 'barDia', 10.0);
  // The haunch: the footings screen refuses on it and the master of a footings
  // picture that did not enter it is a picture of the refusal. 400 is the
  // engine's own suggestion for the single footing and 300 for the combined
  // one, which is what the app opens on.
  AppState.instance.touch('footings', 'haunchSingle', 400.0);
  AppState.instance.touch('footings', 'haunchCombined', 300.0);
  // And the pile cap keeps its own object and reads nothing from AppState, so
  // the project's two grades leave it refusing until it is given them.
  PileCapProject.shared = PileCapProject(
    input: const PileCapInput(fcu: 30, fy: 400, maxAggregateMm: 20),
  );
}

/// Photographs a tall page as a stack of slices, one golden each.
///
/// A page photographed in one frame is a frame the run can die on: 1080 x 9600
/// is 10.4 million pixels, and the comparison holds both images as raw bytes.
/// On this machine that killed the process part-way through the suite, and
/// every test after it was reported "did not complete" - seven screens that
/// were never photographed and never compared, while the run still printed a
/// failure count as if they had been.
///
/// So the page is laid out one slice tall and scrolled by an exact number of
/// logical pixels for each slice: `jumpTo`, never `ensureVisible`, because the
/// offset has to be the same number on every run or the golden fails at random.
/// The slice count is part of the record: a page that grows from 8400 to 9600
/// physical pixels shows up as another slice, not as a pixel difference in the
/// last one, and a page that shrinks fails on the count with its name.
/// The app's faces, and the icon font, loaded once for a whole file.
///
/// A golden recorded without them is a picture of a different app: the Latin
/// face falls back to a test font, the Arabic line becomes a row of boxes, and
/// every icon - the back arrow, the menu, the flag, the five in the bottom bar
/// - draws as an empty square. hall_frame_golden_test loaded the two text faces
/// and not the icons, so its three masters carry real icons and its three
/// renders carry boxes, and the difference read as "an old golden" when it was
/// the harness that was missing a font.
Future<void> loadAppFonts() async {
  const files = <String, String>{
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  };
  for (final entry in files.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

/// The viewport a slice is photographed in: set it before the app is pumped.
///
/// A page sized after the app has already laid out is a page that answers a
/// question about the old size: the home measured 1402.9 pixels this way and
/// 2107.8 when the app was built at the slice size from the first frame, so the
/// two slices stopped in the middle of the checks. The size has to be the one
/// the app was born in.
void sliceViewport(
  WidgetTester tester, {
  double sliceHeight = 800,
  double devicePixelRatio = 3.0,
}) {
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = Size(1080, sliceHeight * devicePixelRatio);
  addTearDown(tester.view.reset);
}

Future<void> expectGoldenSlices(
  WidgetTester tester,
  Finder finder, {
  required String goldenBase,
  required int expectedSlices,
  double sliceHeight = 800,
}) async {
  final scrollable = find.byType(Scrollable).first;
  final state = tester.state<ScrollableState>(scrollable);

  // The page's own height, measured from the scroll it was given, not assumed
  // from the old master's pixel count.
  //
  // Measured until it stops growing: a lazy list builds what fits its viewport,
  // so the extent it reports on the frame after a resize is short - the home
  // read 1402.9 that way and was really 2107.8, and the two slices taken on
  // that number stopped in the middle of the checks.
  var pageHeight =
      state.position.maxScrollExtent + state.position.viewportDimension;
  for (var pass = 0; pass < 3; pass++) {
    await tester.pumpAndSettle();
    final next =
        state.position.maxScrollExtent + state.position.viewportDimension;
    if ((next - pageHeight).abs() < 0.5) break;
    pageHeight = next;
  }
  // The step is the viewport the page actually got, not the height the view was
  // asked for: the bottom bar and the system insets take 121 of the 800, so a
  // slice of 800 at 800-pixel steps leaves a band that is never photographed.
  final step = state.position.viewportDimension;
  final slices = (pageHeight / step).ceil();
  if (slices != expectedSlices) {
    throw TestFailure(
      '$goldenBase: the page is ${pageHeight.toStringAsFixed(1)} logical '
      'pixels and takes $slices slices of $step, not $expectedSlices. '
      'A page that changes height changes the number of pictures it is; record '
      'the new count with the page, do not squeeze it into the old one.',
    );
  }

  for (var i = 0; i < slices; i++) {
    // The last slice stops where the page stops: an exact offset per slice, so
    // the picture is the same every run.
    final offset = (i * step).clamp(0.0, state.position.maxScrollExtent);
    state.position.jumpTo(offset);
    await tester.pumpAndSettle();
    await expectLater(
      finder,
      matchesGoldenFile('$goldenBase.slice$i.png'),
    );
  }
}
