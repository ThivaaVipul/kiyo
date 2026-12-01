import 'package:flutter/material.dart';

import 'package:kiyo/app/app.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/update/updates.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsSettingsStore.open();
  runApp(KiyoApp(store: store, updates: GitHubReleases(), updatesOn: updatesEnabled));
}
