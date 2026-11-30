import 'package:flutter/material.dart';
import '../constants/dimensions.dart';

/// The app's visual styles. [nothing] is the default look and follows the
/// Nothing Phone design language: flat black and white, hairline outlines, a
/// dot-matrix display face and one red accent. [softEditorial] (soft cards
/// and shadows) stays selectable in Appearance.
enum AppDesignStyle { softEditorial, nothing }

/// Visual choices only. No alert timing, interaction or medical state belongs here.
@immutable
class AppDesign extends ThemeExtension<AppDesign> {
  const AppDesign(this.style);

  static const defaultStyle = AppDesignStyle.nothing;
  final AppDesignStyle style;

  bool get _nothing => style == AppDesignStyle.nothing;

  /// Dot-matrix display face used by the Nothing style for big numbers and
  /// headings (Doto, SIL Open Font License; see assets/fonts/Doto-OFL.txt).
  static const String dotFontFamily = 'Doto';

  /// Doto's axes: bold dots, fully round like Nothing's own dot-matrix face.
  static const List<FontVariation> dotVariations = <FontVariation>[
    FontVariation('wght', 700),
    FontVariation('ROND', 100),
  ];

  /// The one accent colour, or null when the style has none. Nothing's red,
  /// used only for SOS. White text on it is 5.2:1.
  Color? get accent => _nothing ? const Color(0xFFD71921) : null;

  bool get raisedSurfaces => !_nothing;
  Color pageSurface(ColorScheme scheme) => _nothing
      ? (scheme.brightness == Brightness.light
            ? const Color(0xFFF0F0F0)
            : Colors.black)
      : (scheme.brightness == Brightness.light
            ? const Color(0xFFF3F3F3)
            : const Color(0xFF161616));
  Color panelSurface(ColorScheme scheme) => _nothing
      ? (scheme.brightness == Brightness.light
            ? Colors.white
            : const Color(0xFF111111))
      : (scheme.brightness == Brightness.light
            ? Colors.white
            : const Color(0xFF252525));
  List<BoxShadow> shadows(Brightness brightness) => _nothing
      // Flat: outlines instead of shadows.
      ? const <BoxShadow>[]
      : [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: brightness == Brightness.light ? 0.07 : 0.18,
            ),
            blurRadius: Dimensions.twentyFour,
            offset: const Offset(0, Dimensions.eight),
          ),
        ];
  double get cardRadius => _nothing ? Dimensions.twenty : Dimensions.twentyFour;
  double get featureRadius =>
      _nothing ? Dimensions.twentyEight : Dimensions.thirtyTwo;
  double get navRadius => Dimensions.twentyEight;
  double get borderWidth => 1;
  double get borderOpacity => _nothing ? 0.16 : 0.04;
  bool get filledCards => false;
  bool get filledSelection => true;
  bool get heroDivider => false;
  double get cardPadding => Dimensions.twenty;
  double get sectionGap =>
      _nothing ? Dimensions.twentyEight : Dimensions.thirtyTwo;
  double get heroGap => Dimensions.sixteen;
  double get heroSize => _nothing ? 72 : 64;

  /// A display style in the style's display face, for one-off big numbers
  /// such as the SOS countdown and elapsed time.
  TextStyle displayFace(TextStyle base) => _nothing
      ? base.copyWith(fontFamily: dotFontFamily, fontVariations: dotVariations)
      : base;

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
    if (!_nothing) return standard;

    TextStyle? dot(TextStyle? source) => source?.copyWith(
      fontFamily: dotFontFamily,
      fontVariations: dotVariations,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
    );
    // Dot-matrix for display text only; body copy stays in Red Hat Display
    // for readability. Small labels are spaced like Nothing OS captions.
    return standard.copyWith(
      displayLarge: dot(standard.displayLarge),
      displayMedium: dot(standard.displayMedium),
      displaySmall: dot(standard.displaySmall),
      headlineLarge: dot(standard.headlineLarge),
      headlineMedium: dot(standard.headlineMedium),
      headlineSmall: dot(standard.headlineSmall),
      labelSmall: standard.labelSmall?.copyWith(letterSpacing: 1.2),
    );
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

  Border get designBorder => Border.all(
    color: Theme.of(
      this,
    ).colorScheme.onSurface.withValues(alpha: design.borderOpacity),
    width: design.borderWidth,
  );

  Color get cardSurface => design.panelSurface(Theme.of(this).colorScheme);

  List<BoxShadow> get designShadows =>
      design.shadows(Theme.of(this).brightness);
}
