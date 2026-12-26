// The last few things that went wrong, kept where a report can quote them.
//
// He cannot send a stack trace and a console log from a phone in his hand, so
// the app keeps the last lines itself and a defect report carries them. Two
// rules: it is a ring buffer, because a phone that runs for a week must not
// grow a file; and nothing here is a channel for a secret - the API key is
// never written to it, and the report redacts anything that looks like one.
import 'dart:collection';

class AppLog {
  AppLog._();

  static const int _keep = 200;
  static final Queue<String> _lines = Queue<String>();

  /// One line, stamped. The stamp is the app's clock at the moment it happened,
  /// which is what a report needs to line a failure up with a tap.
  static void add(String line) {
    final now = DateTime.now();
    final stamp =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';
    _lines.addLast('$stamp $line');
    while (_lines.length > _keep) {
      _lines.removeFirst();
    }
  }

  static List<String> get lines => List<String>.unmodifiable(_lines);

  static void clear() => _lines.clear();
}
