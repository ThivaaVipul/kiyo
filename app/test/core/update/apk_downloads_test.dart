import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kiyo/core/update/apk_downloads.dart';

import '../../support/fakes.dart';

void main() {
  late Directory cache;
  final release = releaseOf('0.4.1');
  final apk = utf8.encode('an APK, in three chunks');

  setUp(() async => cache = await Directory.systemTemp.createTemp('kiyo_updates_'));
  tearDown(() => cache.delete(recursive: true));

  Directory updates() => Directory('${cache.path}/updates');
  List<String> files() =>
      updates().existsSync() ? [for (final file in updates().listSync()) file.uri.pathSegments.last] : [];

  CacheApkDownloads serving(Stream<List<int>> body, {int status = 200, Duration? stallLimit}) => CacheApkDownloads(
    cache: () async => cache,
    stallLimit: stallLimit ?? CacheApkDownloads.defaultStallLimit,
    client: MockClient.streaming((request, _) async {
      expect(request.url, release.apk);
      return http.StreamedResponse(body, status, contentLength: status == 200 ? apk.length : null);
    }),
  );

  Stream<List<int>> chunks() => Stream.fromIterable([apk.sublist(0, 8), apk.sublist(8, 16), apk.sublist(16)]);

  test('streams the APK into the cache, reporting progress', () async {
    final progress = <(int, int)>[];
    final file = await serving(chunks()).download(
      release,
      onProgress: (received, total) => progress.add((received, total)),
      cancel: Completer<void>().future,
    );
    expect(file.path, '${updates().path}/kiyo-0.4.1-arm64.apk');
    expect(await file.readAsBytes(), apk);
    expect(progress, [(8, apk.length), (16, apk.length), (apk.length, apk.length)]);
    expect(files(), ['kiyo-0.4.1-arm64.apk']);
  });

  test('a download refused by the server leaves nothing', () async {
    final download = serving(
      Stream.value(utf8.encode('Not Found')),
      status: 404,
    ).download(release, onProgress: (_, _) {}, cancel: Completer<void>().future);
    await expectLater(download, throwsA(isA<HttpException>()));
    expect(files(), isEmpty);
  });

  test('a broken connection leaves no part behind', () async {
    final body = StreamController<List<int>>();
    final download = serving(body.stream).download(release, onProgress: (_, _) {}, cancel: Completer<void>().future);
    body
      ..add(apk.sublist(0, 8))
      ..addError(const SocketException('connection reset'));
    await expectLater(download, throwsA(isA<SocketException>()));
    expect(files(), isEmpty);
    await body.close();
  });

  test('a connection that goes quiet fails instead of hanging', () async {
    final body = StreamController<List<int>>();
    final download = serving(
      body.stream,
      stallLimit: const Duration(milliseconds: 50),
    ).download(release, onProgress: (_, _) {}, cancel: Completer<void>().future);
    body.add(apk.sublist(0, 8));
    await expectLater(download, throwsA(isA<TimeoutException>()));
    expect(files(), isEmpty);
    await body.close();
  });

  test('Cancel stops the download and removes the part', () async {
    final body = StreamController<List<int>>();
    final cancel = Completer<void>();
    final downloads = CacheApkDownloads(
      cache: () async => cache,
      // Like IOClient, which ends the response with RequestAbortedException when the trigger fires.
      client: MockClient.streaming((request, _) async {
        unawaited(
          (request as http.Abortable).abortTrigger!.then((_) {
            body
              ..addError(http.RequestAbortedException(request.url))
              ..close();
          }),
        );
        return http.StreamedResponse(body.stream, 200, contentLength: apk.length);
      }),
    );
    final firstChunk = Completer<int>();
    final download = downloads.download(
      release,
      onProgress: (bytes, _) => firstChunk.complete(bytes),
      cancel: cancel.future,
    );
    body.add(apk.sublist(0, 8));
    expect(await firstChunk.future, 8);
    expect(files(), ['kiyo-0.4.1-arm64.apk.part']);
    cancel.complete();
    await expectLater(download, throwsA(isA<http.RequestAbortedException>()));
    expect(files(), isEmpty);
  });

  test('an APK downloaded in full before is handed back without downloading again', () async {
    await updates().create();
    await File('${updates().path}/kiyo-0.4.1-arm64.apk').writeAsBytes(apk);
    final downloads = CacheApkDownloads(
      cache: () async => cache,
      client: MockClient((_) async => fail('downloaded again')),
    );
    final file = await downloads.download(release, onProgress: (_, _) {}, cancel: Completer<void>().future);
    expect(await file.readAsBytes(), apk);
  });

  test('works out the SHA-256 of a file', () async {
    final file = File('${cache.path}/apk')..writeAsBytesSync(apk);
    expect(await CacheApkDownloads(cache: () async => cache).sha256Of(file), sha256.convert(apk).toString());
  });

  test('delete removes the file, and does not mind one already gone', () async {
    final file = File('${cache.path}/apk')..writeAsBytesSync(apk);
    final downloads = CacheApkDownloads(cache: () async => cache);
    await downloads.delete(file);
    await downloads.delete(file);
    expect(file.existsSync(), isFalse);
  });

  test('clean-up keeps only the APKs newer than the installed build', () async {
    await updates().create();
    for (final name in [
      'kiyo-0.4.0-arm64.apk',
      'kiyo-0.4.1-arm64.apk',
      'kiyo-0.4.2-arm.apk',
      'kiyo-0.4.2-arm.apk.part',
    ]) {
      await File('${updates().path}/$name').writeAsString('x');
    }
    await CacheApkDownloads(cache: () async => cache).cleanUp(4001);
    expect(files(), ['kiyo-0.4.2-arm.apk']);
  });

  test('clean-up with nothing downloaded yet does nothing', () async {
    await CacheApkDownloads(cache: () async => cache).cleanUp(4001);
    expect(updates().existsSync(), isFalse);
  });
}
