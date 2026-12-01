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
      {'name': name, 'browser_download_url': 'https://github.com/x/releases/download/$tag/$name'},
  ],
};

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
  });

  test('each processor gets its own APK', () {
    expect(apkAbi(Abi.androidArm64), 'arm64');
    expect(apkAbi(Abi.androidArm), 'arm');
    expect(apkAbi(Abi.androidX64), isNull);
  });

  group('parseRelease', () {
    final answer = githubAnswer('v0.2.0', ['kiyo-0.2.0-arm64.apk', 'kiyo-0.2.0-arm.apk', 'SHA256SUMS.txt']);

    test('picks the APK for this phone', () {
      final release = parseRelease(answer, 'arm')!;
      expect(release.version, '0.2.0');
      expect(release.apk.pathSegments.last, 'kiyo-0.2.0-arm.apk');
    });

    test('is null without that APK or a version tag', () {
      expect(parseRelease(githubAnswer('v0.2.0', ['kiyo-0.2.0-arm64.apk']), 'arm'), isNull);
      expect(parseRelease(githubAnswer('nightly', ['kiyo-0.2.0-arm.apk']), 'arm'), isNull);
      expect(parseRelease('not json', 'arm'), isNull);
    });
  });

  group('GitHubReleases', () {
    GitHubReleases releases(int status, Object body) =>
        GitHubReleases(abi: 'arm64', client: MockClient((request) async => http.Response(jsonEncode(body), status)));

    test('reads the latest release', () async {
      final release = await releases(200, githubAnswer('v0.3.1', ['kiyo-0.3.1-arm64.apk'])).latest();
      expect(release?.build, 3001);
    });

    test('is null before the first release', () async {
      expect(await releases(404, {'message': 'Not Found'}).latest(), isNull);
    });

    test('throws when GitHub fails', () {
      expect(releases(503, {}).latest(), throwsA(isA<HttpException>()));
    });
  });
}
