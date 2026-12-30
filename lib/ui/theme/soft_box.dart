import 'package:material_ui/material_ui.dart';

import 'soft_theme.dart';

BorderRadius _corners(List<double> h, List<double> v) => BorderRadius.only(
  topLeft: Radius.elliptical(h[0], v[0]),
  topRight: Radius.elliptical(h[1], v[1]),
  bottomRight: Radius.elliptical(h[2], v[2]),
  bottomLeft: Radius.elliptical(h[3], v[3]),
);

/// Four organic corner shapes (top-left, top-right, bottom-right,
/// bottom-left), chosen by a box's position so they never reshuffle.
final List<BorderRadius> softShapes = [
  _corners([34, 52, 40, 58], [44, 38, 56, 40]),
  _corners([54, 36, 56, 38], [40, 52, 38, 50]),
  _corners([40, 58, 36, 52], [52, 40, 54, 36]),
  _corners([56, 40, 52, 36], [38, 54, 40, 52]),
];

/// A soft, softly outlined box for one part of a screen. Its fill and shape
/// follow its [index] (wrapping after four) and the page color.
class SoftBox extends StatelessWidget {
  const SoftBox({
    super.key,
    required this.index,
    this.title,
    this.action,
    this.emphasized = false,
    this.onTap,
    required this.child,
  });

  final int index;

  /// Shown uppercase and underlined, and announced as a heading.
  final String? title;

  /// Sits at the end of the title row.
  final Widget? action;

  /// Draws a 2 dp ink outline instead of the hairline, to mark the box that
  /// is selected.
  final bool emphasized;

  /// Makes the whole box tappable (rows inside can still take their own taps).
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = softOf(context);
    final title = this.title;
    final onTap = this.onTap;
    Widget wrap(Widget content) =>
        onTap == null ? content : InkWell(onTap: onTap, child: content);

    return Material(
      color: palette.boxes[index % palette.boxes.length],
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: softShapes[index % softShapes.length],
        side: emphasized
            ? BorderSide(color: palette.ink, width: 2)
            : BorderSide(color: palette.line.withValues(alpha: 0.3), width: 1),
      ),
      child: wrap(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 8, 0),
                // A wrap, so a wide action (large text, narrow pane) drops under
                // the title instead of overflowing.
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                        header: true,
                        child: Text(
                          title.toUpperCase(),
                          style: TextStyle(
                            fontFamily: headingFont,
                            fontWeight: FontWeight.w700,
                            fontVariations: const [FontVariation('wght', 700)],
                            fontSize: 14,
                            letterSpacing: 2,
                            color: palette.ink,
                            decoration: TextDecoration.underline,
                            decorationColor: palette.ink,
                            decorationThickness: 1.5,
                          ),
                        ),
                      ),
                    ?action,
                  ],
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(22, title == null ? 14 : 6, 22, 14),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}
