import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/ui/app.dart';
import 'package:seseragi/util/week_recap.dart';

import 'fakes/fake_notification_service.dart';

// A Monday: the week under test is 2026-12-14 to 2026-12-20.
final _start = DateTime(2026, 12, 14);

Entry _task(
  int id, {
  required int day,
  EntryStatus status = EntryStatus.open,
  int moves = 0,
  int? collectionId,
  EntryType type = EntryType.task,
}) => Entry(
  id: id,
  content: 't$id',
  type: type,
  status: status,
  plannedDate: DateTime(2026, 12, day),
  createdAt: DateTime(2026, 12, 1, 8, id),
  collectionId: collectionId,
  moveCount: moves,
);

Collection _habit(int id, String name) => Collection(
  id: id,
  name: name,
  color: 0xFF43A047,
  templateType: CollectionTemplateType.habit,
  createdAt: DateTime(2026, 11, 1),
);

void main() {
  group('buildWeekRecap', () {
    test('counts tasks by what became of them, only inside the week', () {
      final recap = buildWeekRecap(
        [
          _task(1, day: 14, status: EntryStatus.done),
          _task(2, day: 20, status: EntryStatus.done),
          _task(3, day: 15),
          _task(4, day: 16, status: EntryStatus.dropped),
          _task(5, day: 17, status: EntryStatus.migrated),
          _task(6, day: 13, status: EntryStatus.done), // the day before
          _task(7, day: 21, status: EntryStatus.done), // the day after
          _task(8, day: 15, type: EntryType.note),
        ],
        const [],
        start: _start,
      );

      expect(recap.done, 2);
      expect(recap.open, 1);
      expect(recap.dropped, 1);
      expect(recap.moved, 1);
      expect(recap.total, 4);
      expect(recap.headline, 'You finished 2 of 4 tasks.');
    });

    test('says so when everything was finished, or nothing was planned', () {
      expect(
        buildWeekRecap(
          [
            _task(1, day: 14, status: EntryStatus.done),
            _task(2, day: 15, status: EntryStatus.done),
          ],
          const [],
          start: _start,
        ).headline,
        'You finished all 2 tasks.',
      );
      expect(
        buildWeekRecap(const [], const [], start: _start).headline,
        'No tasks this week.',
      );
      expect(
        buildWeekRecap(
          [_task(1, day: 14, status: EntryStatus.migrated)],
          const [],
          start: _start,
        ).headline,
        'Every task this week was carried to another day.',
      );
    });

    test('habits show days kept out of days planned', () {
      final recap = buildWeekRecap(
        [
          _task(1, day: 14, status: EntryStatus.done, collectionId: 1),
          _task(2, day: 15, status: EntryStatus.done, collectionId: 1),
          _task(3, day: 16, collectionId: 1),
          _task(4, day: 17, status: EntryStatus.dropped, collectionId: 1),
          _task(5, day: 14, collectionId: 2), // a plain collection
        ],
        [
          _habit(1, 'Drink Water'),
          _habit(3, 'Unused habit'),
          Collection(
            id: 2,
            name: 'Reading',
            color: 1,
            templateType: CollectionTemplateType.custom,
            createdAt: DateTime(2026, 11, 1),
          ),
        ],
        start: _start,
      );

      expect(recap.habits, hasLength(1));
      expect(recap.habits.single.name, 'Drink Water');
      expect(recap.habits.single.kept, 2);
      expect(recap.habits.single.planned, 3);
    });

    test('stuck tasks are open, moved twice or more, most moved first, at '
        'most three', () {
      final recap = buildWeekRecap(
        [
          _task(1, day: 14, moves: 2),
          _task(2, day: 15, moves: 7),
          _task(3, day: 16, moves: 1),
          _task(4, day: 17, moves: 5, status: EntryStatus.done),
          _task(5, day: 18, moves: 4),
          _task(6, day: 19, moves: 3),
          _task(7, day: 25, moves: 9), // after the week
        ],
        const [],
        start: _start,
      );

      expect(recap.stuck.map((e) => e.id), [2, 5, 6]);
    });
  });

  group('the recap page', () {
    late AppDatabase db;

    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    });

    setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));

    tearDown(
      () => db.close().timeout(const Duration(seconds: 2), onTimeout: () {}),
    );

    testWidgets('opens from Week on the last seven days and goes back', (
      tester,
    ) async {
      final today = DateTime.now();
      await db
          .into(db.entries)
          .insert(
            EntriesCompanion.insert(
              content: 'Stuck thing',
              type: EntryType.task,
              status: EntryStatus.open,
              plannedDate: Value(DateTime(today.year, today.month, today.day)),
              moveCount: const Value(4),
            ),
          );
      await db
          .into(db.entries)
          .insert(
            EntriesCompanion.insert(
              content: 'Finished thing',
              type: EntryType.task,
              status: EntryStatus.done,
              plannedDate: Value(
                DateTime(today.year, today.month, today.day - 2),
              ),
            ),
          );

      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            notificationServiceProvider.overrideWithValue(
              FakeNotificationService(),
            ),
          ],
          child: const BujoApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('weekRecapButton')));
      await tester.pumpAndSettle();

      expect(find.text('You finished 1 of 2 tasks.'), findsOneWidget);
      expect(find.text('Stuck thing'), findsOneWidget);
      expect(find.text('Moved 4\u00d7'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byKey(const Key('recapNext'))).onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('recapPrevious')));
      await tester.pumpAndSettle();
      expect(find.text('No tasks this week.'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byKey(const Key('recapNext'))).onPressed,
        isNotNull,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });
  });
}
