import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/tokens.dart';

/// Single source of truth for UI state (theme, language, navigation, widgets).
class AppState extends ChangeNotifier {
  AppState({this.isAr = false, this.themeMode = ThemeMode.dark, this.webFonts = true});

  /// false in tests / offline builds: skip google_fonts.
  final bool webFonts;

  ThemeMode themeMode;
  bool isAr;
  String navId = 'dashboard';
  DonutMode donutMode = DonutMode.concrete;

  final Set<PlanLayer> planLayers = <PlanLayer>{
    PlanLayer.grid,
    PlanLayer.slabs,
    PlanLayer.beams,
    PlanLayer.columns,
    PlanLayer.dims,
  };

  bool get isDark => themeMode == ThemeMode.dark;

  void toggleTheme() {
    themeMode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setArabic(bool value) {
    if (isAr == value) return;
    isAr = value;
    notifyListeners();
  }

  void setNav(String id) {
    if (navId == id) return;
    navId = id;
    notifyListeners();
  }

  void setDonut(DonutMode mode) {
    if (donutMode == mode) return;
    donutMode = mode;
    notifyListeners();
  }

  void togglePlanLayer(PlanLayer layer) {
    if (!planLayers.remove(layer)) {
      planLayers.add(layer);
    }
    notifyListeners();
  }
}

/// Makes [AppState] available to the whole widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({Key? key, required AppState state, required Widget child})
      : super(key: key, notifier: state, child: child);

  static AppState of(BuildContext context) {
    final AppScope? scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in the widget tree');
    return scope!.notifier!;
  }
}

enum ScreenClass { mobile, tablet, desktop }

extension AppContext on BuildContext {
  AppState get app => AppScope.of(this);
  bool get isAr => AppScope.of(this).isAr;
  String tr(String en, String ar) => AppScope.of(this).isAr ? ar : en;
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;

  /// Window class: < 720 mobile (bottom nav), < 1280 tablet (rail), else desktop.
  ScreenClass get screenClass {
    final double w = MediaQuery.sizeOf(this).width;
    if (w >= 1280) return ScreenClass.desktop;
    if (w >= 720) return ScreenClass.tablet;
    return ScreenClass.mobile;
  }
}
