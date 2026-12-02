import 'package:flutter/material.dart';
import '../constants/dimensions.dart';

/// The app's visual styles, chosen in Profile › Appearance.
///
/// [nothing] ("Dot matrix") uses flat black and white, hairline
/// outlines, a dot-matrix display face and one red accent. [neumorphic]
/// ("Neumorphic") is soft UI on a cool grey: the page, cards and buttons
/// share one colour and are shaped only by a light and a dark shadow, with
/// inset wells for selected and pressed things; no outlines. It adds a
/// green "ready" status dot and a blue focus ring. Red is for SOS only in
/// both. [neumorphic] is the default for users without a saved preference.
enum AppDesignStyle { neumorphic, nothing }

/// Visual choices only. No alert timing, interaction or medical state belongs here.
@immutable
class AppDesign extends ThemeExtension<AppDesign> {
  const AppDesign(this.style);

  static const defaultStyle = AppDesignStyle.neumorphic;
  final AppDesignStyle style;

  bool get _nothing => style == AppDesignStyle.nothing;

  bool get neumorphic => style == AppDesignStyle.neumorphic;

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

  /// Dot-matrix display face used by the Nothing style for big numbers and
  /// headings (Doto, SIL Open Font License; see assets/fonts/Doto-OFL.txt).
  static const String dotFontFamily = 'Doto';

  /// Doto's axes: bold dots, fully round like Nothing's own dot-matrix face.
  static const List<FontVariation> dotVariations = <FontVariation>[
    FontVariation('wght', 700),
    FontVariation('ROND', 100),
  ];

  /// The one accent colour: red, used only for SOS. Dot matrix uses
  /// Nothing's red (white text 5.2:1); neumorphic a softer red (5.0:1).
  Color? get accent =>
      neumorphic ? const Color(0xFFD0303D) : const Color(0xFFD71921);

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
  /// Neumorphic cards have no outline: their shadows shape them.
  double get borderOpacity => _nothing ? 0.16 : 0;
  bool get filledCards => false;
  bool get filledSelection => true;
  bool get heroDivider => false;
  double get cardPadding => Dimensions.twenty;
  /// Gap between sections. Neumorphic uses the design boards' 18.
  double get sectionGap =>
      _nothing ? Dimensions.twentyEight : Dimensions.eighteen;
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
