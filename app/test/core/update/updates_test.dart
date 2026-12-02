import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kiyo/core/update/updates.dart';

Map<String, Object?> githubAnswer(String tag, List<String> assets) => {
  'tag_name': tag,
  'assets': [
    for (final name in assets)
      {'name': name, 'size': 23928620, 'browser_download_url': 'https://github.com/x/releases/download/$tag/$name'},
  ],
};

/// Two lines as the release workflow's `sha256sum *.apk` writes them.
final sums =
    '${'32bb' * 16}  kiyo-0.3.0-arm.apk\n'
    '${'3E6E' * 16}  kiyo-0.3.0-arm64.apk\n';

void main() {
  group('build numbers', () {
    test('follow the release workflow', () {
      expect(buildOf('v0.2.3'), 2003);
      expect(buildOf('1.0.0'), 1000000);
      expect(versionOf(2003), '0.2.3');
    });

    test('refuse anything else', () {
      expect(buildOf('v1.2'), isNull);
      expect(buildOf('0.1000.0'), isNull);
      expect(buildOf('latest'), isNull);
    });

    test('come back from an APK name', () {
      expect(apkName(4001, 'arm64'), 'kiyo-0.4.1-arm64.apk');
      expect(buildOfApk('kiyo-0.4.1-arm64.apk'), 4001);
      expect(buildOfApk('kiyo-0.4.1-arm64.apk.part'), isNull);
      expect(buildOfApk('SHA256SUMS.txt'), isNull);
    });
  });

  test('each processor gets its own APK', () {
    expect(apkAbi(Abi.androidArm64), 'arm64');
    expect(apkAbi(Abi.androidArm), 'arm');
    expect(apkAbi(Abi.androidX64), isNull);
  });

  group('parseRelease', () {
    final answer = githubAnswer('v0.2.0', ['kiyo-0.2.0-arm64.apk', 'kiyo-0.2.0-arm.apk', 'SHA256SUMS.txt']);

    test('picks the APK for this phone, its size and the checksums', () {
      final release = parseRelease(answer, 'arm')!;
      expect(release.version, '0.2.0');
      expect(release.apkName, 'kiyo-0.2.0-arm.apk');
      expect(release.apk.pathSegments.last, 'kiyo-0.2.0-arm.apk');
      expect(release.sums.pathSegments.last, 'SHA256SUMS.txt');
      expect(release.size, 23928620);
    });

    test('is null without that APK, the checksums or a version tag', () {
      expect(parseRelease(githubAnswer('v0.2.0', ['kiyo-0.2.0-arm64.apk', 'SHA256SUMS.txt']), 'arm'), isNull);
      expect(parseRelease(githubAnswer('v0.2.0', ['kiyo-0.2.0-arm.apk']), 'arm'), isNull);
      expect(parseRelease(githubAnswer('nightly', ['kiyo-0.2.0-arm.apk', 'SHA256SUMS.txt']), 'arm'), isNull);
      expect(parseRelease('not json', 'arm'), isNull);
    });

    test('leaves out a size GitHub does not give', () {
      final answer = githubAnswer('v0.2.0', ['kiyo-0.2.0-arm.apk', 'SHA256SUMS.txt']);
      ((answer['assets']! as List<Object?>).first! as Map<String, Object?>).remove('size');
      expect(parseRelease(answer, 'arm')!.size, isNull);
    });
  });

  group('parseSums', () {
    test('reads sha256sum lines into lowercase hex by file name', () {
      expect(parseSums(sums), {'kiyo-0.3.0-arm.apk': '32bb' * 16, 'kiyo-0.3.0-arm64.apk': '3e6e' * 16});
    });

    test('takes binary-mode marks and Windows line ends, and skips anything else', () {
      final text = '${'ab' * 32} *kiyo-0.3.0-arm.apk\r\nnot a sum\r\n${'cd' * 31}  short.apk\r\n';
      expect(parseSums(text), {'kiyo-0.3.0-arm.apk': 'ab' * 32});
    });
  });

  group('GitHubReleases', () {
    GitHubReleases releases(int status, Object body) =>
        GitHubReleases(abi: 'arm64', client: MockClient((request) async => http.Response(jsonEncode(body), status)));

    test('reads the latest release', () async {
      final release = await releases(200, githubAnswer('v0.3.1', ['kiyo-0.3.1-arm64.apk', 'SHA256SUMS.txt'])).latest();
      expect(release?.build, 3001);
    });

    test('is null before the first release', () async {
      expect(await releases(404, {'message': 'Not Found'}).latest(), isNull);
    });

    test('throws when GitHub fails', () {
      expect(releases(503, {}).latest(), throwsA(isA<HttpException>()));
    });

    group('sha256Of', () {
      final release = parseRelease(githubAnswer('v0.3.0', ['kiyo-0.3.0-arm64.apk', 'SHA256SUMS.txt']), 'arm64')!;

      GitHubReleases serving(int status, String body) => GitHubReleases(
        abi: 'arm64',
        client: MockClient((request) async {
          expect(request.url, release.sums);
          return http.Response(body, status);
        }),
      );

      test("gives the release's checksum for the APK", () async {
        expect(await serving(200, sums).sha256Of(release), '3e6e' * 16);
      });

      test('throws when the checksums are missing or leave the APK out', () {
        expect(serving(404, 'Not Found').sha256Of(release), throwsA(isA<HttpException>()));
        expect(serving(200, '${'ab' * 32}  other.apk\n').sha256Of(release), throwsA(isA<FormatException>()));
      });
    });
  });
}
