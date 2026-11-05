import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';

/// Loads Archivo into the test engine, so screenshots show the real type instead of test boxes.
Future<void> loadAppFonts() async {
  final loader = FontLoader(kSwFontFamily)..addFont(rootBundle.load('assets/fonts/Archivo.ttf'));
  await loader.load();
}

/// Renders whatever [tester] has pumped to a PNG at [path], for looking at a screen while building
/// it (not a golden test: nothing is compared). Wrap the pumped tree's root in a
/// [RepaintBoundary] keyed with [screenshotKey]. Call [loadAppFonts] first.
///
/// A phone-sized surface: `tester.view.physicalSize = const Size(1080, 2280)` with
/// `tester.view.devicePixelRatio = 3` gives 360 × 760 dp.
const screenshotKey = ValueKey('screenshot');

Future<void> saveScreenshot(WidgetTester tester, String path) async {
  await BodyArt.ensureLoaded(rootBundle);
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(screenshotKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
