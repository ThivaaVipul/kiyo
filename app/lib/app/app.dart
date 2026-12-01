import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/update/updates.dart';
import 'package:kiyo/features/home/home_page.dart';
import 'package:kiyo/features/settings/cubit/settings_cubit.dart';
import 'package:kiyo/features/settings/settings_page.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/l10n/app_localizations.dart';

class KiyoApp extends StatefulWidget {
  const KiyoApp({
    super.key,
    required this.store,
    required this.updates,
    this.installed = installedBuild,
    this.updatesOn = false,
  });

  final SettingsStore store;
  final UpdateSource updates;
  final int installed;

  /// Whether this build looks for new releases (see [updatesEnabled]).
  final bool updatesOn;

  @override
  State<KiyoApp> createState() => _KiyoAppState();
}

class _KiyoAppState extends State<KiyoApp> {
  final _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomePage(),
        routes: [GoRoute(path: 'settings', builder: (context, state) => const SettingsPage())],
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SettingsCubit(widget.store)),
        BlocProvider(
          create: (_) => UpdateCubit(
            source: widget.updates,
            store: widget.store,
            installed: widget.installed,
            enabled: widget.updatesOn,
          )..checkDaily(),
        ),
      ],
      child: BlocBuilder<SettingsCubit, Locale>(
        builder: (context, locale) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: KiyoTheme.light(),
          darkTheme: KiyoTheme.dark(),
          routerConfig: _router,
        ),
      ),
    );
  }
}
