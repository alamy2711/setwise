import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/lifecycle/app_service.dart';

/// Keeps the home-screen widget current and opens the workout when it is tapped (D24). Phase 5
/// foundation stub: the widget build replaces this with the real service. The provider name and
/// type are the contract with `lib/app/app.dart`.
final homeWidgetServiceProvider = Provider<AppService>((ref) => const NoopAppService());
