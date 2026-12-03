import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/core/update/updates.dart';
import 'package:kiyo/features/settings/cubit/daily_settings_cubit.dart';
import 'package:kiyo/features/settings/cubit/feedback_settings_cubit.dart';
import 'package:kiyo/features/settings/cubit/settings_cubit.dart';
import 'package:kiyo/features/settings/cubit/speaking_cubit.dart';
import 'package:kiyo/features/settings/widgets/reminder_time.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/features/update/widgets/update_banner.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/whole_word_text.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (context) => FeedbackSettingsCubit(context.read<SettingsCubit>().store)),
      BlocProvider(create: (context) => SpeakingCubit(context.read<SettingsCubit>().store)),
      BlocProvider(
        create: (context) =>
            DailySettingsCubit(store: context.read<SettingsCubit>().store, reminder: context.read<Reminder>()),
      ),
    ],
    child: const _SettingsView(),
  );
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  Future<void> _setLanguage(BuildContext context, String code) async {
    final settings = context.read<SettingsCubit>();
    final daily = context.read<DailySettingsCubit>();
    await settings.setLanguage(code);
    // A reminder already set speaks the language it was set in.
    final words = lookupAppLocalizations(settings.state);
    await daily.relabel(title: words.reminderNotificationTitle, body: words.reminderNotificationBody);
  }

  /// Turns the reminder on, or moves it to [at]; says so when notifications are blocked.
  Future<void> _remind(BuildContext context, int at) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final daily = context.read<DailySettingsCubit>();
    final allowed = await daily.setReminder(
      at,
      title: l10n.reminderNotificationTitle,
      body: l10n.reminderNotificationBody,
    );
    if (!allowed) messenger.showSnackBar(SnackBar(content: Text(l10n.settingsReminderBlocked)));
  }

  Future<void> _move(BuildContext context, int minutes) async {
    final picked = await pickReminder(context, minutes);
    if (picked != null && context.mounted) await _remind(context, picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final language = context.watch<SettingsCubit>().state.languageCode;
    final daily = context.watch<DailySettingsCubit>();
    final feedback = context.watch<FeedbackSettingsCubit>();
    final speaking = context.watch<SpeakingCubit>();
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
              onSelectionChanged: (picked) => _setLanguage(context, picked.single),
            ),
            const SizedBox(height: 28),
            Text(l10n.settingsGoal, style: text.titleMedium),
            WholeWordText(l10n.settingsGoalHint, style: text.bodySmall!, textAlign: TextAlign.start),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: [
                for (final sessions in DailySettingsCubit.goals)
                  ButtonSegment(value: sessions, label: Text('$sessions')),
              ],
              selected: {daily.state.goal},
              showSelectedIcon: false,
              onSelectionChanged: (picked) => daily.setGoal(picked.single),
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: WholeWordText(l10n.settingsReminder, style: text.bodyLarge!, textAlign: TextAlign.start),
              value: daily.state.reminder != null,
              onChanged: (on) => on ? _remind(context, DailySettingsCubit.defaultReminder) : daily.turnOffReminder(),
            ),
            if (daily.state.reminder case final minutes?)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Tooltip(
                  message: l10n.settingsReminderTime,
                  child: OutlinedButton.icon(
                    onPressed: () => _move(context, minutes),
                    icon: const Icon(Icons.schedule_rounded),
                    label: Text(formatReminder(context, minutes)),
                  ),
                ),
              ),
            const SizedBox(height: 12),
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
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: WholeWordText(l10n.settingsSpeaking, style: text.bodyLarge!, textAlign: TextAlign.start),
              value: speaking.state,
              onChanged: speaking.set,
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
                  onPressed: switch (updates.state) {
                    UpdateChecking() || UpdateDownloading() => null,
                    _ => updates.checkNow,
                  },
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
