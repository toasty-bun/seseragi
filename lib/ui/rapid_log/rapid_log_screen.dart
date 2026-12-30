import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../providers/collection_providers.dart';
import '../../providers/entry_providers.dart';
import '../../providers/selected_day_provider.dart';
import '../../util/date_format.dart';
import '../common/day_entries.dart';
import '../common/entry_actions.dart';
import '../common/quick_add_bar.dart';
import '../search/search_screen.dart';
import '../theme/doodle_decoration.dart';
import '../theme/leaf_decoration.dart';
import '../theme/soft_box.dart';
import 'widgets/entry_tile.dart';

/// The "Today" tab: one day's log at a time, with previous/next navigation.
/// On the current day it also lists unfinished tasks from earlier days so
/// they can be migrated to today or dropped.
class RapidLogScreen extends ConsumerStatefulWidget {
  const RapidLogScreen({super.key});

  @override
  ConsumerState<RapidLogScreen> createState() => _RapidLogScreenState();
}

class _RapidLogScreenState extends ConsumerState<RapidLogScreen> {
  /// The entry just added from the quick-add bar, until the list has scrolled
  /// to it.
  int? _justAddedId;
  final _justAddedKey = GlobalKey();

  DateTime get _today => dateOnly(DateTime.now());

  /// The day being viewed, shared with Timeline and Week.
  DateTime get _day => effectiveDay(ref.read(selectedDayProvider));

  void _select(DateTime day) =>
      ref.read(selectedDayProvider.notifier).select(day);

  /// Brings the entry that was just added into view, only moving the list if
  /// it is off screen. Runs once the entry has actually been built.
  void _scrollToJustAdded() {
    _justAddedId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _justAddedKey.currentContext;
      if (context == null || !context.mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: DateTime(_today.year + 5),
    );
    if (picked != null) _select(picked);
  }

  Future<void> _migrateAll(List<Entry> entries) async {
    final repo = ref.read(entryRepositoryProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);

    final moved = <({Entry original, int copyId})>[];
    for (final entry in entries) {
      moved.add((original: entry, copyId: await repo.migrateEntry(entry.id)));
    }

    showUndoSnackBar(
      messenger,
      'Moved ${moved.length} ${moved.length == 1 ? 'task' : 'tasks'} to today',
      () async {
        for (final m in moved) {
          await repo.undoMigration(
            originalId: m.original.id,
            copyId: m.copyId,
            originalStatus: m.original.status,
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(allEntriesProvider);
    final day = effectiveDay(ref.watch(selectedDayProvider));
    final isToday = isSameDay(day, _today);
    // Moving to another day ends any pending "scroll to what I just added".
    ref.listen(selectedDayProvider, (_, _) => _justAddedId = null);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Previous day',
          onPressed: () => _select(day.subtract(const Duration(days: 1))),
        ),
        title: TextButton(
          onPressed: _pickDay,
          child: Text(
            formatHeaderDate(day),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        centerTitle: true,
        actions: [
          if (!isToday)
            IconButton(
              icon: const Icon(Icons.today),
              tooltip: 'Jump to today',
              onPressed: () => ref.read(selectedDayProvider.notifier).jumpToToday(),
            ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next day',
            onPressed: () => _select(day.add(const Duration(days: 1))),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search entries',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: entriesAsync.when(
              data: (entries) => _buildList(entries, day, isToday),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) =>
                  Center(child: Text('Error: $error')),
            ),
          ),
          // Today logs entries as they happen, future days plan them ahead;
          // past days are a record and take no new entries.
          if (!day.isBefore(_today))
            // Lines up with the list on a wide window.
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: QuickAddBar(
                  plannedDate: isToday ? null : day,
                  // A rebuild, so it also works if the list already updated.
                  onAdded: (id) => setState(() => _justAddedId = id),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildList(List<Entry> entries, DateTime day, bool isToday) {
    final dayEntries = entriesForDayView(entries, day, isToday: isToday);
    final carriedOver = isToday ? unfinishedBefore(entries, day) : <Entry>[];

    if (dayEntries.isEmpty && carriedOver.isEmpty) {
      final message = isToday
          ? 'Nothing logged yet'
          : day.isAfter(_today)
          ? 'Nothing planned for this day'
          : 'Nothing was logged this day';
      return Center(child: Text(message));
    }

    final groups = groupDayEntries(dayEntries);
    final collections = ref.watch(collectionsByIdProvider);

    // Headers only earn their place when there is more than one section.
    final sections = [
      carriedOver.isNotEmpty,
      groups.scheduled.isNotEmpty,
      groups.anytime.isNotEmpty,
    ].where((present) => present).length;
    final showHeaders = sections > 1;

    Widget tile(Entry entry, {String? label}) {
      final justAdded = entry.id == _justAddedId;
      if (justAdded) _scrollToJustAdded();
      return EntryTile(
        // A global key on the new entry lets the list scroll to it.
        key: justAdded ? _justAddedKey : ValueKey(entry.id),
        entry: entry,
        contextLabel: label,
        collection: collections[entry.collectionId],
        contentPadding: EdgeInsets.zero,
        onAction: (action) => applyEntryAction(context, ref, entry, action),
      );
    }

    Widget box(
      Key key,
      int index,
      List<Entry> items, {
      String? title,
      Widget? action,
      bool carried = false,
    }) {
      return SoftBox(
        key: key,
        index: index,
        title: title,
        action: action,
        child: Column(
          children: [
            for (final entry in items)
              tile(entry, label: carried ? formatFromDay(entryDay(entry)) : null),
          ],
        ),
      );
    }

    final boxes = <Widget>[
      if (carriedOver.isNotEmpty)
        box(
          const Key('todaySection_carried'),
          0,
          carriedOver,
          carried: true,
          title: 'Unfinished from earlier (${carriedOver.length})',
          action: TextButton(
            onPressed: () => _migrateAll(carriedOver),
            child: const Text('Move all to today'),
          ),
        ),
      if (groups.scheduled.isNotEmpty)
        box(
          const Key('todaySection_scheduled'),
          1,
          groups.scheduled,
          title: showHeaders ? 'Scheduled' : null,
        ),
      if (groups.anytime.isNotEmpty)
        box(
          const Key('todaySection_anytime'),
          2,
          groups.anytime,
          // With nothing scheduled, "Anytime" would be an odd way to say it.
          title: showHeaders
              ? (groups.scheduled.isEmpty ? 'Today' : 'Anytime')
              : null,
        ),
    ];

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Peeks out from behind the boxes at the right edge.
                const Positioned(
                  right: -18,
                  top: 150,
                  child: LeafDecoration(size: 34, angleDegrees: -30),
                ),
                // And a heart at the left edge.
                const Positioned(
                  left: -18,
                  top: 190,
                  child: DoodleDecoration(
                    Doodle.heart,
                    size: 32,
                    angleDegrees: -18,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(
                      height: 32,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DoodleDecoration(
                              Doodle.cup,
                              size: 28,
                              angleDegrees: -8,
                            ),
                            LeafDecoration(size: 28),
                          ],
                        ),
                      ),
                    ),
                    for (var i = 0; i < boxes.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      boxes[i],
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
