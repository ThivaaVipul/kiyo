import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/update/updates.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/whole_word_text.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] in the browser: the release page, when the update can't be downloaded in the app.
Future<bool> openInBrowser(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// A card while a newer version is on offer: Update, then the download's progress with Cancel, then Install for when
/// the learner comes back from Android's installer; Try again and the release page when the download fails. Nothing
/// otherwise.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, this.open = openInBrowser});

  final Future<bool> Function(Uri) open;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final updates = context.read<UpdateCubit>();
    return BlocBuilder<UpdateCubit, UpdateState>(
      builder: (context, state) => switch (state) {
        UpdateReady(:final release) => _UpdateCard(
          title: l10n.updateReady(release.version),
          detail: switch (release.size) {
            final bytes? => l10n.updateSize(math.max(1, (bytes / 1000000).round())),
            null => null,
          },
          actions: [
            TextButton(onPressed: updates.dismiss, child: Text(l10n.updateDismiss)),
            FilledButton(onPressed: updates.download, child: Text(l10n.updateAction)),
          ],
        ),
        UpdateDownloading(:final release, :final percent) => _UpdateCard(
          title: l10n.updateDownloading(release.version),
          progress: Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: percent == null ? null : percent / 100,
                  semanticsLabel: l10n.updateDownloading(release.version),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(onPressed: updates.cancel, child: Text(l10n.updateCancel)),
            ],
          ),
        ),
        UpdateDownloaded(:final release) => _UpdateCard(
          title: l10n.updateInstallReady(release.version),
          actions: [
            TextButton(onPressed: updates.dismiss, child: Text(l10n.updateDismiss)),
            FilledButton(onPressed: updates.install, child: Text(l10n.updateInstall)),
          ],
        ),
        UpdateDownloadFailed() => _UpdateCard(
          title: l10n.updateDownloadFailed,
          actions: [
            TextButton.icon(
              onPressed: () => open(releasesPage),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(l10n.updateReleasePage),
            ),
            FilledButton(onPressed: updates.download, child: Text(l10n.updateRetry)),
          ],
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({required this.title, this.detail, this.progress, this.actions = const []});

  final String title;
  final String? detail;

  /// The download's bar with its Cancel, in place of [actions].
  final Widget? progress;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final detail = this.detail;
    final progress = this.progress;
    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: WholeWordText(title, style: text.titleMedium!, textAlign: TextAlign.start),
            ),
            if (detail != null) Text(detail, style: text.bodyMedium!.copyWith(color: KiyoColors.of(context).inkSoft)),
            if (progress != null)
              Padding(padding: const EdgeInsets.only(top: 4), child: progress)
            else
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(alignment: WrapAlignment.end, spacing: 8, children: actions),
              ),
          ],
        ),
      ),
    );
  }
}
