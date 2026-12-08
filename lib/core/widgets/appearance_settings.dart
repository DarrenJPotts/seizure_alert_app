import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:seizure_app/core/constants/dimensions.dart';
import 'package:seizure_app/core/controllers/theme_controller/theme_controller.dart';
import 'package:seizure_app/core/widgets/settings/neu_settings.dart';

/// Neumorphic appearance follows the system or the user's light/dark choice.
class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key});

  static String label(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'System',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<ThemeController>()) return const SizedBox.shrink();
    final controller = ThemeController.instance();
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimensions.ten,
        children: [
          const NeuRowLabel(label: 'Appearance'),
          NeuSegmentTrack<ThemeMode>(
            semanticsLabel: 'Appearance',
            selected: controller.themeMode.value,
            options: [for (final mode in ThemeMode.values) (mode, label(mode))],
            onChanged: controller.setThemeMode,
          ),
        ],
      ),
    );
  }
}
