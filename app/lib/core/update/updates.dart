import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:http/http.dart' as http;

/// This build's number. The release workflow sets it (`KIYO_BUILD`); local builds have 0 and never look for updates.
const installedBuild = int.fromEnvironment('KIYO_BUILD');

/// `github` builds look for new releases themselves; `play` builds leave updates to Google Play.
const updateChannel = String.fromEnvironment('KIYO_CHANNEL', defaultValue: 'github');

/// True when this build looks for updates on GitHub Releases.
bool get updatesEnabled => installedBuild > 0 && updateChannel == 'github';

/// A release's build number, as the release workflow numbers them:
/// major * 1,000,000 + minor * 1,000 + patch. Null for anything else.
int? buildOf(String version) {
  final match = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)$').firstMatch(version.trim());
  if (match == null) return null;
  final [major, minor, patch] = [for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
  if (minor >= 1000 || patch >= 1000) return null;
  return major * 1000000 + minor * 1000 + patch;
}

/// "0.4.0" for build 4000.
String versionOf(int build) => '${build ~/ 1000000}.${build ~/ 1000 % 1000}.${build % 1000}';

/// The APK flavour a release carries for this processor, or null for one Kiyo doesn't ship for.
String? apkAbi(Abi abi) => switch (abi) {
  Abi.androidArm64 => 'arm64',
  Abi.androidArm => 'arm',
  _ => null,
};

/// A published version and the APK for this phone.
class Release extends Equatable {
  const Release({required this.build, required this.apk});

  final int build;
  final Uri apk;

  String get version => versionOf(build);

  @override
  List<Object?> get props => [build, apk];
}

/// The latest release from GitHub's answer, if it carries the APK for [abi].
Release? parseRelease(Object? json, String abi) {
  if (json is! Map) return null;
  final tag = json['tag_name'];
  final build = tag is String ? buildOf(tag) : null;
  if (build == null) return null;
  final name = 'kiyo-${versionOf(build)}-$abi.apk';
  final assets = json['assets'];
  for (final asset in assets is List ? assets : const <Object?>[]) {
    if (asset is Map && asset['name'] == name) {
      final url = asset['browser_download_url'];
      if (url is String) return Release(build: build, apk: Uri.parse(url));
    }
  }
  return null;
}

/// Where new versions are announced.
abstract interface class UpdateSource {
  /// The latest release with an APK for this phone, or null; throws when it can't be reached.
  Future<Release?> latest();
}

class GitHubReleases implements UpdateSource {
  GitHubReleases({http.Client? client, String? abi})
    : _client = client ?? http.Client(),
      _abi = abi ?? apkAbi(Abi.current());

  final http.Client _client;
  final String? _abi;
  static final _latest = Uri.parse('https://api.github.com/repos/ThivaaVipul/kiyo/releases/latest');

  @override
  Future<Release?> latest() async {
    final abi = _abi;
    if (abi == null) return null;
    final response = await _client.get(
      _latest,
      headers: {'Accept': 'application/vnd.github+json', 'User-Agent': 'Kiyo/${versionOf(installedBuild)}'},
    );
    // GitHub answers 404 until the first release exists.
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) throw HttpException('GitHub answered ${response.statusCode}');
    return parseRelease(jsonDecode(utf8.decode(response.bodyBytes)), abi);
  }
}
