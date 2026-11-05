import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

/// Starts the app: framework bindings, error handling, system UI, then the root widget.
///
/// Phase 2 adds opening the database, running migrations and seeding the exercise dataset here,
/// before the first frame, so screens never see a half-initialised store.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Errors stay on the device. A rotating local log the user can export arrives with Settings.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught: $error\n$stack');
    return true;
  };

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  runApp(const ProviderScope(child: SetwiseApp()));
}
