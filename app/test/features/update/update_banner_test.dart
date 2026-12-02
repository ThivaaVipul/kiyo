import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/update/updates.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/features/update/widgets/update_banner.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../../app/app_harness.dart' show phoneView;
import '../../support/fakes.dart';
import '../../ui/ui_harness.dart' show loadFonts;

/// The banner at the top of a page, as Home shows it, over a real cubit with fake downloads.
class _Banner {
  final downloads = FakeApkDownloads();
  final installer = FakeApkInstaller();
  final opened = <Uri>[];
  late final cubit = UpdateCubit(
    source: FakeUpdateSource(release: releaseOf('0.4.1')),
    downloads: downloads,
    installer: installer,
    store: FakeSettingsStore(),
    installed: 4000,
    enabled: true,
  );

  Widget build(String language) => BlocProvider.value(
    value: cubit,
    child: MaterialApp(
      theme: KiyoTheme.light(),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(KiyoShape.gutter),
          children: [
            UpdateBanner(
              open: (uri) async {
                opened.add(uri);
                return true;
              },
            ),
          ],
        ),
      ),
    ),
  );
}

enum _Shown { ready, downloading, failed, downloaded }

void main() {
  setUpAll(loadFonts);

  /// Shows the banner in [language] with the update in the [shown] state.
  Future<_Banner> show(WidgetTester tester, String language, _Shown shown) async {
    final banner = _Banner();
    addTearDown(banner.cubit.close);
    await tester.pumpWidget(banner.build(language));
    await banner.cubit.checkNow();
    switch (shown) {
      case _Shown.ready:
        break;
      case _Shown.downloading:
        banner.downloads
          ..steps = [40]
          ..hold = Completer<void>();
        unawaited(banner.cubit.download());
      case _Shown.failed:
        banner.downloads.error = const SocketException('connection reset');
        await banner.cubit.download();
        banner.downloads.error = null;
      case _Shown.downloaded:
        await banner.cubit.download();
    }
    await tester.pump();
    return banner;
  }

  for (final language in ['ta', 'en']) {
    final l10n = lookupAppLocalizations(Locale(language));

    testWidgets('offers the update with its size, then shows the download with Cancel, in $language', (tester) async {
      phoneView(tester);
      final banner = await show(tester, language, _Shown.ready);
      expect(find.text(l10n.updateReady('0.4.1')), findsOneWidget);
      expect(find.text(l10n.updateSize(24)), findsOneWidget);
      expect(find.text(l10n.updateDismiss), findsOneWidget);

      banner.downloads
        ..steps = [40]
        ..hold = Completer<void>();
      await tester.tap(find.text(l10n.updateAction));
      await tester.pump();
      expect(find.text(l10n.updateDownloading('0.4.1')), findsOneWidget);
      expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.4);

      await tester.tap(find.text(l10n.updateCancel));
      await tester.pump();
      expect(find.text(l10n.updateAction), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(banner.installer.opened, isEmpty);
    });

    testWidgets('a failed download offers Try again and the download page, in $language', (tester) async {
      phoneView(tester);
      final banner = await show(tester, language, _Shown.failed);
      expect(find.text(l10n.updateDownloadFailed), findsOneWidget);

      await tester.tap(find.text(l10n.updateReleasePage));
      await tester.pump();
      expect(banner.opened, [releasesPage]);
      expect(releasesPage.toString(), 'https://github.com/ThivaaVipul/kiyo/releases/latest');

      await tester.tap(find.text(l10n.updateRetry));
      await tester.pump();
      expect(banner.downloads.downloads, hasLength(2));
      expect(banner.installer.opened, ['updates/kiyo-0.4.1-arm64.apk']);
    });

    testWidgets('back from the installer, Install opens it again on the same file, in $language', (tester) async {
      phoneView(tester);
      final banner = await show(tester, language, _Shown.downloaded);
      expect(find.text(l10n.updateInstallReady('0.4.1')), findsOneWidget);

      await tester.tap(find.text(l10n.updateInstall));
      await tester.pump();
      expect(banner.installer.opened, ['updates/kiyo-0.4.1-arm64.apk', 'updates/kiyo-0.4.1-arm64.apk']);
      expect(banner.downloads.downloads, hasLength(1));

      await tester.tap(find.text(l10n.updateDismiss));
      await tester.pump();
      expect(find.byType(Card), findsNothing);
    });

    for (final shown in _Shown.values) {
      testWidgets('fits at double text on a small phone: ${shown.name}, in $language', (tester) async {
        phoneView(tester, size: const Size(360, 640), textScale: 2);
        await show(tester, language, shown);
        expect(find.byType(Card), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('shows nothing without an update on offer', (tester) async {
    final banner = _Banner();
    addTearDown(banner.cubit.close);
    await tester.pumpWidget(banner.build('ta'));
    expect(find.byType(Card), findsNothing);
  });
}
