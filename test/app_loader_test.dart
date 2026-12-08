import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:seizure_app/core/widgets/app_loader.dart';

Widget host(Widget child, {bool reduced = false, bool ticker = true}) =>
    MaterialApp(
      theme: AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: TickerMode(
          enabled: ticker,
          child: Center(child: child),
        ),
      ),
    );

void main() {
  for (final style in AppDesignStyle.values) {
    for (final dark in [false, true]) {
      testWidgets('loader survives opacity transitions: $style dark=$dark', (
        tester,
      ) async {
        final visible = ValueNotifier(true);
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.darkFor(style) : AppTheme.lightFor(style),
            home: Center(
              child: ValueListenableBuilder<bool>(
                valueListenable: visible,
                builder: (context, show, child) => AnimatedOpacity(
                  opacity: show ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: child,
                ),
                child: const AppLoader(size: 64),
              ),
            ),
          ),
        );
        for (var i = 0; i < 4; i++) {
          visible.value = !visible.value;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));
          expect(tester.takeException(), isNull);
          await tester.pump(const Duration(milliseconds: 150));
        }
        await tester.pumpWidget(const SizedBox());
        visible.dispose();
      });
    }
  }

  testWidgets(
    'inline loader respects tight constraints and loading semantics',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        host(
          const SizedBox.square(
            dimension: 16,
            child: AppLoader(semanticsLabel: 'Saving profile'),
          ),
        ),
      );
      expect(tester.getSize(find.byType(AppLoader)), const Size(16, 16));
      expect(find.bySemanticsLabel('Saving profile'), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('reduced motion stops frames and resumes when disabled', (
    tester,
  ) async {
    await tester.pumpWidget(host(const AppLoader(), reduced: true));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.pumpWidget(host(const AppLoader()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpWidget(host(const AppLoader(), ticker: false));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('known progress exposes its value without an animation', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(host(const AppLoader(value: 0.75)));
    expect(tester.getSemantics(find.byType(AppLoader)).value, '75%');
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isFalse);
    semantics.dispose();
  });

  if (const bool.fromEnvironment('GENERATE_LOADER_PREVIEW')) {
    testWidgets('render actual loaders in both styles and appearances', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        for (final entry in {
          'DMSans': 'assets/fonts/DMSans-Regular.ttf',
          'RedHatDisplay': 'assets/fonts/RedHatDisplay-Regular.ttf',
          'Doto': 'assets/fonts/Doto-Variable.ttf',
        }.entries) {
          await (FontLoader(
            entry.key,
          )..addFont(rootBundle.load(entry.value))).load();
        }
      });
      final boundaryKey = GlobalKey();
      Widget panel(AppDesignStyle style, bool dark) {
        final theme = dark ? AppTheme.darkFor(style) : AppTheme.lightFor(style);
        return Expanded(
          child: Theme(
            data: theme,
            child: Builder(
              builder: (context) => ColoredBox(
                color: theme.scaffoldBackgroundColor,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      style == AppDesignStyle.neumorphic
                          ? 'NEUMORPHIC'
                          : 'DOT MATRIX',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      dark ? 'Dark' : 'Light',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 36),
                    const AppLoader(size: 100),
                    const SizedBox(height: 36),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppLoader(size: 16),
                        SizedBox(width: 28),
                        AppLoader(size: 24),
                        SizedBox(width: 28),
                        AppLoader(size: 40),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          home: RepaintBoundary(
            key: boundaryKey,
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      panel(AppDesignStyle.neumorphic, false),
                      panel(AppDesignStyle.neumorphic, false),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      panel(AppDesignStyle.neumorphic, true),
                      panel(AppDesignStyle.neumorphic, true),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final output = Directory('build/loader-preview-frames');
      await tester.runAsync(() => output.create(recursive: true));
      for (var i = 0; i < 24; i++) {
        await tester.pump(const Duration(milliseconds: 75));
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final rendered = await boundary.toImage();
          final bytes = (await rendered.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List();
          await File(
            '${output.path}/frame-${i.toString().padLeft(2, '0')}.png',
          ).writeAsBytes(bytes);
          if (i == 6) {
            await File('docs/design/loader-preview.png').writeAsBytes(bytes);
          }
          rendered.dispose();
        });
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
