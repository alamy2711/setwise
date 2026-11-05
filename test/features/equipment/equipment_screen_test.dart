import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/design_system/components/library_tiles.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';

import '../library/library_harness.dart';

void main() {
  testWidgets('creates equipment with a new gym, a lb unit and a step, then lists it', (tester) async {
    final h = await LibraryHarness.pump(tester);
    await h.tap(find.text('Equipment'));
    await h.tap(find.byTooltip('New equipment'));

    await tester.enterText(fieldLabeled('Name'), 'Plate-loaded row');
    await h.tap(find.widgetWithText(SwIconTile, 'Machine'));
    await h.tap(find.widgetWithText(SwChip, 'New gym'));
    await tester.enterText(fieldLabeled('Gym name'), 'City gym');
    await h.tap(find.widgetWithText(SwButton, 'Create'));
    expect(tester.widget<SwChip>(find.widgetWithText(SwChip, 'City gym')).selected, isTrue);
    await h.tap(find.text('lb'));

    // Step: type 5 on the keypad.
    await h.tap(find.text('Step'));
    await h.tap(find.bySemanticsLabel('5'));
    await h.tap(find.text('Done'));
    expect(find.text('± 5 lb', findRichText: true), findsOneWidget);

    await h.tap(find.widgetWithText(SwButton, 'Save'));
    final row = (await h.run(() => h.db.select(h.db.equipment).get())).single;
    expect(row.name, 'Plate-loaded row');
    expect(row.loadUnit, 'lb');
    expect(row.increment, 5);
    expect(row.gymId, isNotNull);

    expect(find.text('Plate-loaded row'), findsOneWidget);
    expect(find.text('lb · ± 5 · City gym'), findsOneWidget, reason: 'the type is the icon');
    await h.dispose();
  });

  testWidgets('requires a name and a type', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.library);
    unawaited(h.router.push<String>(Routes.equipmentNew));
    await h.settle();
    await h.tap(find.widgetWithText(SwButton, 'Save'));
    expect(find.text('Give it a name.'), findsOneWidget);
    expect(find.text('Choose a type.'), findsOneWidget);
    expect(await h.run(() => h.db.select(h.db.equipment).get()), isEmpty);
    await h.dispose();
  });

  testWidgets('detail lists linked exercises with their setup notes and archives', (tester) async {
    final h = await LibraryHarness.pump(tester);
    final repo = h.container.read(equipmentRepositoryProvider);
    final id = await h.run(() async {
      final id = await repo.createEquipment(const EquipmentDraft(name: 'Chest press A', equipmentKindId: 'machine'));
      await repo.link('wger:chestpress', id, setupNotes: 'Seat 4');
      return id;
    });
    unawaited(h.router.push<String>(Routes.equipmentPath(id)));
    await h.settle();

    await tester.dragUntilVisible(find.text('Seat 4'), find.byType(CustomScrollView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Exercises on this machine'), findsOneWidget);
    expect(find.text('Chest press'), findsOneWidget);

    await tester.dragUntilVisible(find.byTooltip('Archive'), find.byType(CustomScrollView).last, const Offset(0, 300));
    await h.tap(find.byTooltip('Archive'));
    expect(find.textContaining('Archived. It'), findsOneWidget);
    expect((await h.run(() => h.db.select(h.db.equipment).get())).single.archivedAt, isNotNull);
    await h.tap(find.byTooltip('Unarchive'));
    expect((await h.run(() => h.db.select(h.db.equipment).get())).single.archivedAt, isNull);
    await h.dispose();
  });
}
