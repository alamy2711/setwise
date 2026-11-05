import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/lifecycle/app_service.dart';

/// Health Connect sync (D20, D21). Phase 5 foundation stub: the Health Connect build replaces this
/// with the real service. The provider name and type are the contract with `lib/app/app.dart`.
final healthServiceProvider = Provider<AppService>((ref) => const NoopAppService());
