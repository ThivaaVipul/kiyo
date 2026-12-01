import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] in the browser, which downloads the APK; Android's installer takes it from there.
Future<bool> openInBrowser(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// A card when a newer version is out; nothing otherwise.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key, this.open = openInBrowser});

  final Future<bool> Function(Uri) open;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<UpdateCubit, UpdateState>(
      builder: (context, state) {
        if (state is! UpdateReady) return const SizedBox.shrink();
        return Card(
          margin: const EdgeInsets.only(bottom: 24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.updateReady(state.release.version), style: Theme.of(context).textTheme.titleMedium),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      TextButton(onPressed: context.read<UpdateCubit>().dismiss, child: Text(l10n.updateDismiss)),
                      FilledButton(onPressed: () => open(state.release.apk), child: Text(l10n.updateAction)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
