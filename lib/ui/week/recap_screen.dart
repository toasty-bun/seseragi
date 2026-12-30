import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/collection_providers.dart';
import '../../providers/entry_providers.dart';
import '../../util/date_format.dart';
import '../../util/week_recap.dart';
import '../theme/soft_box.dart';
import '../theme/soft_content.dart';
import '../theme/soft_theme.dart';

/// A plain look back at seven days: what got done, what moved on, how the
/// habits went, and the tasks that keep getting moved. All of it is worked
/// out on the device from the journal.
///
/// Opens on the last seven days, ending today; the arrows go back a week at a
/// time.
class RecapScreen extends ConsumerStatefulWidget {
  const RecapScreen({super.key});

  @override
  ConsumerState<RecapScreen> createState() => _RecapScreenState();
}

class _RecapScreenState extends ConsumerState<RecapScreen> {
  /// How many whole weeks back from the last seven days.
  int _weeksBack = 0;

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(allEntriesProvider);
    final collections = ref.watch(allCollectionsProvider);
    final today = dateOnly(DateTime.now());
    final start = DateTime(
      today.year,
      today.month,
      today.day - 6 - 7 * _weeksBack,
    );
    final end = DateTime(start.year, start.month, start.day + 6);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('recapPrevious'),
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Week before',
          onPressed: () => setState(() => _weeksBack++),
        ),
        title: Text('Recap \u00b7 ${formatDayRange(start, end)}'),
        centerTitle: true,
        actions: [
          IconButton(
            key: const Key('recapNext'),
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Week after',
            onPressed: _weeksBack == 0
                ? null
                : () => setState(() => _weeksBack--),
          ),
        ],
      ),
      body: switch ((entries, collections)) {
        (AsyncData(value: final e), AsyncData(value: final c)) => SoftContent(
          child: _Recap(recap: buildWeekRecap(e, c, start: start)),
        ),
        (AsyncError(:final error), _) ||
        (_, AsyncError(:final error)) => Center(child: Text('Error: $error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Recap extends StatelessWidget {
  const _Recap({required this.recap});

  final WeekRecap recap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = softOf(context);
    final small = theme.textTheme.bodyMedium?.copyWith(color: palette.mute);

    Widget line(String label, int value, {String? key}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            '$value',
            key: key == null ? null : Key(key),
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        SoftBox(
          index: 0,
          emphasized: true,
          child: Text(
            recap.headline,
            key: const Key('recapHeadline'),
            style: theme.textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 12),
        SoftBox(
          index: 1,
          title: 'Tasks',
          child: Column(
            children: [
              line('Done', recap.done, key: 'recapDone'),
              line('Still open', recap.open, key: 'recapOpen'),
              line('Moved to another day', recap.moved, key: 'recapMoved'),
              line('Dropped', recap.dropped, key: 'recapDropped'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SoftBox(
          index: 2,
          title: 'Habits',
          child: recap.habits.isEmpty
              ? Text('No habit days this week', style: small)
              : Column(
                  children: [
                    for (final h in recap.habits)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Text(
                              '\u25cf ',
                              style: TextStyle(color: Color(h.color)),
                            ),
                            Expanded(child: Text(h.name)),
                            Text(
                              '${h.kept} of ${h.planned} '
                              '${h.planned == 1 ? 'day' : 'days'}',
                              style: small,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        SoftBox(
          index: 3,
          title: 'Stuck',
          child: recap.stuck.isEmpty
              ? Text('Nothing keeps getting moved', style: small)
              : Column(
                  children: [
                    for (final e in recap.stuck)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(child: Text(e.content)),
                            Text('Moved ${e.moveCount}\u00d7', style: small),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
