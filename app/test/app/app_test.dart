import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/app.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../support/fakes.dart';

void main() {
  final tamil = lookupAppLocalizations(const Locale('ta'));
  final english = lookupAppLocalizations(const Locale('en'));

  Widget app({FakeUpdateSource? updates, bool updatesOn = false}) => KiyoApp(
    store: FakeSettingsStore(),
    updates: updates ?? FakeUpdateSource(),
    installed: 1000,
    updatesOn: updatesOn,
  );

  testWidgets('opens in Tamil', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text(tamil.homeHeadline), findsOneWidget);
  });

  testWidgets('switches to English in Settings', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(tamil.settingsTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.languageEnglish));
    await tester.pumpAndSettle();
    expect(find.text(english.settingsTitle), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(english.homeHeadline), findsOneWidget);
  });

  testWidgets('shows a newer release on Home', (tester) async {
    await tester.pumpWidget(app(updates: FakeUpdateSource(release: releaseOf('0.2.0')), updatesOn: true));
    await tester.pumpAndSettle();
    expect(find.text(tamil.updateReady('0.2.0')), findsOneWidget);
    await tester.tap(find.text(tamil.updateDismiss));
    await tester.pumpAndSettle();
    expect(find.text(tamil.updateReady('0.2.0')), findsNothing);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('fits at text scale $scale', (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(app(updates: FakeUpdateSource(release: releaseOf('0.2.0')), updatesOn: true));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(tamil.settingsTitle));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
