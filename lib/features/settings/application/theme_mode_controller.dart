import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';

/// Light, dark or follow the system, persisted in `app_settings`.
final themeModeProvider = Provider<ThemeMode>(
  (ref) => ref.watch(settingsProvider).value?.themeMode ?? ThemeMode.system,
);
