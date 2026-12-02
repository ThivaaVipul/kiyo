import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/features/home/widgets/cast_figure.dart';
import 'package:kiyo/features/settings/cubit/settings_cubit.dart';
import 'package:kiyo/features/settings/widgets/reminder_time.dart';
import 'package:kiyo/features/welcome/cubit/welcome_cubit.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/kiyo_button.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// The first open: a hello from the cast, the language, the reminder time; then Home.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => WelcomeCubit(settings: context.read<SettingsStore>(), reminder: context.read<Reminder>()),
    child: const _WelcomeView(),
  );
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView();

  @override
  Widget build(BuildContext context) {
    final step = context.select((WelcomeCubit cubit) => cubit.state.step);
    return PopScope(
      canPop: step == WelcomeStep.hello,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.read<WelcomeCubit>().back();
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // A third of the screen, less with large text, so the buttons stay in view.
              final cast = (constraints.maxHeight * 0.32 / MediaQuery.textScalerOf(context).scale(1)).clamp(
                120.0,
                290.0,
              );
              return SingleChildScrollView(
                padding: const EdgeInsets.all(KiyoShape.gutter),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 2 * KiyoShape.gutter),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Wordmark(),
                      const SizedBox(height: 8),
                      _Cast(step: step, height: cast),
                      const SizedBox(height: 28),
                      AnimatedSwitcher(
                        duration: Motion.blend,
                        child: switch (step) {
                          WelcomeStep.hello => const _Hello(key: ValueKey(WelcomeStep.hello)),
                          WelcomeStep.reminder => const _Reminder(key: ValueKey(WelcomeStep.reminder)),
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineLarge!;
    // A name, not reading matter: it may grow a little with large text, no more.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: Text(
        AppLocalizations.of(context).appTitle,
        textAlign: TextAlign.center,
        style: style.copyWith(color: KiyoColors.of(context).teal.ink, letterSpacing: -0.5),
      ),
    );
  }
}

/// Kavya with Nuwan and Sunil, [height] tall. Kavya cheers hello, and smiles again when the reminder comes up.
class _Cast extends StatelessWidget {
  const _Cast({required this.step, required this.height});

  final WelcomeStep step;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            // Either side of Kavya, close enough to stand as a group at any size.
            Transform.translate(
              offset: Offset(-height * 0.37, 0),
              child: SizedBox(
                height: height * 0.8,
                child: const CastFigure(id: 'nuwan', action: CharacterAction.happy, seed: 2),
              ),
            ),
            Transform.translate(
              offset: Offset(height * 0.37, 0),
              child: SizedBox(
                height: height * 0.84,
                child: const CastFigure(id: 'sunil', action: CharacterAction.happy, seed: 3),
              ),
            ),
            SizedBox(
              height: height,
              child: CastFigure(
                id: 'kavya',
                action: step == WelcomeStep.hello ? CharacterAction.cheer : CharacterAction.happy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hello extends StatelessWidget {
  const _Hello({super.key});

  Future<void> _choose(BuildContext context, String language) async {
    final welcome = context.read<WelcomeCubit>();
    final settings = context.read<SettingsCubit>();
    await settings.setLanguage(language);
    final words = lookupAppLocalizations(settings.state);
    await welcome.relabel(title: words.reminderNotificationTitle, body: words.reminderNotificationBody);
    welcome.next();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWordText(l10n.welcomeTitle, style: text.headlineMedium!),
        const SizedBox(height: 28),
        WholeWordText(l10n.welcomeLanguage, style: text.titleMedium!.copyWith(color: c.inkSoft)),
        const SizedBox(height: 14),
        KiyoButton(label: l10n.languageTamil, tone: KiyoButtonTone.plain, onPressed: () => _choose(context, 'ta')),
        const SizedBox(height: 12),
        KiyoButton(label: l10n.languageEnglish, tone: KiyoButtonTone.plain, onPressed: () => _choose(context, 'en')),
      ],
    );
  }
}

class _Reminder extends StatelessWidget {
  const _Reminder({super.key});

  Future<void> _pick(BuildContext context, int minutes) async {
    final welcome = context.read<WelcomeCubit>();
    final picked = await pickReminder(context, minutes);
    if (picked != null) welcome.setTime(picked);
  }

  Future<void> _remind(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final allowed = await context.read<WelcomeCubit>().remind(
      title: l10n.reminderNotificationTitle,
      body: l10n.reminderNotificationBody,
    );
    if (!allowed) messenger.showSnackBar(SnackBar(content: Text(l10n.welcomeReminderOff)));
    router.go('/');
  }

  Future<void> _skip(BuildContext context) async {
    final router = GoRouter.of(context);
    await context.read<WelcomeCubit>().skip();
    router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    final state = context.watch<WelcomeCubit>().state;
    final time = formatReminder(context, state.time);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWordText(l10n.welcomeReminderTitle, style: text.headlineMedium!),
        const SizedBox(height: 22),
        Center(
          child: Semantics(
            button: true,
            label: l10n.settingsReminderTime,
            value: time,
            excludeSemantics: true,
            child: Ledge(
              border: c.line,
              onTap: state.busy ? null : () => _pick(context, state.time),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 24, 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3).scale(30),
                      color: c.teal.ink,
                    ),
                    const SizedBox(width: 10),
                    // A time never wraps; past the width it shrinks instead.
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(time, maxLines: 1, style: text.headlineLarge!.copyWith(color: c.teal.ink)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 30),
        KiyoButton(label: l10n.welcomeRemind, onPressed: state.busy ? null : () => _remind(context)),
        const SizedBox(height: 12),
        KiyoButton(
          label: l10n.welcomeSkip,
          tone: KiyoButtonTone.plain,
          onPressed: state.busy ? null : () => _skip(context),
        ),
      ],
    );
  }
}
