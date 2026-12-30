import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database.dart';
import '../../common/entry_actions.dart';
import '../../common/entry_actions_sheet.dart';
import '../../edit_entry/edit_entry_screen.dart';
import '../../theme/soft_palette.dart';
import '../../theme/soft_theme.dart';

class TimelineEntryBlock extends ConsumerWidget {
  const TimelineEntryBlock({
    super.key,
    required this.entry,
    required this.left,
    required this.width,
    required this.top,
    required this.height,
  });

  final Entry entry;
  final double left;
  final double width;
  final double top;
  final double height;

  /// Finished, dropped and moved entries sit in the neutral fill; the rest
  /// take a color for their type, unless one was chosen. Ink reads on all of them.
  Color _color(SoftPalette palette) {
    final chosen = palette.bubbleAt(entry.bubbleColor);
    if (chosen != null) return chosen;
    if (entry.status != EntryStatus.open) return palette.boxes[3];
    return switch (entry.type) {
      EntryType.task => palette.boxes[0],
      EntryType.event => palette.boxes[1],
      EntryType.note => palette.pills[2],
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = softOf(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: palette.line.withValues(alpha: 0.3)),
    );

    return Positioned(
      top: top,
      left: left,
      width: width,
      height: height,
      child: Material(
        color: _color(palette),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => EditEntryScreen(entry: entry)),
          ),
          onLongPress: () async {
            final action = await showEntryActionsSheet(context, entry);
            if (action != null && context.mounted) {
              await applyEntryAction(context, ref, entry, action);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                if (entry.status == EntryStatus.migrated)
                  const Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: Icon(Icons.arrow_forward, size: 14),
                  ),
                Expanded(
                  child: Text(
                    entry.content,
                    maxLines: height < 36 ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.ink,
                      decoration:
                          entry.status == EntryStatus.done ||
                              entry.status == EntryStatus.dropped
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
