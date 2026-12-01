import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/update/updates.dart';
import 'package:url_launcher/url_launcher.dart';

/// Report a mistake: an email about one phrase, to the address release builds get from the `KIYO_REPORT_TO`
/// secret. Builds without it hide the action, so no address sits in the repo.
class MistakeReporter {
  const MistakeReporter({
    this.to = const String.fromEnvironment('KIYO_REPORT_TO'),
    this.build = installedBuild,
    this.open = _openEmailApp,
  });

  final String to;

  /// This build's number, so a report says which version it came from.
  final int build;

  /// Opens an email in the learner's email app; false when there is none.
  final Future<bool> Function(Uri email) open;

  bool get enabled => to.isNotEmpty;

  /// [prompt] heads the body for the learner to write under; the lines after it are for the developer.
  Uri email(Phrase phrase, {required String prompt}) => Uri(
    scheme: 'mailto',
    path: to,
    query: _query({
      'subject': 'Kiyo ${phrase.id}',
      'body': '$prompt\n\n\n---\n${phrase.id}\n${phrase.si}\nKiyo ${build > 0 ? versionOf(build) : 'local'}\n',
    }),
  );

  /// False when reports are off or no email app opened.
  Future<bool> report(Phrase phrase, {required String prompt}) async =>
      enabled && await open(email(phrase, prompt: prompt));
}

Future<bool> _openEmailApp(Uri email) => launchUrl(email, mode: LaunchMode.externalApplication);

// Uri's queryParameters encodes spaces as "+", which mail apps show literally.
String _query(Map<String, String> fields) =>
    fields.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');
