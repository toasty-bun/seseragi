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
import 'package:seseragi/ui/theme/soft_box.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';
import 'package:seseragi/ui/theme/soft_theme.dart';
import 'package:seseragi/ui/timeline/widgets/timeline_entry_block.dart';
import 'package:seseragi/util/date_format.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  late AppDatabase db;
  late EntryRepository repo;
  final today = dateOnly(DateTime.now());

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

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<void> openTimeline(
    WidgetTester tester, {
    Size size = const Size(800, 900),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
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
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: const BujoApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();
  }

  testWidgets('block text reads at 4.5:1 for every type and status, in every '
      'palette', (tester) async {
    final at = today.add(const Duration(hours: 9));
    final ids = [
      await repo.createEntry(
        content: 'task',
        type: EntryType.task,
        timestamp: at,
      ),
      await repo.createEntry(
        content: 'event',
        type: EntryType.event,
        timestamp: at,
      ),
      await repo.createEntry(
        content: 'note',
        type: EntryType.note,
        timestamp: at,
      ),
      await repo.createEntry(
        content: 'done',
        type: EntryType.task,
        timestamp: at,
      ),
      await repo.createEntry(
        content: 'dropped',
        type: EntryType.task,
        timestamp: at,
      ),
    ];
    await repo.updateStatus(ids[3], EntryStatus.done);
    await repo.updateStatus(ids[4], EntryStatus.dropped);
    final entries = await db.select(db.entries).get();

    for (final p in SoftPalette.all) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: softTheme(p),
            home: Scaffold(
              body: Stack(
                children: [
                  for (final e in entries)
                    TimelineEntryBlock(
                      key: ValueKey(e.id),
                      entry: e,
                      left: 0,
                      width: 200,
                      top: 40.0 * e.id,
                      height: 36,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final e in entries) {
        final block = find.byKey(ValueKey(e.id));
        final fill = tester
            .widget<Material>(
              find.descendant(of: block, matching: find.byType(Material)).first,
            )
            .color!;
        final text = tester.widget<Text>(
          find.descendant(of: block, matching: find.byType(Text)),
        );
        expect(
          contrastRatio(text.style!.color!, fill),
          greaterThanOrEqualTo(4.5),
          reason: '${p.name} ${e.content}',
        );
      }
    }
  });

  testWidgets('the not-scheduled panel is a soft box with a count', (
    tester,
  ) async {
    await repo.createEntry(content: 'Call mum', type: EntryType.task);
    await openTimeline(tester);
    final panel = find.byKey(const Key('unscheduledPanel'));
    expect(tester.widget(panel), isA<SoftBox>());
    expect(find.text('NOT SCHEDULED (1)'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('the now-line is the palette flame', (tester) async {
    await openTimeline(tester);
    final dot = find.descendant(
      of: find.byKey(const Key('timelineNowLine')),
      matching: find.byType(Container),
    );
    final decoration =
        tester.widget<Container>(dot.first).decoration! as BoxDecoration;
    expect(decoration.color, SoftPalette.stream.flame);
    await disposeApp(tester);
  });

  testWidgets('blocks are rounded and still open the entry on tap', (
    tester,
  ) async {
    await repo.createEntry(
      content: 'Standup',
      type: EntryType.event,
      timestamp: today.add(const Duration(hours: 9)),
    );
    await openTimeline(tester);
    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(TimelineEntryBlock),
            matching: find.byType(Material),
          )
          .first,
    );
    final shape = material.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(14));
    // The timeline opens scrolled to "now", so a 9am block can be off-screen
    // later in the day; scroll it into view first.
    await tester.ensureVisible(find.text('Standup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Standup'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back'), findsOneWidget); // edit screen is open
    await disposeApp(tester);
  });

  testWidgets('three overlapping entries on a phone keep their text without '
      'overflow, at text scale 2 too', (tester) async {
    final at = today.add(const Duration(hours: 9));
    for (final name in ['Alpha meeting', 'Beta call', 'Gamma errand']) {
      await repo.createEntry(
        content: name,
        type: EntryType.task,
        timestamp: at,
      );
    }
    await repo.createEntry(content: 'Waiting one', type: EntryType.task);
    await openTimeline(tester, size: const Size(360, 800), textScale: 2);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });
}
