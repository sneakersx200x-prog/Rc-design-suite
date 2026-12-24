@Tags(['golden'])
library;

// The geotech screen, rendered the way the phone draws it: 360 x 744 at dpr 3,
// the reader's text at 1.5x, both themes. Three states - the screen as it opens
// with nothing entered, with the engineer's numbers in it, and with several
// boreholes and their layers - and four frames each, scrolled, so every card on
// the screen is in a picture.
//
//   flutter test test/zz_geotech_render_test.dart --update-goldens

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/project_store.dart';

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
  for (final dir in ['/tmp/tc/flutter', '/tmp/flutter']) {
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

Widget _root(Widget home, Brightness brightness) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: appTheme(Brightness.light),
  darkTheme: appTheme(Brightness.dark),
  themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: const TextScaler.linear(1.5)),
    child: appSheetScope(
      context,
      Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  ),
  home: home,
);

Map<String, dynamic> _layer(
  double from,
  double to,
  int kind, {
  int spt = 0,
  double cu = 0,
  double phi = 0,
  double gamma = 18,
  double qAll = 0,
  int qAllSource = 0,
}) => {
  'from': from,
  'to': to,
  'kind': kind,
  'spt': spt,
  'cu': cu,
  'phi': phi,
  'gamma': gamma,
  'qAll': qAll,
  'qAllSource': qAllSource,
};

/// The engineer's own survey: three boreholes, the numbers a report carries.
final String _populated = jsonEncode({
  'holes': [
    {
      'id': 'BH-1',
      'x': 0,
      'y': 0,
      'gwt': 4.0,
      'groundLevel': 12.5,
      'layers': [
        _layer(0, 1.5, 6, spt: 3, gamma: 17),
        _layer(1.5, 6, 3, cu: 80, gamma: 18, qAll: 150, qAllSource: 0),
        _layer(6, 15, 1, spt: 20, phi: 32, gamma: 19, qAll: 320, qAllSource: 0),
      ],
    },
    {
      'id': 'BH-2',
      'x': 12,
      'y': 0,
      'gwt': 4.5,
      'groundLevel': 12.4,
      'layers': [
        _layer(0, 2, 6, spt: 2, gamma: 17),
        _layer(2, 7, 4, cu: 55, gamma: 18, qAll: 110, qAllSource: 1),
        _layer(7, 16, 1, spt: 24, phi: 34, gamma: 19, qAll: 350, qAllSource: 0),
      ],
    },
    {
      'id': 'BH-3',
      'x': 0,
      'y': 18,
      'gwt': 3.8,
      'groundLevel': 12.6,
      'layers': [
        _layer(0, 1, 6, spt: 4, gamma: 17),
        _layer(1, 5, 2, spt: 9, phi: 28, gamma: 18, qAll: 95, qAllSource: 2),
        _layer(5, 18, 1, spt: 30, phi: 35, gamma: 20, qAll: 400, qAllSource: 0),
      ],
    },
  ],
  'founding': 2.0,
  'qAll': 150,
  'load': 9000,
  'plan': 400,
  'spacing': 6,
  'columns': 16,
  'pileType': 0,
  'pileDiameterMm': 600,
  'pileLengthM': 15,
  'pileAlpha': 0,
  'pileK': 0,
  'pileFs': 2.5,
  'pileNq': 30,
  'pileQbCap': 0,
  'pileTouched': true,
  'pileTotalLoad': 9000,
});

/// The same site with one number the report never gave: a sand layer with no
/// phi, so the pile capacity is short an input and the screen says so.
final String _shortInput = jsonEncode({
  'holes': [
    {
      'id': 'BH-1',
      'x': 0,
      'y': 0,
      'gwt': 4.0,
      'groundLevel': 0,
      'layers': [
        _layer(0, 2, 6, spt: 3, gamma: 17),
        _layer(2, 9, 1, spt: 18, phi: 0, gamma: 19),
        _layer(9, 15, 3, cu: 70, gamma: 18),
      ],
    },
  ],
  'founding': 2.0,
  'qAll': 140,
  'load': 9000,
  'plan': 400,
  'spacing': 6,
  'columns': 16,
  'pileType': 0,
  'pileDiameterMm': 600,
  'pileLengthM': 15,
  'pileAlpha': 0,
  'pileK': 0,
  'pileFs': 2.5,
  'pileNq': 30,
  'pileQbCap': 0,
  'pileTouched': true,
  'pileTotalLoad': 9000,
});

void main() {
  setUpAll(_loadFonts);

  void project(Map<String, dynamic>? geotech) {
    AppState.instance.project = Project(
      name: 'Site',
      modules: {
        'app': {'language': 'ar'},
        if (geotech != null) 'geotech': {'state': jsonEncode(geotech)},
      },
    );
  }

  Future<void> pump(WidgetTester tester, Brightness brightness) async {
    tester.view.physicalSize = const Size(1080, 2232);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_root(const GeotechScreen(), brightness));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  Future<void> shots(WidgetTester tester, String name, {int frames = 7}) async {
    for (var i = 1; i <= frames; i++) {
      await expectLater(
        find.byType(GeotechScreen),
        matchesGoldenFile('goldens/geotech_${name}_$i.png'),
      );
      if (i == frames) break;
      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, -620),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
    }
    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    // ignore: avoid_print
    print(
      'GEOTECH $name: offset ${scrollable.position.pixels.round()} of '
      '${scrollable.position.maxScrollExtent.round()}',
    );
  }

  testWidgets('nothing entered yet', (tester) async {
    project(null);
    await pump(tester, Brightness.dark);
    await shots(tester, 'empty');
  });

  testWidgets('his own numbers in it', (tester) async {
    final one = jsonDecode(_populated) as Map<String, dynamic>;
    one['holes'] = [(one['holes'] as List).first];
    project(one);
    await pump(tester, Brightness.dark);
    await shots(tester, 'filled');
  });

  testWidgets('three boreholes and their layers', (tester) async {
    project(jsonDecode(_populated) as Map<String, dynamic>);
    await pump(tester, Brightness.dark);
    await shots(tester, 'lists');
  });

  testWidgets('a layer with no phi: the capacity is short an input', (
    tester,
  ) async {
    project(jsonDecode(_shortInput) as Map<String, dynamic>);
    await pump(tester, Brightness.dark);
    await shots(tester, 'short');
  });

  testWidgets('the same screen in the light theme', (tester) async {
    project(jsonDecode(_populated) as Map<String, dynamic>);
    await pump(tester, Brightness.light);
    await shots(tester, 'light', frames: 3);
  });
}
