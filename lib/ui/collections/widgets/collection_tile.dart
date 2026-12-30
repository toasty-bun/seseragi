import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database.dart';
import '../../../providers/entry_providers.dart';
import '../../../util/habit_days.dart';
import '../../../util/habit_streak.dart';
import '../../theme/soft_theme.dart';
import 'collection_dot.dart';

class CollectionTile extends ConsumerWidget {
  const CollectionTile({
    super.key,
    required this.collection,
    required this.onTap,
  });

  final Collection collection;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isHabit = collection.templateType == CollectionTemplateType.habit;

    HabitStreakStats? streak;
    if (isHabit) {
      final entriesAsync = ref.watch(
        entriesByCollectionProvider(collection.id),
      );
      streak = entriesAsync.maybeWhen(
        data: (entries) =>
            calculateHabitStreak(entries, weekdays: collection.habitWeekdays),
        orElse: () => null,
      );
    }

    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      tileColor: Colors.transparent,
      leading: CollectionDot(color: Color(collection.color)),
      title: Text(collection.name),
      subtitle: isHabit && collection.habitWeekdays != null
          ? Text(describeHabitDays(collection.habitWeekdays))
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (streak != null && streak.currentStreak > 0) ...[
            Icon(
              Icons.local_fire_department,
              color: softOf(context).flame,
              size: 18,
            ),
            const SizedBox(width: 2),
            Text('${streak.currentStreak}'),
            const SizedBox(width: 8),
          ],
          Chip(
            label: Text(isHabit ? 'Habit' : 'Custom'),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
