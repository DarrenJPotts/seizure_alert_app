import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:seizure_app/core/constants/shared_pref_keys.dart';
import 'package:seizure_app/core/controllers/theme_controller/theme_controller.dart';
import 'package:seizure_app/core/themes/app_design.dart';
import 'package:seizure_app/core/themes/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'legacy styles resolve to Neumorphic and keep light/dark choice',
    () async {
      for (final style in [
        'nothing',
        'softEditorial',
        'neumorphic',
        'unknown',
      ]) {
        SharedPreferences.setMockInitialValues({
          SharedPrefKeys.designStyle: style,
          SharedPrefKeys.themeMode: 'dark',
        });
        final controller = ThemeController(
          await SharedPreferences.getInstance(),
        );
        expect(controller.resolvedDesign, AppDesignStyle.neumorphic);
        expect(controller.resolvedMode, ThemeMode.dark);
      }
    },
  );
  test('both appearances use Neumorphic surfaces and typography', () {
    expect(AppDesignStyle.values, [AppDesignStyle.neumorphic]);
    final light = AppTheme.lightFor(AppDesignStyle.neumorphic);
    final dark = AppTheme.darkFor(AppDesignStyle.neumorphic);
    expect(light.scaffoldBackgroundColor, AppDesign.neuLight);
    expect(dark.scaffoldBackgroundColor, AppDesign.neuDark);
    expect(light.textTheme.headlineMedium!.fontFamily, 'DMSans');
    expect(dark.textTheme.headlineMedium!.fontFamily, 'DMSans');
  });
}
