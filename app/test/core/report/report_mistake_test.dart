import 'package:flutter_test/flutter_test.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/report/report_mistake.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Phrase phrase;
  setUpAll(() async => phrase = (await AssetContentRepository().lesson('hello')).phrases.first);

  test('emails the phrase id, its Sinhala and the version under the learner note', () {
    const reporter = MistakeReporter(to: 'reports@example.com', build: 3001);
    final email = reporter.email(phrase, prompt: 'What is wrong?');
    expect(email.scheme, 'mailto');
    expect(email.path, 'reports@example.com');
    expect(email.queryParameters['subject'], 'Kiyo ${phrase.id}');
    final body = email.queryParameters['body']!;
    expect(body, startsWith('What is wrong?'));
    expect(body, contains(phrase.id));
    expect(body, contains(phrase.si));
    expect(body, contains('Kiyo 0.3.1'));
  });

  test('keeps spaces as spaces for mail apps', () {
    const reporter = MistakeReporter(to: 'reports@example.com');
    final query = reporter.email(phrase, prompt: 'What is wrong?').query;
    expect(query, isNot(contains('+')));
    expect(query, contains('What%20is%20wrong'));
  });

  test('names local builds', () {
    const reporter = MistakeReporter(to: 'reports@example.com', build: 0);
    expect(reporter.email(phrase, prompt: '').queryParameters['body'], contains('Kiyo local'));
  });

  test('stays off without an address and opens nothing', () async {
    final opened = <Uri>[];
    final reporter = MistakeReporter(
      to: '',
      open: (uri) async {
        opened.add(uri);
        return true;
      },
    );
    expect(reporter.enabled, isFalse);
    expect(await reporter.report(phrase, prompt: 'x'), isFalse);
    expect(opened, isEmpty);
  });

  test('opens the email app when on', () async {
    final opened = <Uri>[];
    final reporter = MistakeReporter(
      to: 'reports@example.com',
      open: (uri) async {
        opened.add(uri);
        return true;
      },
    );
    expect(await reporter.report(phrase, prompt: 'x'), isTrue);
    expect(opened.single.path, 'reports@example.com');
  });
}
