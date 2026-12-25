// The phone's private folder for the online settings.
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'online_store.dart';

Future<OnlineFiles> openOnlineFiles() async {
  Directory? found;
  for (final candidate in <Future<Directory> Function()>[
    getApplicationSupportDirectory,
    getApplicationDocumentsDirectory,
    getTemporaryDirectory,
  ]) {
    try {
      found = await candidate();
      break;
    } catch (_) {
      continue;
    }
  }
  final base = found ?? Directory.systemTemp;
  final dir = Directory('${base.path}/assistant');
  if (!await dir.exists()) await dir.create(recursive: true);
  return _IoOnlineFiles(dir);
}

class _IoOnlineFiles implements OnlineFiles {
  _IoOnlineFiles(this.dir);

  final Directory dir;

  @override
  Future<String?> read(String name) async {
    final f = File('${dir.path}/$name');
    if (!await f.exists()) return null;
    return f.readAsString();
  }

  @override
  Future<void> write(String name, String data) async {
    final temp = File('${dir.path}/$name.tmp');
    await temp.writeAsString(data, flush: true);
    // Whole or not at all: a half-written key file is a key that silently
    // stops working.
    await temp.rename('${dir.path}/$name');
  }

  @override
  Future<void> remove(String name) async {
    final f = File('${dir.path}/$name');
    if (await f.exists()) await f.delete();
  }
}
