import '../data/database.dart';
import '../ui/common/day_entries.dart';
import 'date_format.dart';

/// How a habit went over a week: [kept] of its [planned] days were done.
class HabitRecap {
  const HabitRecap({
    required this.name,
    required this.color,
    required this.kept,
    required this.planned,
  });

  final String name;
  final int color;
  final int kept;
  final int planned;
}

/// What happened to the tasks of one week, worked out from the journal alone.
class WeekRecap {
  const WeekRecap({
    required this.done,
    required this.open,
    required this.dropped,
    required this.moved,
    required this.habits,
    required this.stuck,
  });

  /// Tasks of the week that were finished, are still open, or were dropped.
  final int done;
  final int open;
  final int dropped;

  /// Tasks that were carried on to another day, so they count there instead.
  final int moved;

  /// Habits that had days this week, in the order given.
  final List<HabitRecap> habits;

  /// Open tasks that keep being moved (two moves or more), most moved first,
  /// at most [stuckLimit].
  final List<Entry> stuck;

  static const stuckLimit = 3;

  /// Tasks that stayed on their day: what "finished of" is measured against.
  int get total => done + open + dropped;

  /// One plain sentence about the week.
  String get headline {
    if (total == 0) {
      return moved == 0
          ? 'No tasks this week.'
          : 'Every task this week was carried to another day.';
    }
    if (done == total) {
      return total == 1
          ? 'You finished your task.'
          : 'You finished all $total tasks.';
    }
    return 'You finished $done of $total ${total == 1 ? 'task' : 'tasks'}.';
  }
}

/// The recap of the seven days starting at [start].
///
/// Tasks belong to the day they are planned for (see [entryDay]). A task
/// carried to another day leaves a "moved" original behind; it is counted as
/// moved here and the copy is counted on its new day.
WeekRecap buildWeekRecap(
  List<Entry> entries,
  List<Collection> collections, {
  required DateTime start,
}) {
  final first = dateOnly(start);
  final end = DateTime(first.year, first.month, first.day + 7);
  bool inWeek(Entry e) {
    final day = entryDay(e);
    return !day.isBefore(first) && day.isBefore(end);
  }

  var done = 0, open = 0, dropped = 0, moved = 0;
  for (final e in entries) {
    if (e.type != EntryType.task || !inWeek(e)) continue;
    switch (e.status) {
      case EntryStatus.done:
        done++;
      case EntryStatus.open:
        open++;
      case EntryStatus.dropped:
        dropped++;
      case EntryStatus.migrated:
        moved++;
    }
  }

  final habits = <HabitRecap>[];
  for (final c in collections) {
    if (c.templateType != CollectionTemplateType.habit) continue;
    final days = entries.where(
      (e) =>
          e.collectionId == c.id &&
          e.type == EntryType.task &&
          e.status != EntryStatus.migrated &&
          e.status != EntryStatus.dropped &&
          inWeek(e),
    );
    if (days.isEmpty) continue;
    habits.add(
      HabitRecap(
        name: c.name,
        color: c.color,
        kept: days.where((e) => e.status == EntryStatus.done).length,
        planned: days.length,
      ),
    );
  }

  final stuck =
      entries
          .where(
            (e) =>
                e.type == EntryType.task &&
                e.status == EntryStatus.open &&
                e.moveCount >= 2 &&
                entryDay(e).isBefore(end),
          )
          .toList()
        ..sort((a, b) {
          final byCount = b.moveCount.compareTo(a.moveCount);
          return byCount != 0 ? byCount : a.createdAt.compareTo(b.createdAt);
        });

  return WeekRecap(
    done: done,
    open: open,
    dropped: dropped,
    moved: moved,
    habits: habits,
    stuck: stuck.take(WeekRecap.stuckLimit).toList(),
  );
}
