import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seizure_app/core/controllers/theme_controller/theme_controller.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const AppDesign standard = AppDesign(AppDesignStyle.neumorphic);
  const AppDesign nothing = AppDesign(AppDesignStyle.nothing);

  test('both styles use the same red, for SOS only', () {
    expect(standard.accent, const Color(0xFFD71921));
    expect(nothing.accent, const Color(0xFFD71921));
  });

  test('the red accent keeps white SOS text readable', () {
    final double red = nothing.accent!.computeLuminance();
    final double contrast = (1.0 + 0.05) / (red + 0.05);
    expect(contrast, greaterThanOrEqualTo(4.5));
  });

  test('Nothing is flat: outlines instead of shadows', () {
    expect(nothing.shadows(Brightness.light), isEmpty);
    expect(nothing.raisedSurfaces, isFalse);
    expect(nothing.borderOpacity, greaterThan(standard.borderOpacity));
  });

  test(
    'Nothing headings and numbers use the dot-matrix face; body text does not',
    () {
      final TextTheme text = AppTheme.lightFor(
        AppDesignStyle.nothing,
      ).textTheme;
      expect(text.headlineMedium?.fontFamily, AppDesign.dotFontFamily);
      expect(text.displayLarge?.fontFamily, AppDesign.dotFontFamily);
      expect(text.bodyMedium?.fontFamily, isNot(AppDesign.dotFontFamily));
    },
  );

  test('the standard style is unchanged', () {
    final TextTheme text = AppTheme.lightFor(
      AppDesignStyle.neumorphic,
    ).textTheme;
    expect(text.headlineMedium?.fontFamily, isNot(AppDesign.dotFontFamily));
    expect(standard.cardRadius, 24);
    expect(
      standard.displayFace(const TextStyle(fontSize: 40)).fontFamily,
      isNull,
    );
  });

  test('dark Nothing uses a pure black page', () {
    final ThemeData dark = AppTheme.darkFor(AppDesignStyle.nothing);
    expect(dark.scaffoldBackgroundColor, Colors.black);
  });

  test('the chosen style is remembered', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final ThemeController first = ThemeController(prefs);
    expect(first.resolvedDesign, AppDesign.defaultStyle);

    await first.setDesignStyle(AppDesignStyle.nothing);
    expect(ThemeController(prefs).resolvedDesign, AppDesignStyle.nothing);
  });
}
