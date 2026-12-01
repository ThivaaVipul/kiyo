import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/update/updates.dart';
import 'package:kiyo/features/settings/cubit/feedback_settings_cubit.dart';
import 'package:kiyo/features/settings/cubit/settings_cubit.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/features/update/widgets/update_banner.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/whole_word_text.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => FeedbackSettingsCubit(context.read<SettingsCubit>().store),
    child: const _SettingsView(),
  );
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final language = context.watch<SettingsCubit>().state.languageCode;
    final feedback = context.watch<FeedbackSettingsCubit>();
    final updates = context.watch<UpdateCubit>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(l10n.settingsLanguage, style: text.titleMedium),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'ta', label: Text(l10n.languageTamil)),
                ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
              ],
              selected: {language},
              showSelectedIcon: false,
              onSelectionChanged: (picked) => context.read<SettingsCubit>().setLanguage(picked.single),
            ),
            const SizedBox(height: 24),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: WholeWordText(l10n.settingsSound, style: text.bodyLarge!, textAlign: TextAlign.start),
              value: feedback.state.sound,
              onChanged: feedback.setSound,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: WholeWordText(l10n.settingsVibration, style: text.bodyLarge!, textAlign: TextAlign.start),
              value: feedback.state.vibration,
              onChanged: feedback.setVibration,
            ),
            const SizedBox(height: 32),
            const UpdateBanner(),
            Text(
              installedBuild > 0 ? l10n.settingsVersion(versionOf(installedBuild)) : l10n.settingsLocalBuild,
              style: text.bodyLarge,
            ),
            if (updates.enabled) ...[
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(
                  onPressed: updates.state is UpdateChecking ? null : updates.checkNow,
                  child: Text(l10n.settingsCheckUpdates),
                ),
              ),
              const SizedBox(height: 8),
              switch (updates.state) {
                UpdateLatest() => Text(l10n.updateLatest, style: text.bodyMedium),
                UpdateFailed() => Text(l10n.updateFailed, style: text.bodyMedium),
                _ => const SizedBox.shrink(),
              },
            ],
          ],
        ),
      ),
    );
  }
}
