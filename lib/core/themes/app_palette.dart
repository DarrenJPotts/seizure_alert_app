import 'package:flutter/material.dart';
import 'app_design.dart';

export 'app_design.dart';

/// Monochrome roles for custom widgets, resolved from their inherited theme.
extension AppPalette on BuildContext {
  /// Neumorphic hero panels are a pressed well a step darker than the page,
  /// with ink text; Dot matrix inverts them (black, or a raised grey in dark).
  Color get heroSurface => design.neumorphic
      ? (Theme.of(this).brightness == Brightness.dark
            ? AppDesign.neuHeroDark
            : AppDesign.neuHeroLight)
      : Theme.of(this).brightness == Brightness.dark
      ? Theme.of(this).colorScheme.surfaceContainerHigh
      : Colors.black;
  Color get heroInk => design.neumorphic ? ink : Colors.white;
  Color get secondaryInk => MediaQuery.highContrastOf(this)
      ? ink
      : design.neumorphic
      ? (Theme.of(this).brightness == Brightness.dark
            ? AppDesign.neuMutedDark
            : AppDesign.neuMutedLight)
      : Theme.of(this).brightness == Brightness.dark
      ? const Color(0xFFB0B0B0)
      : const Color(0xFF595959);
  Color get ink => Theme.of(this).colorScheme.onSurface;
  Color get paper => design.raisedSurfaces || design.accent != null
      ? cardSurface
      : Theme.of(this).brightness == Brightness.dark
      ? Theme.of(this).colorScheme.surfaceContainerHigh
      : Theme.of(this).colorScheme.surface;
}
