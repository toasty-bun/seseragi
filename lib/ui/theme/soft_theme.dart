import 'package:material_ui/material_ui.dart';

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
    extensions: [SoftColors(palette)],
  );
}
