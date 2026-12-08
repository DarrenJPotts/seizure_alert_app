import 'package:flutter/material.dart';
import '../constants/dimensions.dart';

/// Neumorphic is the app's only visual style. Light/dark appearance is separate.
enum AppDesignStyle { neumorphic }

/// Visual choices only. No alert timing, interaction or medical state belongs here.
@immutable
class AppDesign extends ThemeExtension<AppDesign> {
  const AppDesign(this.style);

  static const defaultStyle = AppDesignStyle.neumorphic;
  final AppDesignStyle style;

  bool get neumorphic => true;

  /// The neumorphic page, card and button colour (cool grey).
  static const Color neuLight = Color(0xFFE6EAF0);
  static const Color neuDark = Color(0xFF262B33);

  /// Neumorphic ink and secondary ink.
  static const Color neuInkLight = Color(0xFF232A35);
  static const Color neuInkDark = Color(0xFFE6EAF0);
  static const Color neuMutedLight = Color(0xFF3E4654);
  static const Color neuMutedDark = Color(0xFFB4BCC9);

  /// Hero panels: a step darker than the page, with ink text.
  static const Color neuHeroLight = Color(0xFFDCE1E8);
  static const Color neuHeroDark = Color(0xFF20242B);

  /// The two shadows of a neumorphic surface: dark to the lower right,
  /// light to the upper left (one light source, top left).
  static Color neuShadowDark(Brightness b) =>
      b == Brightness.light ? const Color(0xFFC3C9D3) : const Color(0xFF1A1E24);
  static Color neuShadowLight(Brightness b) =>
      b == Brightness.light ? Colors.white : const Color(0xFF333944);

  /// Raised neumorphic shadows at a given [depth]: 8 for cards and bars,
  /// 5 for buttons and tiles.
  static List<BoxShadow> neuRaised(Brightness b, {double depth = 8}) =>
      <BoxShadow>[
        BoxShadow(
          color: neuShadowDark(b),
          offset: Offset(depth, depth),
          blurRadius: depth * 2.2,
        ),
        BoxShadow(
          color: neuShadowLight(b),
          offset: Offset(-depth, -depth),
          blurRadius: depth * 2.2,
        ),
      ];

  /// The green "ready" dot of the status pill (neumorphic only).
  static Color neuOk(Brightness b) =>
      b == Brightness.light ? const Color(0xFF1F9D6A) : const Color(0xFF34C38F);

  /// The neumorphic focus ring.
  static Color neuFocus(Brightness b) =>
      b == Brightness.light ? const Color(0xFF3B5BDB) : const Color(0xFF8EA2FF);

  /// Red is reserved for SOS.
  Color? get accent => const Color(0xFFD0303D);

  /// Text and icons on [accent].
  Color get onAccent => Colors.white;

  bool get raisedSurfaces => neumorphic;
  Color pageSurface(ColorScheme scheme) =>
      scheme.brightness == Brightness.light ? neuLight : neuDark;
  Color panelSurface(ColorScheme scheme) => pageSurface(scheme);
  List<BoxShadow> shadows(Brightness brightness) => neuRaised(brightness);
  double get cardRadius => Dimensions.twentyFour;
  double get featureRadius => Dimensions.thirtyTwo;
  double get navRadius => Dimensions.twentyEight;
  double get borderWidth => 0;
  double get borderOpacity => 0;
  bool get filledCards => false;
  bool get filledSelection => true;
  bool get heroDivider => false;
  double get cardPadding => Dimensions.twenty;
  double get sectionGap => Dimensions.eighteen;
  double get heroGap => Dimensions.sixteen;
  double get heroSize => 64;
  TextStyle displayFace(TextStyle base) => base;

  TextTheme applyTypography(TextTheme base) {
    TextStyle? heading(TextStyle? source, {double? size}) => source?.copyWith(
      fontWeight: FontWeight.w600,
      fontSize: size,
      letterSpacing: 0,
    );
    final TextTheme standard = base.copyWith(
      displayLarge: base.displayLarge?.copyWith(fontSize: heroSize),
      headlineLarge: heading(base.headlineLarge, size: 34),
      headlineMedium: heading(base.headlineMedium),
      headlineSmall: heading(base.headlineSmall),
      titleLarge: heading(base.titleLarge),
      titleMedium: heading(base.titleMedium),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
    return standard;
  }

  TextStyle? greetingStyle(TextTheme theme) => theme.headlineMedium;

  @override
  AppDesign copyWith({AppDesignStyle? style}) => AppDesign(style ?? this.style);

  @override
  AppDesign lerp(covariant AppDesign? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension DesignContext on BuildContext {
  AppDesign get design =>
      Theme.of(this).extension<AppDesign>() ??
      const AppDesign(AppDesign.defaultStyle);

  Border get designBorder => design.neumorphic
      ? Border.all(color: Colors.transparent, width: 0)
      : Border.all(
          color: Theme.of(
            this,
          ).colorScheme.onSurface.withValues(alpha: design.borderOpacity),
          width: design.borderWidth,
        );

  Color get cardSurface => design.panelSurface(Theme.of(this).colorScheme);

  List<BoxShadow> get designShadows =>
      design.shadows(Theme.of(this).brightness);
}
