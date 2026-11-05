import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/lifecycle/app_service.dart';

/// Plans workout and check-in reminders (D22). Phase 5 foundation stub: the reminders build
/// replaces this with the real service. The provider name and type are the contract with
/// `lib/app/app.dart`.
final reminderServiceProvider = Provider<AppService>((ref) => const NoopAppService());
