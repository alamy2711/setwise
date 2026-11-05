import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';

import '../../helpers/pump.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the art parses and every dataset muscle is drawn on at least one side', () async {
    final art = await BodyArt.ensureLoaded(rootBundle);
    expect(art.front.pieces.length, greaterThan(100));
    expect(art.back.pieces.length, greaterThan(60));
    final dataset = jsonDecode(File('assets/dataset/exercises.json').readAsStringSync()) as Map<String, Object?>;
    final muscles = [for (final m in dataset['muscles']! as List) (m as Map)['id'] as String];
    expect(muscles, hasLength(17));
    for (final id in muscles) {
      expect({...art.front.muscles, ...art.back.muscles}, contains(id), reason: id);
    }
    expect(art.front.boundsOf({'chest'}), isNotNull);
    expect(art.back.boundsOf({'chest'}), isNull);
    expect(art.back.boundsOf({'lats', 'hamstrings'}), isNotNull);
  });

  testWidgets('a body map paints and carries its label', (tester) async {
    await tester.runAsync(() => BodyArt.ensureLoaded(rootBundle));
    await pumpSw(
      tester,
      const SizedBox(
        width: 120,
        height: 120,
        child: SwBodyMap(primary: {'chest'}, secondary: {'triceps'}, focus: true, semanticLabel: 'Chest, triceps'),
      ),
    );
    expect(find.bySemanticsLabel('Chest, triceps'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
