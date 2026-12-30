import 'package:material_ui/material_ui.dart';

/// Centers a screen's content, limits it to [maxWidth] and keeps 20 dp at
/// each side. One place to change when wide windows get their own layout.
class SoftContent extends StatelessWidget {
  const SoftContent({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: child,
        ),
      ),
    );
  }
}
