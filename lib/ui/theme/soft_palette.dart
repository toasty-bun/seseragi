import 'package:material_ui/material_ui.dart';

/// One page color and everything that follows from it: the page, four box
/// fills, dark ink for text, a softer ink for secondary text, an outline
/// color, the leaf decoration and three pill fills.
class SoftPalette {
  const SoftPalette({
    required this.name,
    required this.brightness,
    required this.bg,
    required this.boxes,
    required this.ink,
    required this.mute,
    required this.line,
    required this.leaf,
    required this.flame,
    required this.pills,
    required this.bubbles,
    required this.cup,
    required this.gold,
    required this.blush,
  });

  final String name;
  final Brightness brightness;
  final Color bg;

  /// Box fills, used in order by position (wrapping after four).
  final List<Color> boxes;
  final Color ink;
  final Color mute;
  final Color line;
  final Color leaf;

  /// Warm accent for streak flames and the timeline's now-line.
  final Color flame;
  final List<Color> pills;

  /// Colors an entry can be given by choice, in the order of [bubbleNames].
  /// Ink reads on every one.
  final List<Color> bubbles;

  /// Colors of the small decorations: the coffee cup, the moon and star, and
  /// the heart. They never carry text, so they need no contrast with ink.
  final Color cup;
  final Color gold;
  final Color blush;

  /// What each of [bubbles] is called, for people using a screen reader.
  static const bubbleNames = ['Rose', 'Sand', 'Sage', 'Sky', 'Lilac'];

  static const stream = SoftPalette(
    name: 'Stream',
    brightness: Brightness.light,
    bg: Color(0xFFF3F8F6),
    boxes: [
      Color(0xFFF8E1B8),
      Color(0xFFD2E5E2),
      Color(0xFFE3EEE9),
      Color(0xFFE8E0D3),
    ],
    ink: Color(0xFF17403F),
    mute: Color(0xFF335F5D),
    line: Color(0xFF5E9A96),
    leaf: Color(0xFF2F6B4F),
    flame: Color(0xFFB4530A),
    pills: [Color(0xFFBFE0DC), Color(0xFFF3D9A8), Color(0xFFD9D2EE)],
    bubbles: [
      Color(0xFFF6CBC4),
      Color(0xFFF3D9A8),
      Color(0xFFCDE5C3),
      Color(0xFFC3E0EE),
      Color(0xFFDCD2F0),
    ],
    cup: Color(0xFFD9A25C),
    gold: Color(0xFFE9C97E),
    blush: Color(0xFFE6A9B8),
  );

  static const sage = SoftPalette(
    name: 'Sage',
    brightness: Brightness.light,
    bg: Color(0xFFF5F8F0),
    boxes: [
      Color(0xFFF3DDC4),
      Color(0xFFDCE8CF),
      Color(0xFFE9EFDF),
      Color(0xFFE9E3D6),
    ],
    ink: Color(0xFF2F3F1F),
    mute: Color(0xFF4B6030),
    line: Color(0xFF8DA56C),
    leaf: Color(0xFF4B6B2A),
    flame: Color(0xFF9A4A10),
    pills: [Color(0xFFD5E4C0), Color(0xFFF1D9B4), Color(0xFFE3DAE8)],
    bubbles: [
      Color(0xFFF3CFC4),
      Color(0xFFF1D9B4),
      Color(0xFFD5E4C0),
      Color(0xFFCADFE6),
      Color(0xFFE0D4EA),
    ],
    cup: Color(0xFFD3A266),
    gold: Color(0xFFE6CB86),
    blush: Color(0xFFE2AEB4),
  );

  static const dusk = SoftPalette(
    name: 'Dusk',
    brightness: Brightness.dark,
    bg: Color(0xFF262033),
    boxes: [
      Color(0xFF322B42),
      Color(0xFF2D2840),
      Color(0xFF38304A),
      Color(0xFF2F2A3C),
    ],
    ink: Color(0xFFF1EAFB),
    mute: Color(0xFFCFC3E8),
    line: Color(0xFFB7A7DC),
    leaf: Color(0xFF9FC7A8),
    flame: Color(0xFFFFB067),
    pills: [Color(0xFF4A3F66), Color(0xFF5C4A52), Color(0xFF3E4A5E)],
    bubbles: [
      Color(0xFF5E3F55),
      Color(0xFF5C4E3A),
      Color(0xFF3F5A4A),
      Color(0xFF3C5568),
      Color(0xFF50427A),
    ],
    cup: Color(0xFFC79A64),
    gold: Color(0xFFE0C47E),
    blush: Color(0xFFD99BAE),
  );

  /// The bubble color at [index], or null for none or a position this
  /// version doesn't know (an entry from a newer backup).
  Color? bubbleAt(int? index) =>
      index == null || index < 0 || index >= bubbles.length
      ? null
      : bubbles[index];

  static const List<SoftPalette> all = [stream, sage, dusk];
}

/// The WCAG contrast ratio between two colors, from 1 (none) to 21.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

/// Whichever of white, [SoftPalette.ink] and the page color reads best on
/// [fill] (the first wins a tie); for icons drawn on a collection color.
Color readableOn(Color fill, SoftPalette p) {
  var best = const Color(0xFFFFFFFF);
  for (final candidate in [p.ink, p.bg]) {
    if (contrastRatio(candidate, fill) > contrastRatio(best, fill)) {
      best = candidate;
    }
  }
  return best;
}
