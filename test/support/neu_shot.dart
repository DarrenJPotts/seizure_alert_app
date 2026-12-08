import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';

/// True when screenshots were asked for:
/// `flutter test --dart-define=NEU_SHOTS=true <file>`.
const bool neuShotsEnabled = bool.fromEnvironment('NEU_SHOTS');

/// Pumps [screen] at phone size in the Neumorphic theme with real fonts and
/// shadows, and writes `build/neu_shots/<name>.png` so it can be compared
/// with the neumorphic design boards. Does nothing unless [neuShotsEnabled].
Future<void> neuShot(
  WidgetTester tester,
  String name,
  Widget screen, {
  bool dark = false,
  Size size = const Size(390, 844),
  Future<void> Function(WidgetTester tester)? before,
}) async {
  if (!neuShotsEnabled) return;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final bool shadows = debugDisableShadows;
  debugDisableShadows = false;
  try {
    await tester.runAsync(() async {
      await (FontLoader('DMSans')
            ..addFont(rootBundle.load('assets/fonts/DMSans-Regular.ttf'))
            ..addFont(rootBundle.load('assets/fonts/DMSans-Medium.ttf'))
            ..addFont(rootBundle.load('assets/fonts/DMSans-SemiBold.ttf'))
            ..addFont(rootBundle.load('assets/fonts/DMSans-Bold.ttf')))
          .load();
      await (FontLoader('MaterialIcons')
            ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
          .load();
    });
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: GetMaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark
              ? AppTheme.darkFor(AppDesignStyle.neumorphic)
              : AppTheme.lightFor(AppDesignStyle.neumorphic),
          home: MediaQuery(
            data: MediaQueryData(size: size),
            child: screen,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    if (before != null) await before(tester);
    await tester.runAsync(() async {
      final RenderRepaintBoundary boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 1);
      final ByteData bytes = (await image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!;
      await Directory('build/neu_shots').create(recursive: true);
      await File(
        'build/neu_shots/$name${dark ? '-dark' : ''}.png',
      ).writeAsBytes(bytes.buffer.asUint8List());
      image.dispose();
    });
  } finally {
    debugDisableShadows = shadows;
  }
}
