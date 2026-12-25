import 'package:material_ui/material_ui.dart';

/// The language the tree is being drawn in, as a value a screen can depend on.
///
/// A screen reads its words from `AppState.instance.language` - a static - so
/// changing it rebuilt nothing: the widget was the same widget, and Flutter does
/// not rebuild a child that did not change. The app forced the rebuild by giving
/// every route a new key, which throws the screen away and builds it again from
/// its constructor: the state is lost, and the screen's own work - a design, a
/// list, a drawing - runs again on the frame of the tap. That is the hang he
/// described when he switched the language.
///
/// This publishes the language as an inherited value instead. A screen that
/// depends on it is marked dirty and rebuilt **in place**, keeping its state and
/// its work, which is what a change of words should cost.
class LanguageScope extends InheritedWidget {
  const LanguageScope({super.key, required this.code, required super.child});

  /// 'ar' or 'en'.
  final String code;

  static String of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.code ?? 'en';

  @override
  bool updateShouldNotify(LanguageScope oldWidget) => oldWidget.code != code;
}

/// Rebuilds [child] in place when the language changes.
///
/// The child is usually a `const` widget - `const BeamsScreen()` - and an
/// identical widget is never rebuilt, so a wrapper alone would change nothing.
/// The element is asked to rebuild itself instead: same element, same State,
/// same work already done, new words.
class LanguageRebuild extends StatefulWidget {
  const LanguageRebuild({super.key, required this.child});

  final Widget child;

  @override
  State<LanguageRebuild> createState() => _LanguageRebuildState();
}

class _LanguageRebuildState extends State<LanguageRebuild> {
  final GlobalKey _child = GlobalKey();
  String? _code;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = LanguageScope.of(context);
    if (_code != null && _code != code) {
      // The words changed. The screen is rebuilt where it stands: no new key,
      // no disposal, no second design. One frame later, because an element
      // cannot be marked dirty while the tree is being built.
      final element = _child.currentContext;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (element is! Element || !element.mounted) return;
        // The page itself is the child of this subtree: marking the subtree
        // would rebuild this wrapper and hand the page the same widget, which
        // Flutter does not rebuild. The page's own element is what has to be
        // marked.
        element.visitChildElements((child) => child.markNeedsBuild());
      });
    }
    _code = code;
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _child, child: widget.child);
}
