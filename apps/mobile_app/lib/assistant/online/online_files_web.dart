// The browser build's settings: the session only.
//
// The browser build exists to look at a screen. It does not keep a key, and it
// does not pretend to: a key typed there lives until the tab closes and is
// never written to browser storage.
import 'online_store.dart';

Future<OnlineFiles> openOnlineFiles() async => _MemoryOnlineFiles();

class _MemoryOnlineFiles implements OnlineFiles {
  final Map<String, String> _files = {};

  @override
  Future<String?> read(String name) async => _files[name];

  @override
  Future<void> write(String name, String data) async => _files[name] = data;

  @override
  Future<void> remove(String name) async => _files.remove(name);
}
