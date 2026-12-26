@Tags(['golden'])
library;

// The Projects tab in its three states, as pictures: loading, a list, and a
// list that could not be read.
//
// The screen has carried all three in code since `92be0e34`, and only two of
// them had ever been seen: the failed state is drawn after a future settles,
// and a harness that renders before the store answers photographs the loading
// frame and calls it the screen. So each state here is given its own store and
// its own frame, and the shot is taken only after that state's future has been
// allowed to settle - or, for the loading state, deliberately not.
// Written to /downloads/projects-ar/.
//   flutter test test/projects_states_shot_test.dart

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
  for (final dir in ['/tmp/flutter', '/tmp/tc/flutter']) {
    final iconFile = File(
      '$dir/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (!iconFile.existsSync()) continue;
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
      Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
    );
    await loader.load();
    break;
  }
}

/// A store whose list never answers: the frame a reader sees while the disk is
/// still being read.
class _HungStore extends ProjectStore {
  final Completer<List<Project>> _never = Completer<List<Project>>();
  @override
  Future<List<Project>> list() => _never.future;
}

/// A store that answers with two projects.
class _ListedStore extends ProjectStore {
  _ListedStore(this.projects);
  final List<Project> projects;
  @override
  Future<List<Project>> list() async => projects;
}

/// A store that cannot be read at all.
class _BrokenStore extends ProjectStore {
  @override
  Future<List<Project>> list() async =>
      throw const FileSystemException('the project folder is not readable');
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(bytes, isNotNull);
      final dir = Directory('/downloads/projects-ar');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final path = '${dir.path}/$name';
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
      // ignore: avoid_print
      print('projects render: $path ${image.width}x${image.height}');
      expect(File(path).lengthSync(), greaterThan(20000));
    });
  }

  Future<void> pumpScreen(WidgetTester tester, ProjectStore store) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('page'),
        child: appFrame(ProjectsScreen(store: store), language: 'ar'),
      ),
    );
  }

  testWidgets('the tab while the list is still being read', (tester) async {
    final store = _HungStore();
    addTearDown(store.dispose);
    await pumpScreen(tester, store);
    // One frame, no settling: this is the state before the future answers.
    await tester.pump();
    await shoot(tester, 'loading.png');
    // The screen's own 5 s deadline is still armed, and a test that ends with a
    // timer pending fails for a reason that has nothing to do with the picture.
    // Let it fire: what it turns into afterwards is the failed state, which the
    // third test photographs on its own.
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
  });

  testWidgets('the tab with projects in it', (tester) async {
    final store = _ListedStore([
      Project(name: 'عمارة المعادي'),
      Project(name: 'فيلا الشيخ زايد'),
    ]);
    addTearDown(store.dispose);
    await pumpScreen(tester, store);
    // The list is an immediate future: pump it through, then settle the frame.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await shoot(tester, 'list.png');
  });

  testWidgets('the tab when the list cannot be read', (tester) async {
    final store = _BrokenStore();
    addTearDown(store.dispose);
    await pumpScreen(tester, store);
    // The throw is what the screen has to show, so the frame is taken after it
    // has been shown: pump twice, then let the state settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await shoot(tester, 'failed.png');
  });
}
