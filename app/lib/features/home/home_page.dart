import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/features/update/widgets/update_banner.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// A stand-in until the course path arrives in M4.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settingsTitle,
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const UpdateBanner(),
            WholeWordText(l10n.homeHeadline, style: text.headlineMedium!, textAlign: TextAlign.start),
            const SizedBox(height: 8),
            WholeWordText(l10n.homeSoon, style: text.bodyLarge!, textAlign: TextAlign.start),
          ],
        ),
      ),
    );
  }
}
