import 'package:material_ui/material_ui.dart';

import 'soft_box.dart';
import 'soft_palette.dart';

/// Bundled font families (see `assets/fonts/`). Both are variable fonts, so a
/// weight is asked for with [FontVariation] as well as `fontWeight`.
const headingFont = 'Fraunces';
const bodyFont = 'DMSans';

/// Carries the [SoftPalette] with a [ThemeData] so widgets can read it.
class SoftColors extends ThemeExtension<SoftColors> {
  const SoftColors(this.palette);

  final SoftPalette palette;

  @override
  SoftColors copyWith({SoftPalette? palette}) =>
      SoftColors(palette ?? this.palette);

  @override
  SoftColors lerp(ThemeExtension<SoftColors>? other, double t) =>
      other is SoftColors && t >= 0.5 ? other : this;
}

/// The palette of the theme in effect.
SoftPalette softOf(BuildContext context) =>
    Theme.of(context).extension<SoftColors>()!.palette;

/// Like [softOf], but null where the theme isn't the soft one (a bare
/// MaterialApp, as in some tests).
SoftPalette? maybeSoftOf(BuildContext context) =>
    Theme.of(context).extension<SoftColors>()?.palette;

TextStyle _heading(TextStyle? base, Color ink) => (base ?? const TextStyle())
    .copyWith(
      fontFamily: headingFont,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)],
      color: ink,
    );

/// The whole app's look for one [palette].
ThemeData softTheme(SoftPalette palette) {
  final dark = palette.brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: palette.brightness,
    primary: palette.ink,
    onPrimary: palette.bg,
    secondary: palette.line,
    onSecondary: palette.bg,
    error: dark ? const Color(0xFFF2B8B5) : const Color(0xFFB3261E),
    onError: dark ? const Color(0xFF601410) : Colors.white,
    surface: palette.bg,
    onSurface: palette.ink,
    onSurfaceVariant: palette.mute,
    outline: palette.line,
    outlineVariant: palette.line.withValues(alpha: 0.3),
    primaryContainer: palette.boxes[0],
    onPrimaryContainer: palette.ink,
    secondaryContainer: palette.boxes[1],
    onSecondaryContainer: palette.ink,
    tertiary: palette.leaf,
    onTertiary: palette.bg,
    tertiaryContainer: palette.pills[2],
    onTertiaryContainer: palette.ink,
    surfaceContainerLowest: palette.bg,
    surfaceContainerLow: palette.boxes[2],
    surfaceContainer: palette.boxes[2],
    surfaceContainerHigh: palette.boxes[1],
    surfaceContainerHighest: palette.boxes[3],
  );

  final base = ThemeData(brightness: palette.brightness).textTheme.apply(
    fontFamily: bodyFont,
    bodyColor: palette.ink,
    displayColor: palette.ink,
  );
  final text = base.copyWith(
    displayLarge: _heading(base.displayLarge, palette.ink),
    displayMedium: _heading(base.displayMedium, palette.ink),
    displaySmall: _heading(base.displaySmall, palette.ink),
    headlineLarge: _heading(base.headlineLarge, palette.ink),
    headlineMedium: _heading(base.headlineMedium, palette.ink),
    headlineSmall: _heading(base.headlineSmall, palette.ink),
    titleLarge: _heading(base.titleLarge, palette.ink),
  );

  final hairline = BorderSide(color: palette.line.withValues(alpha: 0.3));

  return ThemeData(
    useMaterial3: true,
    brightness: palette.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.bg,
    textTheme: text,
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: palette.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: palette.ink,
      centerTitle: true,
      titleTextStyle: text.titleLarge,
    ),
    navigationBarTheme: NavigationBarThemeData(
      elevation: 0,
      backgroundColor: palette.boxes[2],
      surfaceTintColor: Colors.transparent,
      indicatorColor: palette.boxes[0],
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(color: palette.ink),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      elevation: 0,
      backgroundColor: palette.boxes[2],
      indicatorColor: palette.boxes[0],
      indicatorShape: const StadiumBorder(),
      selectedLabelTextStyle: text.labelMedium?.copyWith(color: palette.ink),
      unselectedLabelTextStyle: text.labelMedium?.copyWith(color: palette.ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.boxes[2],
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.elliptical(40, 28),
        ),
        side: hairline,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.boxes[2],
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: softShapes[2],
        side: hairline,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: palette.boxes[0],
      foregroundColor: palette.ink,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: StadiumBorder(side: hairline),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: palette.boxes[3],
      selectedColor: palette.boxes[0],
      labelStyle: TextStyle(fontFamily: bodyFont, color: palette.ink),
      side: hairline,
      shape: const StadiumBorder(),
    ),
    dividerTheme: DividerThemeData(
      color: palette.line.withValues(alpha: 0.3),
      thickness: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.boxes[1],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: palette.line),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.boxes[0]
              : Colors.transparent,
        ),
        foregroundColor: WidgetStatePropertyAll(palette.ink),
      ),
    ),
    extensions: [SoftColors(palette)],
  );
}
