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

/// Where a learner can always download the latest release by hand.
final releasesPage = Uri.parse('https://github.com/ThivaaVipul/kiyo/releases/latest');

/// Sent with every request; GitHub's API refuses requests without one.
final userAgent = 'Kiyo/${versionOf(installedBuild)}';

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

/// The name a release gives its APK for [abi], as the release workflow and SHA256SUMS.txt write it.
String apkName(int build, String abi) => 'kiyo-${versionOf(build)}-$abi.apk';

/// The build an APK named by [apkName] carries, or null for any other name.
int? buildOfApk(String name) {
  final match = RegExp(r'^kiyo-(\d+\.\d+\.\d+)-\w+\.apk$').firstMatch(name);
  return match == null ? null : buildOf(match[1]!);
}

/// A published version: the APK for this phone and the release's checksums.
class Release extends Equatable {
  const Release({required this.build, required this.apkName, required this.apk, required this.sums, this.size});

  final int build;

  /// The APK's file name, as SHA256SUMS.txt lists it.
  final String apkName;
  final Uri apk;

  /// The release's SHA256SUMS.txt.
  final Uri sums;

  /// The APK's size in bytes, when GitHub says.
  final int? size;

  String get version => versionOf(build);

  @override
  List<Object?> get props => [build, apkName, apk, sums, size];
}

/// The latest release from GitHub's answer, if it carries the APK for [abi] and the checksums to check it against.
Release? parseRelease(Object? json, String abi) {
  if (json is! Map) return null;
  final tag = json['tag_name'];
  final build = tag is String ? buildOf(tag) : null;
  if (build == null) return null;
  final name = apkName(build, abi);
  final apk = _asset(json, name);
  final sums = _asset(json, 'SHA256SUMS.txt');
  if (apk == null || sums == null) return null;
  final size = apk['size'];
  return Release(
    build: build,
    apkName: name,
    apk: Uri.parse(apk['browser_download_url'] as String),
    sums: Uri.parse(sums['browser_download_url'] as String),
    size: size is int && size > 0 ? size : null,
  );
}

/// The release asset called [name], if it has a download link.
Map<Object?, Object?>? _asset(Map<Object?, Object?> release, String name) {
  final assets = release['assets'];
  for (final asset in assets is List ? assets : const <Object?>[]) {
    if (asset is Map && asset['name'] == name && asset['browser_download_url'] is String) return asset;
  }
  return null;
}

/// SHA256SUMS.txt as sha256sum writes it, one `<sha256>  <file name>` line a file: each file's SHA-256, in lowercase
/// hex, by name.
Map<String, String> parseSums(String text) => {
  for (final line in const LineSplitter().convert(text))
    if (_sumLine.firstMatch(line.trimRight()) case final match?) match[2]!: match[1]!.toLowerCase(),
};

// sha256sum marks a file read in binary mode with "*" in place of the second space.
final _sumLine = RegExp(r'^([0-9a-fA-F]{64}) [ *](.+)$');

/// Where new versions are announced.
abstract interface class UpdateSource {
  /// The latest release with an APK for this phone, or null; throws when it can't be reached.
  Future<Release?> latest();

  /// The SHA-256 [release]'s checksums give its APK, in lowercase hex; throws when they can't be read or leave the
  /// APK out.
  Future<String> sha256Of(Release release);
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
      headers: {'Accept': 'application/vnd.github+json', 'User-Agent': userAgent},
    );
    // GitHub answers 404 until the first release exists.
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) throw HttpException('GitHub answered ${response.statusCode}');
    return parseRelease(jsonDecode(utf8.decode(response.bodyBytes)), abi);
  }

  @override
  Future<String> sha256Of(Release release) async {
    final response = await _client.get(release.sums, headers: {'User-Agent': userAgent});
    if (response.statusCode != 200) throw HttpException('GitHub answered ${response.statusCode}', uri: release.sums);
    final sum = parseSums(utf8.decode(response.bodyBytes))[release.apkName];
    if (sum == null) throw FormatException('${release.apkName} is not in the checksums');
    return sum;
  }
}
