import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/home/widgets/unit_banner.dart';
import 'package:kiyo/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every unit the course teaches has its title in Tamil and English', () async {
    final course = await AssetContentRepository().course();
    final units = {for (final lesson in course.lessons) lesson.unit};
    expect(units, containsAll(['first-words', 'getting-around']));
    for (final language in ['ta', 'en']) {
      final l10n = lookupAppLocalizations(Locale(language));
      for (final unit in units) {
        expect(unitTitle(l10n, unit), isNotNull, reason: '$unit in $language');
      }
    }
    expect(unitTitle(lookupAppLocalizations(const Locale('en')), 'getting-around'), 'Getting around');
  });
}
