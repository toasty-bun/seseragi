import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/database.dart';
import '../../../providers/entry_providers.dart';
import '../../../util/date_format.dart';
import '../../common/day_entries.dart';
import '../../edit_entry/edit_entry_screen.dart';
import '../../theme/soft_box.dart';
import '../../theme/soft_content.dart';

/// The day's tasks that have no time yet, above the timeline. Tapping the
/// clock on a task gives it a slot; tapping the task opens it. Hidden when
/// there are none.
class UnscheduledPanel extends ConsumerWidget {
  const UnscheduledPanel({super.key, required this.day});

  /// Date-only, see [dateOnly].
  final DateTime day;

  Future<void> _schedule(
    BuildContext context,
    WidgetRef ref,
    Entry task,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final now = DateTime.now();

    // Suggest the next quarter hour when planning today, else a morning slot.
    final TimeOfDay initial;
    if (isSameDay(day, now)) {
      final next = DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
      ).add(Duration(minutes: (now.minute ~/ 15 + 1) * 15));
      initial = isSameDay(next, now)
          ? TimeOfDay.fromDateTime(next)
          : const TimeOfDay(hour: 23, minute: 45);
    } else {
      initial = const TimeOfDay(hour: 9, minute: 0);
    }

    final picked = await showTimePicker(
      context: context,
      helpText: 'Schedule "${task.content}"',
      initialTime: initial,
    );
    if (picked == null) return;

    final time = DateTime(
      day.year,
      day.month,
      day.day,
      picked.hour,
      picked.minute,
    );
    await ref.read(entryRepositoryProvider).scheduleAt(task.id, time);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Scheduled for ${formatTime(time)}')),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref
        .watch(allEntriesProvider)
        .maybeWhen(
          data: (entries) => unscheduledTasksFor(entries, day),
          orElse: () => const <Entry>[],
        );
    if (tasks.isEmpty) return const SizedBox.shrink();

    return SoftContent(
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: SoftBox(
          key: const Key('unscheduledPanel'),
          index: 0,
          title: 'Not scheduled (${tasks.length})',
          // About three rows (each at least the 48 dp touch-target height);
          // more scroll, so the grid below keeps its room.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 168),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                for (final task in tasks)
                  ListTile(
                    key: Key('unscheduledTask_${task.id}'),
                    contentPadding: EdgeInsets.zero,
                    tileColor: Colors.transparent,
                    title: Text(
                      task.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditEntryScreen(entry: task),
                      ),
                    ),
                    trailing: IconButton(
                      key: Key('scheduleTask_${task.id}'),
                      icon: const Icon(Icons.schedule),
                      tooltip: 'Give it a time',
                      onPressed: () => _schedule(context, ref, task),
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
