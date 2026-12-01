import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/features/settings/cubit/settings_cubit.dart';
import 'package:kiyo/features/settings/settings_page.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../../support/fakes.dart';

void main() {
  Widget page(FakeSettingsStore store) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => SettingsCubit(store)),
      BlocProvider(
        create: (_) => UpdateCubit(source: FakeUpdateSource(), store: store, installed: 1000, enabled: false),
      ),
    ],
    child: BlocBuilder<SettingsCubit, Locale>(
      builder: (context, locale) => MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const SettingsPage(),
      ),
    ),
  );

  bool isOn(WidgetTester tester, String title) =>
      tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, title)).value;

  for (final language in SettingsCubit.languages) {
    final l10n = lookupAppLocalizations(Locale(language));

    testWidgets('shows and flips the sound and vibration switches in $language', (tester) async {
      final store = FakeSettingsStore(language: language);
      await tester.pumpWidget(page(store));
      await tester.pumpAndSettle();
      expect(isOn(tester, l10n.settingsSound), isTrue);
      expect(isOn(tester, l10n.settingsVibration), isTrue);

      await tester.tap(find.text(l10n.settingsSound));
      await tester.pumpAndSettle();
      expect(isOn(tester, l10n.settingsSound), isFalse);
      expect((store.sound, store.vibration), (false, true));

      await tester.tap(find.text(l10n.settingsVibration));
      await tester.pumpAndSettle();
      expect(isOn(tester, l10n.settingsVibration), isFalse);
      expect((store.sound, store.vibration), (false, false));
    });
  }

  testWidgets('opens with the saved switches', (tester) async {
    final tamil = lookupAppLocalizations(const Locale('ta'));
    await tester.pumpWidget(page(FakeSettingsStore(vibration: false)));
    await tester.pumpAndSettle();
    expect(isOn(tester, tamil.settingsSound), isTrue);
    expect(isOn(tester, tamil.settingsVibration), isFalse);
  });

  testWidgets('fits in Tamil at double text size', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(page(FakeSettingsStore()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(lookupAppLocalizations(const Locale('ta')).settingsVibration), findsOneWidget);
  });
}
