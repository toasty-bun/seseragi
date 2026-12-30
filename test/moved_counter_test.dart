import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/data/repositories/backup_repository.dart';
import 'package:seseragi/data/repositories/collection_repository.dart';
import 'package:seseragi/data/repositories/entry_repository.dart';
import 'package:seseragi/ui/common/entry_actions.dart';
import 'package:seseragi/ui/rapid_log/widgets/entry_tile.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';
import 'package:seseragi/ui/theme/soft_theme.dart';
import 'package:seseragi/util/date_format.dart';

import 'fakes/fake_notification_service.dart';

Entry _entry({int moveCount = 0, EntryStatus status = EntryStatus.open}) =>
    Entry(
      id: 1,
      content: 'Write report',
      type: EntryType.task,
      status: status,
      createdAt: DateTime(2026, 12, 21, 8),
      moveCount: moveCount,
    );

void main() {
  late AppDatabase db;
  late EntryRepository repo;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = EntryRepository(db);
  });

  tearDown(() => db.close());

  Future<Entry> byId(int id) async =>
      (await db.select(db.entries).get()).singleWhere((e) => e.id == id);

  group('counting moves', () {
    test('a new entry has been moved zero times', () async {
      final id = await repo.createEntry(content: 'x', type: EntryType.task);
      expect((await byId(id)).moveCount, 0);
    });

    test('moving to another day counts once per move', () async {
      final id = await repo.createEntry(content: 'x', type: EntryType.task);
      final today = dateOnly(DateTime.now());

      await repo.moveToDay(id, today.add(const Duration(days: 1)));
      await repo.moveToDay(id, today.add(const Duration(days: 2)));

      expect((await byId(id)).moveCount, 2);
    });

    test('a migrated copy carries the count plus one, the original keeps its '
        'own', () async {
      final id = await repo.createEntry(content: 'x', type: EntryType.task);
      var current = id;
      for (var i = 1; i <= 3; i++) {
        current = await repo.migrateEntry(current);
        expect((await byId(current)).moveCount, i);
      }
      expect((await byId(id)).moveCount, 0);
    });

    test('undoing a migration removes the copy and its count', () async {
      final id = await repo.createEntry(content: 'x', type: EntryType.task);
      final copy = await repo.migrateEntry(id);

      await repo.undoMigration(
        originalId: id,
        copyId: copy,
        originalStatus: EntryStatus.open,
      );

      final all = await db.select(db.entries).get();
      expect(all.single.id, id);
      expect(all.single.moveCount, 0);
    });
  });

  group('backup', () {
    late BackupRepository backup;

    setUp(() {
      final notifications = FakeNotificationService();
      backup = BackupRepository(
        db,
        notifications,
        CollectionRepository(db, repo, notifications),
      );
    });

    test('keeps the move count through export and restore', () async {
      final id = await repo.createEntry(content: 'x', type: EntryType.task);
      await repo.moveToDay(id, DateTime.now().add(const Duration(days: 1)));
      await repo.moveToDay(id, DateTime.now().add(const Duration(days: 2)));

      final json = await backup.exportJson();
      await db.delete(db.entries).go();
      await backup.restoreFromJson(json);

      expect((await byId(id)).moveCount, 2);
    });

    test('a backup from before the counter restores as zero', () async {
      final id = await repo.createEntry(content: 'x', type: EntryType.task);
      final document =
          jsonDecode(await backup.exportJson()) as Map<String, Object?>;
      for (final e in document['entries']! as List) {
        (e as Map<String, Object?>).remove('moveCount');
      }

      await backup.restoreFromJson(jsonEncode(document));

      expect((await byId(id)).moveCount, 0);
    });

    test('a negative count is refused', () async {
      await repo.createEntry(content: 'x', type: EntryType.task);
      final document =
          jsonDecode(await backup.exportJson()) as Map<String, Object?>;
      ((document['entries']! as List).first
              as Map<String, Object?>)['moveCount'] =
          -1;

      expect(
        () => backup.restoreFromJson(jsonEncode(document)),
        throwsA(isA<BackupFormatException>()),
      );
    });
  });

  group('the label', () {
    test('starts at the second move', () {
      expect(movedLabel(_entry(moveCount: 0)), isNull);
      expect(movedLabel(_entry(moveCount: 1)), isNull);
      expect(movedLabel(_entry(moveCount: 2)), 'Moved 2\u00d7');
      expect(movedLabel(_entry(moveCount: 10)), 'Moved 10\u00d7');
    });

    test('is only for entries still open', () {
      expect(
        movedLabel(_entry(moveCount: 4, status: EntryStatus.done)),
        isNull,
      );
      expect(
        movedLabel(_entry(moveCount: 4, status: EntryStatus.dropped)),
        isNull,
      );
    });

    Future<void> pump(WidgetTester tester, Entry entry) => tester.pumpWidget(
      MaterialApp(
        theme: softTheme(SoftPalette.stream),
        home: Scaffold(
          body: EntryTile(entry: entry, onAction: (_) {}),
        ),
      ),
    );

    testWidgets('shows on the entry row from the second move', (tester) async {
      await pump(tester, _entry(moveCount: 3));
      expect(find.textContaining('Moved 3\u00d7'), findsOneWidget);
    });

    testWidgets('does not show for a first move', (tester) async {
      await pump(tester, _entry(moveCount: 1));
      expect(find.textContaining('Moved'), findsNothing);
    });
  });
}
