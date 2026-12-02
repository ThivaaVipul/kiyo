import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart' show sha256;
import 'package:http/http.dart' as http;
import 'package:kiyo/core/update/updates.dart';
import 'package:path_provider/path_provider.dart';

/// A download's progress: the bytes received so far of [total], which is 0 when the size is unknown.
typedef DownloadProgress = void Function(int received, int total);

/// The updates folder in the app's cache, where a new version's APK waits for Android's installer.
abstract interface class ApkDownloads {
  /// Downloads [release]'s APK into the folder. Completing [cancel] stops it; a stopped or failed download leaves no
  /// file behind. An APK already downloaded in full is returned as it is, for the caller to check again.
  Future<File> download(Release release, {required DownloadProgress onProgress, required Future<void> cancel});

  /// [apk]'s SHA-256, in lowercase hex.
  Future<String> sha256Of(File apk);

  /// Removes [apk]: a download that failed its check or its install.
  Future<void> delete(File apk);

  /// Removes the APKs of [installed] and older builds, and anything else left in the folder.
  Future<void> cleanUp(int installed);
}

/// Streams the APK with package:http into the cache's updates/ folder, which MainActivity's FileProvider serves to
/// the installer.
class CacheApkDownloads implements ApkDownloads {
  CacheApkDownloads({http.Client? client, Future<Directory> Function()? cache, this.stallLimit = defaultStallLimit})
    : _client = client ?? http.Client(),
      _cache = cache ?? getTemporaryDirectory;

  final http.Client _client;
  final Future<Directory> Function() _cache;

  /// A download that receives nothing for this long has lost its connection, so it fails instead of hanging.
  final Duration stallLimit;
  static const defaultStallLimit = Duration(seconds: 30);

  Future<Directory> get _folder async => Directory('${(await _cache()).path}/updates');

  @override
  Future<File> download(Release release, {required DownloadProgress onProgress, required Future<void> cancel}) async {
    final folder = await (await _folder).create(recursive: true);
    final apk = File('${folder.path}/${release.apkName}');
    // A download finished before the app was closed, say while Android asked to allow installs from Kiyo.
    if (await apk.exists()) return apk;
    final part = File('${apk.path}.part');
    try {
      final response = await _client.send(
        http.AbortableRequest('GET', release.apk, abortTrigger: cancel)..headers['User-Agent'] = userAgent,
      );
      if (response.statusCode != 200) {
        await response.stream.drain<void>();
        throw HttpException('The download answered ${response.statusCode}', uri: release.apk);
      }
      final total = response.contentLength ?? release.size ?? 0;
      final out = await part.open(mode: FileMode.write);
      try {
        var received = 0;
        await for (final chunk in response.stream.timeout(stallLimit)) {
          await out.writeFrom(chunk);
          received += chunk.length;
          onProgress(received, total);
        }
      } finally {
        await out.close();
      }
      return await part.rename(apk.path);
    } on Object {
      if (await part.exists()) await part.delete();
      rethrow;
    }
  }

  @override
  Future<String> sha256Of(File apk) => sha256OfFile(apk.path);

  @override
  Future<void> delete(File apk) async {
    if (await apk.exists()) await apk.delete();
  }

  @override
  Future<void> cleanUp(int installed) async {
    final folder = await _folder;
    if (!await folder.exists()) return;
    for (final entry in await folder.list().toList()) {
      final build = buildOfApk(entry.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty));
      if (build == null || build <= installed) await entry.delete(recursive: true);
    }
  }
}

/// The SHA-256 of the file at [path], in lowercase hex. Worked out in another isolate: hashing tens of megabytes
/// would hold up the UI on a slow phone.
Future<String> sha256OfFile(String path) =>
    Isolate.run(() async => (await sha256.bind(File(path).openRead()).first).toString());
