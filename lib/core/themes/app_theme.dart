import 'package:flutter/material.dart';

import '../constants/dimensions.dart';
import 'color_schemes.dart';
import 'colors/dark_colors.dart';
import 'colors/light_colors.dart';
import 'app_design.dart';
import '../widgets/neu_well.dart';

abstract class AppTheme {
  static const String fontFamily = 'RedHatDisplay';

  /// The Neumorphic style's face, as in its design.
  static const String neumorphicFontFamily = 'DMSans';

  static const double radiusStandard = 12;

  static const double radiusOutlinedButton = 10;

  static const double radiusFeature = 16;

  static const double radiusSheet = 24;

  static const double _disabledOpacity = 0x61 / 255;

  static final ThemeData lightTheme = lightFor(AppDesign.defaultStyle);
  static final ThemeData darkTheme = darkFor(AppDesign.defaultStyle);
  static final Map<(AppDesignStyle, Brightness), ThemeData> _cache = {};

  static ThemeData lightFor(AppDesignStyle style) =>
      _for(style, Brightness.light);
  static ThemeData darkFor(AppDesignStyle style) =>
      _for(style, Brightness.dark);

  static ThemeData _for(AppDesignStyle style, Brightness brightness) =>
      _cache.putIfAbsent((style, brightness), () {
        final dark = brightness == Brightness.dark;
        final design = AppDesign(style);
        var scheme = dark ? AppColorSchemes.dark : AppColorSchemes.light;
        Color textPrimary = dark
            ? AppColorsDark.textPrimary
            : AppColorsLight.textPrimary;
        Color textSecondary = dark
            ? AppColorsDark.textSecondary
            : AppColorsLight.textSecondary;
        if (design.neumorphic) {
          // One cool-grey surface for page, cards, buttons, sheets and
          // dialogs; ink text; field outlines at 3:1 for inputs only.
          final Color ink = dark ? AppDesign.neuInkDark : AppDesign.neuInkLight;
          final Color field = dark
              ? const Color(0xFF8A93A3)
              : const Color(0xFF7B8494);
          textPrimary = ink;
          textSecondary = dark ? AppDesign.neuMutedDark : AppDesign.neuMutedLight;
          scheme = scheme.copyWith(
            surface: dark ? AppDesign.neuDark : AppDesign.neuLight,
            onSurface: ink,
            onSurfaceVariant: textSecondary,
            primary: ink,
            onPrimary: dark ? AppDesign.neuInkLight : Colors.white,
            outline: field,
            outlineVariant: field,
            surfaceContainerHigh: dark
                ? AppDesign.neuHeroDark
                : AppDesign.neuHeroLight,
            surfaceContainerHighest: dark
                ? AppDesign.neuHeroDark
                : AppDesign.neuHeroLight,
          );
        }
        return _build(
          scheme,
          design.applyTypography(
            _textTheme(
              primary: textPrimary,
              secondary: textSecondary,
              family: design.neumorphic ? neumorphicFontFamily : fontFamily,
            ),
          ),
          design,
        );
      });

  static ThemeData _build(
    ColorScheme colorScheme,
    TextTheme textTheme,
    AppDesign design,
  ) {
    final radiusStandard = design.cardRadius;
    final radiusFeature = design.featureRadius;
    final radiusOutlinedButton = design.cardRadius;
    final radiusSheet = design.featureRadius + Dimensions.eight;
    final Color disabled = colorScheme.onSurface.withValues(
      alpha: _disabledOpacity,
    );

    // Neumorphic buttons: the page colour, shaped by two shadows, sunk
    // while pressed; no outline, no ripple. Per-button colours still show.
    ButtonStyle neu(ButtonStyle base, FontWeight weight) => base.copyWith(
      // Flutter clips a button that has a background builder, so the
      // raised look comes from a soft elevation shadow in the neumorphic
      // shadow colour; the builder only sinks the button while pressed.
      elevation: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) =>
            states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.disabled)
            ? 0
            : 6,
      ),
      shadowColor: WidgetStatePropertyAll<Color>(
        AppDesign.neuShadowDark(colorScheme.brightness),
      ),
      surfaceTintColor: const WidgetStatePropertyAll<Color>(
        Colors.transparent,
      ),
      overlayColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
      splashFactory: NoSplash.splashFactory,
      side: const WidgetStatePropertyAll<BorderSide>(BorderSide.none),
      backgroundColor: WidgetStatePropertyAll<Color>(colorScheme.surface),
      foregroundColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => states.contains(WidgetState.disabled)
            ? colorScheme.onSurfaceVariant
            : colorScheme.onSurface,
      ),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      textStyle: WidgetStatePropertyAll<TextStyle?>(
        textTheme.labelLarge?.copyWith(fontWeight: weight),
      ),
      backgroundBuilder:
          (BuildContext context, Set<WidgetState> states, Widget? child) =>
              NeuButtonSurface(
                pressed: states.contains(WidgetState.pressed),
                disabled: states.contains(WidgetState.disabled),
                child: child,
              ),
    );

    final ButtonStyle elevated = ElevatedButton.styleFrom(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      disabledBackgroundColor: disabled,
      disabledForegroundColor: colorScheme.onPrimary,
      elevation: 0,
      padding: const EdgeInsets.symmetric(vertical: Dimensions.sixteen),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusStandard),
      ),
      textStyle: textTheme.labelLarge,
      minimumSize: const Size(64, 48),
    );
    final ButtonStyle filled = FilledButton.styleFrom(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      disabledBackgroundColor: disabled,
      disabledForegroundColor: colorScheme.onPrimary,
      elevation: 0,
      padding: const EdgeInsets.symmetric(vertical: Dimensions.sixteen),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusStandard),
      ),
      textStyle: textTheme.labelLarge,
      minimumSize: const Size(64, 48),
    );
    final ButtonStyle outlined = OutlinedButton.styleFrom(
      foregroundColor: colorScheme.onSurface,
      disabledForegroundColor: disabled,
      side: BorderSide(color: colorScheme.outline),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusOutlinedButton),
      ),
      textStyle: textTheme.labelLarge,
      minimumSize: const Size(64, 48),
    );

    return ThemeData(
      // Keep popup menus within the field edges instead of extending into
      // the page's horizontal padding.
      buttonTheme: const ButtonThemeData(alignedDropdown: true),
      useMaterial3: true,
      focusColor: design.neumorphic
          ? AppDesign.neuFocus(colorScheme.brightness).withValues(alpha: 0.24)
          : null,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      textTheme: textTheme,
      extensions: [design],
      fontFamily: design.neumorphic ? neumorphicFontFamily : fontFamily,
      scaffoldBackgroundColor: design.pageSurface(colorScheme),
      iconTheme: IconThemeData(color: colorScheme.onSurface),

      appBarTheme: AppBarThemeData(
        backgroundColor: design.pageSurface(colorScheme),
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium,
        iconTheme: IconThemeData(color: colorScheme.onSurface),
        actionsIconTheme: IconThemeData(color: colorScheme.onSurface),
      ),

      cardTheme: CardThemeData(
        color: design.panelSurface(colorScheme),
        surfaceTintColor: Colors.transparent,
        elevation: design.raisedSurfaces ? 3 : 0,
        shadowColor: design.neumorphic
            ? AppDesign.neuShadowDark(colorScheme.brightness)
            : Colors.black.withValues(alpha: 0.12),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusStandard),
          side: BorderSide(
            color: colorScheme.onSurface.withValues(
              alpha: design.borderOpacity,
            ),
            width: design.borderWidth,
          ),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFeature),
        ),
        titleTextStyle: textTheme.titleMedium,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        modalBackgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        dragHandleColor: colorScheme.outlineVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusSheet),
          ),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: design.neumorphic ? neu(elevated, FontWeight.w700) : elevated,
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: design.neumorphic ? neu(filled, FontWeight.w700) : filled,
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: design.neumorphic ? neu(outlined, FontWeight.w600) : outlined,
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          disabledForegroundColor: disabled,
          textStyle: textTheme.labelLarge,
          minimumSize: const Size(64, 48),
        ),
      ),

      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          disabledForegroundColor: disabled,
          minimumSize: const Size(48, 48),
        ),
      ),

      inputDecorationTheme: InputDecorationThemeData(
        filled: false,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Dimensions.sixteen,
          vertical: Dimensions.fourteen,
        ),
        border: _inputBorder(
          colorScheme.outlineVariant,
          radius: radiusStandard,
        ),
        enabledBorder: _inputBorder(
          colorScheme.outlineVariant,
          radius: radiusStandard,
        ),
        disabledBorder: _inputBorder(
          colorScheme.outlineVariant,
          radius: radiusStandard,
        ),
        focusedBorder: _inputBorder(
          colorScheme.onSurface,
          width: 1.5,
          radius: radiusStandard,
        ),
        errorBorder: _inputBorder(
          colorScheme.error,
          width: 1.5,
          radius: radiusStandard,
        ),
        focusedErrorBorder: _inputBorder(
          colorScheme.error,
          width: 1.5,
          radius: radiusStandard,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurface,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        helperStyle: textTheme.bodySmall,
        errorStyle: textTheme.bodySmall?.copyWith(color: colorScheme.error),
        prefixIconColor: colorScheme.onSurfaceVariant,
        suffixIconColor: colorScheme.onSurfaceVariant,
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colorScheme.onSurface,
        selectionHandleColor: colorScheme.onSurface,
        selectionColor: colorScheme.onSurface.withValues(alpha: 0.18),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return states.contains(WidgetState.selected)
                ? colorScheme.onSurface.withValues(alpha: 0.26)
                : Colors.transparent;
          }
          return states.contains(WidgetState.selected)
              ? colorScheme.primary
              : Colors.transparent;
        }),
        checkColor: WidgetStateProperty.resolveWith(
          (Set<WidgetState> states) => states.contains(WidgetState.disabled)
              ? colorScheme.surface
              : colorScheme.onPrimary,
        ),
        side: BorderSide(color: colorScheme.outline, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Dimensions.four),
        ),
      ),

      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return colorScheme.onSurface.withValues(alpha: 0.26);
          }
          return states.contains(WidgetState.selected)
              ? colorScheme.primary
              : colorScheme.outline;
        }),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return colorScheme.onSurface.withValues(alpha: 0.26);
          }
          return states.contains(WidgetState.selected)
              ? colorScheme.onPrimary
              : colorScheme.surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.disabled)) {
            return colorScheme.onSurface.withValues(alpha: 0.12);
          }
          return states.contains(WidgetState.selected)
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStatePropertyAll<Color>(colorScheme.outline),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        actionTextColor: colorScheme.onInverseSurface,

        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusStandard),
        ),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.onSurface,
        linearTrackColor: colorScheme.outlineVariant,
        circularTrackColor: Colors.transparent,
      ),

      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: colorScheme.inverseSurface,
          borderRadius: BorderRadius.circular(Dimensions.eight),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurface,
        textColor: colorScheme.onSurface,
        titleTextStyle: textTheme.bodyMedium,
        subtitleTextStyle: textTheme.bodySmall,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusStandard),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static OutlineInputBorder _inputBorder(
    Color color, {
    double width = 1,
    double radius = radiusStandard,
  }) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: color, width: width),
  );

  static TextTheme _textTheme({
    required Color primary,
    required Color secondary,
    String family = fontFamily,
  }) => TextTheme(
    displayLarge: TextStyle(
      fontFamily: family,
      fontSize: 96,
      fontWeight: FontWeight.w700,
      height: 1,
      color: primary,
    ),
    displayMedium: TextStyle(
      fontFamily: family,
      fontSize: 60,
      fontWeight: FontWeight.w700,
      height: 1,
      color: primary,
    ),
    displaySmall: TextStyle(
      fontFamily: family,
      fontSize: 48,
      fontWeight: FontWeight.w700,
      height: 1,
      color: primary,
    ),
    headlineLarge: TextStyle(
      fontFamily: family,
      fontSize: 34,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.8,
      color: primary,
    ),
    headlineMedium: TextStyle(
      fontFamily: family,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      color: primary,
    ),
    headlineSmall: TextStyle(
      fontFamily: family,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      color: primary,
    ),
    titleLarge: TextStyle(
      fontFamily: family,
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: primary,
    ),
    titleMedium: TextStyle(
      fontFamily: family,
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: primary,
    ),
    titleSmall: TextStyle(
      fontFamily: family,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: primary,
    ),
    bodyLarge: TextStyle(
      fontFamily: family,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: primary,
    ),
    bodyMedium: TextStyle(
      fontFamily: family,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: primary,
    ),
    bodySmall: TextStyle(
      fontFamily: family,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: secondary,
    ),
    labelLarge: TextStyle(
      fontFamily: family,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: primary,
    ),
    labelMedium: TextStyle(
      fontFamily: family,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: secondary,
    ),
    labelSmall: TextStyle(
      fontFamily: family,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: secondary,
    ),
  );
}
