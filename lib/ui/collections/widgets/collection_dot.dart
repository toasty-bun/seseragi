import 'package:material_ui/material_ui.dart';

import '../../theme/soft_palette.dart';
import '../../theme/soft_theme.dart';

/// A collection's color as a dot, outlined in ink so pale colors (the yellow)
/// stay visible on a soft box. When [selected] it carries a check that reads
/// on that color.
class CollectionDot extends StatelessWidget {
  const CollectionDot({
    super.key,
    required this.color,
    this.radius = 16,
    this.selected = false,
  });

  final Color color;
  final double radius;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = softOf(context);
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: palette.ink, width: 1.5),
      ),
      child: selected
          ? Icon(Icons.check, color: readableOn(color, palette), size: 18)
          : null,
    );
  }
}
