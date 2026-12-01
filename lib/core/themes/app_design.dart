import 'package:flutter/material.dart';
import '../constants/dimensions.dart';

/// The app's visual styles, chosen in Profile › Appearance.
///
/// [nothing] ("Dot matrix") is the default: flat black and white, hairline
/// outlines, a dot-matrix display face and one red accent. [neumorphic] uses
/// soft raised surfaces: the page and its cards share one colour and are
/// told apart by a light and a dark shadow, with inset wells for selected
/// and pressed things. Both keep the same red for SOS and nothing else.
enum AppDesignStyle { neumorphic, nothing }

/// Visual choices only. No alert timing, interaction or medical state belongs here.
@immutable
class AppDesign extends ThemeExtension<AppDesign> {
  const AppDesign(this.style);

  static const defaultStyle = AppDesignStyle.nothing;
  final AppDesignStyle style;

  bool get _nothing => style == AppDesignStyle.nothing;

  bool get neumorphic => style == AppDesignStyle.neumorphic;

  /// The neumorphic page and card colour.
  static const Color neuLight = Color(0xFFE5E5E5);
  static const Color neuDark = Color(0xFF262626);

  /// The neumorphic "pressed" surface for hero panels: a step darker than
  /// the page, so a panel reads as a well without an outline.
  static const Color neuHeroLight = Color(0xFFD6D6D6);
  static const Color neuHeroDark = Color(0xFF1D1D1D);

  /// The two shadows of a neumorphic surface: dark to the lower right,
  /// light to the upper left.
  /// Dark mode needs stronger shadows: at #171717 / #343434 the depth was
  /// about 1.2:1 against the page and practically invisible.
  static Color neuShadowDark(Brightness b) =>
      b == Brightness.light ? const Color(0xFFBDBDBD) : const Color(0xFF0D0D0D);
  static Color neuShadowLight(Brightness b) =>
      b == Brightness.light ? Colors.white : const Color(0xFF404040);

  /// Raised neumorphic shadows at a given [depth].
  static List<BoxShadow> neuRaised(Brightness b, {double depth = 6}) =>
      <BoxShadow>[
        BoxShadow(
          color: neuShadowDark(b),
          offset: Offset(depth, depth),
          blurRadius: depth * 2.3,
        ),
        BoxShadow(
          color: neuShadowLight(b),
          offset: Offset(-depth, -depth),
          blurRadius: depth * 2.3,
        ),
      ];

  /// Dot-matrix display face used by the Nothing style for big numbers and
  /// headings (Doto, SIL Open Font License; see assets/fonts/Doto-OFL.txt).
  static const String dotFontFamily = 'Doto';

  /// Doto's axes: bold dots, fully round like Nothing's own dot-matrix face.
  static const List<FontVariation> dotVariations = <FontVariation>[
    FontVariation('wght', 700),
    FontVariation('ROND', 100),
  ];

  /// The one accent colour: red, used only for SOS. White text on it is
  /// 5.2:1. Both styles have it.
  Color? get accent => const Color(0xFFD71921);

  /// Text and icons on [accent].
  Color get onAccent => Colors.white;

  bool get raisedSurfaces => neumorphic;
  Color pageSurface(ColorScheme scheme) => _nothing
      ? (scheme.brightness == Brightness.light
            ? const Color(0xFFF0F0F0)
            : Colors.black)
      : (scheme.brightness == Brightness.light ? neuLight : neuDark);

  /// Neumorphic cards are the page colour; their shadows draw the edge.
  Color panelSurface(ColorScheme scheme) => _nothing
      ? (scheme.brightness == Brightness.light
            ? Colors.white
            : const Color(0xFF111111))
      : pageSurface(scheme);
  List<BoxShadow> shadows(Brightness brightness) => _nothing
      // Flat: outlines instead of shadows.
      ? const <BoxShadow>[]
      : neuRaised(brightness);
  double get cardRadius => _nothing ? Dimensions.twenty : Dimensions.twentyFour;
  double get featureRadius =>
      _nothing ? Dimensions.twentyEight : Dimensions.thirtyTwo;
  double get navRadius => Dimensions.twentyEight;
  double get borderWidth => 1;
  /// Neumorphic shadows alone are only 1.2–1.5:1 against the page, so
  /// neumorphic cards also get a 1px outline in the theme's outline colour
  /// (3:1 or better); see [DesignContext.designBorder].
  double get borderOpacity => _nothing ? 0.16 : 0;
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
    color: design.neumorphic
        ? Theme.of(this).colorScheme.outline
        : Theme.of(
            this,
          ).colorScheme.onSurface.withValues(alpha: design.borderOpacity),
    width: design.borderWidth,
  );

  Color get cardSurface => design.panelSurface(Theme.of(this).colorScheme);

  List<BoxShadow> get designShadows =>
      design.shadows(Theme.of(this).brightness);
}
