import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';

import 'asr_models.dart';

/// Downloads, unpacks and locates on-device speech models.
///
/// Models live under `<root>/asr/<model name>/`. A model counts as
/// installed only when all four files are present, so an interrupted
/// download or unpack is never used.
class AsrModelStore {
  AsrModelStore(this._root);

  /// Application-support directory (path_provider in the app, a temp dir in
  /// tests). Resolved lazily so construction never blocks start-up.
  final Future<Directory> Function() _root;

  Future<String> dirFor(AsrModelSpec spec) async => '${(await _root()).path}/asr/${spec.name}';

  Future<bool> isInstalled(AsrModelSpec spec) async {
    final dir = await dirFor(spec);
    for (final f in spec.files) {
      if (!File('$dir/$f').existsSync()) return false;
    }
    return true;
  }

  /// Fetches and unpacks [spec]. [onProgress] runs 0..0.9 for the download
  /// and reaches 1 when the files are unpacked.
  Future<String> install(AsrModelSpec spec, {void Function(double)? onProgress, HttpClient? client}) async {
    final dir = await dirFor(spec);
    if (await isInstalled(spec)) {
      onProgress?.call(1);
      return dir;
    }
    final asrRoot = Directory('${(await _root()).path}/asr')..createSync(recursive: true);
    final archive = File('${asrRoot.path}/${spec.name}.tar.bz2');
    final part = File('${archive.path}.part');

    final http = client ?? HttpClient();
    try {
      final res = await (await http.getUrl(Uri.parse(spec.url))).close();
      if (res.statusCode != 200) throw HttpException('model download failed (${res.statusCode})', uri: Uri.parse(spec.url));
      final total = res.contentLength > 0 ? res.contentLength : spec.sizeMb * 1024 * 1024;
      var got = 0;
      final sink = part.openWrite();
      await for (final chunk in res) {
        sink.add(chunk);
        got += chunk.length;
        onProgress?.call((got / total).clamp(0, 1) * 0.9);
      }
      await sink.close();
      part.renameSync(archive.path);
    } finally {
      if (client == null) http.close();
    }

    // Unpacking ~70-120 MB of bzip2 is CPU work: keep it off the UI isolate.
    final archivePath = archive.path;
    final outPath = asrRoot.path;
    await Isolate.run(() => extractFileToDisk(archivePath, outPath));
    archive.deleteSync();
    // Sample recordings shipped in the archive are not needed on the phone.
    final samples = Directory('$dir/test_wavs');
    if (samples.existsSync()) samples.deleteSync(recursive: true);

    if (!await isInstalled(spec)) throw StateError('model ${spec.name} is incomplete after unpacking');
    onProgress?.call(1);
    return dir;
  }

  Future<void> remove(AsrModelSpec spec) async {
    final dir = Directory(await dirFor(spec));
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}
