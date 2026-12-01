import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/controllers/theme_controller/theme_controller.dart';
import 'package:seizure_app/core/themes/app_palette.dart';
import 'package:seizure_app/core/widgets/choice_segments.dart';

/// Appearance in Profile: an inline System / Light / Dark switch, and the
/// style (Dot matrix or Neumorphic) under it. Inline rather than in a sheet, so no
/// sheet is open while the theme changes under it.
class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key});

  static String label(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'System',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  static String styleLabel(AppDesignStyle style) => switch (style) {
    AppDesignStyle.nothing => 'Dot matrix',
    AppDesignStyle.neumorphic => 'Neumorphic',
  };

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<ThemeController>()) return const SizedBox.shrink();
    final ThemeController controller = ThemeController.instance();
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.eighteen,
        vertical: Dimensions.sixteen,
      ),
      child: Obx(
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Appearance',
              style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: Dimensions.ten),
            ChoiceSegments<ThemeMode>(
              semanticsLabel: 'Appearance',
              allowClear: false,
              selected: controller.themeMode.value,
              options: <ChoiceOption<ThemeMode>>[
                for (final ThemeMode mode in <ThemeMode>[
                  ThemeMode.system,
                  ThemeMode.light,
                  ThemeMode.dark,
                ])
                  ChoiceOption<ThemeMode>(mode, label(mode)),
              ],
              onChanged: (ThemeMode? mode) {
                if (mode != null) controller.setThemeMode(mode);
              },
            ),
            const SizedBox(height: Dimensions.sixteen),
            Text(
              'Style',
              style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: Dimensions.two),
            Text(
              controller.designStyle.value == AppDesignStyle.nothing
                  ? 'Flat, dot-matrix numbers, red SOS'
                  : 'Soft raised surfaces, red SOS',
              style: text.bodySmall?.copyWith(color: context.secondaryInk),
            ),
            const SizedBox(height: Dimensions.ten),
            ChoiceSegments<AppDesignStyle>(
              semanticsLabel: 'Style',
              allowClear: false,
              selected: controller.designStyle.value,
              options: <ChoiceOption<AppDesignStyle>>[
                for (final AppDesignStyle style in <AppDesignStyle>[
                  AppDesignStyle.nothing,
                  AppDesignStyle.neumorphic,
                ])
                  ChoiceOption<AppDesignStyle>(style, styleLabel(style)),
              ],
              onChanged: (AppDesignStyle? style) {
                if (style != null) controller.setDesignStyle(style);
              },
            ),
          ],
        ),
      ),
    );
  }
}
