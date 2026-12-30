import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/data/repositories/entry_repository.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/ui/app.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';

import 'fakes/fake_notification_service.dart';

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

  tearDown(
    () => db.close().timeout(const Duration(seconds: 2), onTimeout: () {}),
  );

  Future<void> openApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 900);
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
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Color? tileFill(WidgetTester tester, String text) {
    final tile = find.ancestor(
      of: find.text(text),
      matching: find.byType(ListTile),
    );
    return tester.widget<ListTile>(tile).tileColor;
  }

  testWidgets('picking a color on the edit screen colors the entry', (
    tester,
  ) async {
    final id = await repo.createEntry(
      content: 'Water plants',
      type: EntryType.task,
    );
    await openApp(tester);
    expect(tileFill(tester, 'Water plants'), Colors.transparent);

    await tester.tap(find.text('Water plants'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bubbleColor_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect((await repo.getById(id))!.bubbleColor, 3);
    expect(tileFill(tester, 'Water plants'), SoftPalette.stream.bubbles[3]);
    await disposeApp(tester);
  });

  testWidgets('"No color" puts an entry back to the default look', (
    tester,
  ) async {
    final id = await repo.createEntry(
      content: 'Water plants',
      type: EntryType.task,
    );
    final entry = (await repo.getById(id))!;
    await repo.updateEntry(entry.copyWith(bubbleColor: const Value(1)));
    await openApp(tester);
    expect(tileFill(tester, 'Water plants'), SoftPalette.stream.bubbles[1]);

    await tester.tap(find.text('Water plants'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bubbleColor_none')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();

    expect((await repo.getById(id))!.bubbleColor, isNull);
    expect(tileFill(tester, 'Water plants'), Colors.transparent);
    await disposeApp(tester);
  });

  testWidgets('every color dot is announced by name and is 48 dp to tap', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await repo.createEntry(content: 'Water plants', type: EntryType.task);
    await openApp(tester);
    await tester.tap(find.text('Water plants'));
    await tester.pumpAndSettle();

    for (final name in ['No color', ...SoftPalette.bubbleNames]) {
      expect(find.bySemanticsLabel(name), findsOneWidget, reason: name);
    }
    final size = tester.getSize(find.byKey(const Key('bubbleColor_0')));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    handle.dispose();
    await disposeApp(tester);
  });

  testWidgets('a colored entry is a bubble of its own on Week', (tester) async {
    final id = await repo.createEntry(
      content: 'Water plants',
      type: EntryType.task,
    );
    final other = await repo.createEntry(
      content: 'Plain one',
      type: EntryType.task,
    );
    final entry = (await repo.getById(id))!;
    await repo.updateEntry(entry.copyWith(bubbleColor: const Value(1)));
    await openApp(tester);
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    Color? fill(String text) => tester
        .widget<Material>(
          find
              .ancestor(of: find.text(text), matching: find.byType(Material))
              .first,
        )
        .color;

    expect(other, isNot(id));
    expect(fill('Water plants'), SoftPalette.stream.bubbles[1]);
    expect(fill('Plain one'), Colors.transparent);
    await disposeApp(tester);
  });

  test('moving an entry to today keeps its color on the copy', () async {
    final id = await repo.createEntry(
      content: 'Carry on',
      type: EntryType.task,
    );
    final entry = (await repo.getById(id))!;
    await repo.updateEntry(entry.copyWith(bubbleColor: const Value(2)));

    final copyId = await repo.migrateEntry(id);

    expect((await repo.getById(copyId))!.bubbleColor, 2);
  });
}
