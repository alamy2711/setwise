import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../domain/template.dart';

/// Template folders, in the user's order.
final templateFoldersProvider =
    StreamProvider<List<TemplateFolder>>((ref) => ref.watch(templateRepositoryProvider).watchFolders());

/// Templates in the user's order (folderless first). The family key says whether archived ones are
/// included. Screens that reorder watch `true` and filter, so move indices match the database.
final templatesProvider = StreamProvider.family<List<TemplateSummary>, bool>(
  (ref, includeArchived) => ref.watch(templateRepositoryProvider).watchTemplates(includeArchived: includeArchived),
);

/// One template with its exercises and sets. Null once it is deleted.
final templateProvider = StreamProvider.family<WorkoutTemplate?, String>(
  (ref, id) => ref.watch(templateRepositoryProvider).watchTemplate(id),
);
