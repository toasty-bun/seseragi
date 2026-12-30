import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database.dart';
import '../../providers/entry_providers.dart';
import '../../providers/selected_day_provider.dart';
import '../../util/date_format.dart';
import '../common/day_entries.dart';
import '../edit_entry/edit_entry_screen.dart';
import 'recap_screen.dart';
import '../theme/doodle_decoration.dart';
import '../theme/leaf_decoration.dart';
import '../theme/soft_box.dart';
import '../theme/soft_content.dart';
import '../theme/soft_theme.dart';

/// How many entries a day shows before "more".
const _maxRowsPerDay = 5;

/// Seven days at a glance, starting today, to look ahead and plan.
///
/// Tapping a day opens it on Today; the plus on a day adds something to it
/// without leaving the week.
class WeekScreen extends ConsumerStatefulWidget {
  const WeekScreen({super.key, this.onOpenDay});

  /// Called after a day has been chosen, so the app can switch to Today.
  final VoidCallback? onOpenDay;

  @override
  ConsumerState<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends ConsumerState<WeekScreen> {
  /// First day shown, or null to follow today.
  DateTime? _start;

  DateTime get _today => dateOnly(DateTime.now());
  DateTime get _first => _start ?? _today;

  void _shift(int days) {
    final moved = _first.add(Duration(days: days));
    setState(() => _start = isSameDay(moved, _today) ? null : moved);
  }

  void _openDay(DateTime day) {
    ref.read(selectedDayProvider.notifier).select(day);
    widget.onOpenDay?.call();
  }

  @override
  Widget build(BuildContext context) {
    final first = _first;
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(first.year, first.month, first.day + i),
    ];
    final selected = effectiveDay(ref.watch(selectedDayProvider));
    final entriesAsync = ref.watch(allEntriesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Previous week',
          onPressed: () => _shift(-7),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                formatDayRange(days.first, days.last),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            const LeafDecoration(size: 24),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            key: const Key('weekRecapButton'),
            icon: const Icon(Icons.insights_outlined),
            tooltip: 'Recap of the last seven days',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RecapScreen()),
            ),
          ),
          if (_start != null)
            IconButton(
              icon: const Icon(Icons.today),
              tooltip: 'Jump to this week',
              onPressed: () => setState(() => _start = null),
            ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next week',
            onPressed: () => _shift(7),
          ),
        ],
      ),
      body: entriesAsync.when(
        data: (entries) => Stack(
          children: [
            // Peeks out from behind the boxes at the right edge.
            const Positioned(
              right: -14,
              top: 24,
              child: LeafDecoration(size: 40, angleDegrees: -25),
            ),
            const Positioned(
              left: -12,
              top: 260,
              child: DoodleDecoration(Doodle.cup, size: 36, angleDegrees: 10),
            ),
            SoftContent(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 12),
                itemCount: days.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final day = days[i];
                  return _DaySection(
                    key: Key('weekDay_${day.year}-${day.month}-${day.day}'),
                    index: i,
                    day: day,
                    today: _today,
                    isSelected: isSameDay(day, selected),
                    entries: entriesForDayView(
                      entries,
                      day,
                      isToday: isSameDay(day, _today),
                    ),
                    onOpen: () => _openDay(day),
                  );
                },
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Error: $error')),
      ),
    );
  }
}

class _DaySection extends ConsumerWidget {
  const _DaySection({
    super.key,
    required this.index,
    required this.day,
    required this.today,
    required this.isSelected,
    required this.entries,
    required this.onOpen,
  });

  final int index;
  final DateTime day;
  final DateTime today;
  final bool isSelected;

  /// This day's entries, chosen by [entriesForDayView].
  final List<Entry> entries;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final palette = softOf(context);
    final groups = groupDayEntries(entries);
    final ordered = [...groups.scheduled, ...groups.anytime];
    final shown = ordered.take(_maxRowsPerDay).toList();
    final hidden = ordered.length - shown.length;

    final relative = formatRelativeDay(day, today: today);
    final isNear =
        relative == 'Today' ||
        relative == 'Tomorrow' ||
        relative == 'Yesterday';

    return SoftBox(
      index: index,
      title: formatHeaderDate(day),
      emphasized: isSelected,
      onTap: onOpen,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isNear)
            Text(
              relative,
              style: theme.textTheme.labelMedium?.copyWith(color: palette.ink),
            ),
          IconButton(
            key: Key('weekAdd_${day.year}-${day.month}-${day.day}'),
            icon: const Icon(Icons.add),
            tooltip: 'Add to ${formatHeaderDate(day)}',
            onPressed: () => _showAddSheet(context, ref, day),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shown.isEmpty)
            Text(
              'Nothing planned',
              style: theme.textTheme.bodySmall?.copyWith(color: palette.mute),
            )
          else
            for (final entry in shown) _EntryRow(entry: entry),
          if (hidden > 0)
            InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '+ $hidden more',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});

  final Entry entry;

  IconData get _icon {
    switch (entry.status) {
      case EntryStatus.done:
        return Icons.check;
      case EntryStatus.dropped:
        return Icons.close;
      case EntryStatus.migrated:
        return Icons.arrow_forward;
      case EntryStatus.open:
        return switch (entry.type) {
          EntryType.task => Icons.fiber_manual_record,
          EntryType.event => Icons.circle_outlined,
          EntryType.note => Icons.remove,
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final struck =
        entry.status == EntryStatus.done || entry.status == EntryStatus.dropped;
    final muted = softOf(context).mute;
    final time = entry.timestamp;
    final palette = softOf(context);
    final bubble = palette.bubbleAt(entry.bubbleColor);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: bubble == null
          ? BorderSide.none
          : BorderSide(color: palette.line.withValues(alpha: 0.3)),
    );

    return Padding(
      // A colored row is a bubble of its own, with a little air around it.
      padding: EdgeInsets.symmetric(vertical: bubble == null ? 0 : 2),
      child: Material(
        color: bubble ?? Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => EditEntryScreen(entry: entry)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  SizedBox(
                    width: 68,
                    child: Text(
                      time == null ? '' : formatTime(time),
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ),
                  Icon(_icon, size: 12, color: muted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.content,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        decoration: struck ? TextDecoration.lineThrough : null,
                        color: struck ? muted : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _showAddSheet(BuildContext context, WidgetRef ref, DateTime day) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _AddToDaySheet(day: day),
  );
}

class _AddToDaySheet extends ConsumerStatefulWidget {
  const _AddToDaySheet({required this.day});

  final DateTime day;

  @override
  ConsumerState<_AddToDaySheet> createState() => _AddToDaySheetState();
}

class _AddToDaySheetState extends ConsumerState<_AddToDaySheet> {
  final _controller = TextEditingController();
  var _type = EntryType.task;

  static const _labels = {
    EntryType.task: 'Task',
    EntryType.event: 'Event',
    EntryType.note: 'Note',
  };

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final content = _controller.text.trim();
    if (content.isEmpty) return;

    await ref
        .read(entryRepositoryProvider)
        .createEntry(content: content, type: _type, plannedDate: widget.day);

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add to ${formatHeaderDate(widget.day)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('weekAddField'),
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'What is it?'),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 12),
          SegmentedButton<EntryType>(
            segments: [
              for (final type in EntryType.values)
                ButtonSegment(value: type, label: Text(_labels[type]!)),
            ],
            selected: {_type},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                setState(() => _type = selection.first),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _submit, child: const Text('Add')),
        ],
      ),
    );
  }
}
