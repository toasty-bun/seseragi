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
import 'package:seseragi/ui/common/quick_add_bar.dart';
import 'package:seseragi/ui/theme/soft_box.dart';
import 'package:seseragi/util/date_format.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  final today = dateOnly(DateTime.now());
  final yesterday = today.subtract(const Duration(days: 1));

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

  Future<int> add(
    String content, {
    DateTime? at,
    DateTime? created,
  }) async {
    final id = await repo.createEntry(
      content: content,
      type: EntryType.task,
      timestamp: at,
    );
    if (created != null) {
      final e = (await repo.getById(id))!;
      await repo.updateEntry(e.copyWith(createdAt: created));
    }
    return id;
  }

  Future<void> pumpApp(WidgetTester tester) async {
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

  // See test/widget_test.dart for why this is needed.
  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Material material(WidgetTester tester, Key key) => tester.widget<Material>(
    find.descendant(of: find.byKey(key), matching: find.byType(Material)).first,
  );

  const carried = Key('todaySection_carried');
  const scheduled = Key('todaySection_scheduled');
  const anytime = Key('todaySection_anytime');

  testWidgets('carried-over, scheduled and anytime entries each get a box', (
    tester,
  ) async {
    await add('Old task', created: yesterday);
    await add('Standup', at: today.add(const Duration(hours: 9)));
    await add('Water the plants');
    await pumpApp(tester);

    expect(find.byKey(carried), findsOneWidget);
    expect(find.byKey(scheduled), findsOneWidget);
    expect(find.byKey(anytime), findsOneWidget);
    final fills = {
      for (final k in [carried, scheduled, anytime]) material(tester, k).color,
    };
    expect(fills, hasLength(3));
    expect(find.text('UNFINISHED FROM EARLIER (1)'), findsOneWidget);
    expect(find.text('SCHEDULED'), findsOneWidget);
    expect(find.text('ANYTIME'), findsOneWidget);

    await disposeApp(tester);
  });

  testWidgets('a lone section has no title of its own', (tester) async {
    await add('Water the plants');
    await pumpApp(tester);

    expect(find.byKey(anytime), findsOneWidget);
    expect(find.text('TODAY'), findsNothing);
    expect(find.text('ANYTIME'), findsNothing);

    await disposeApp(tester);
  });

  testWidgets('Move all to today still moves the carried-over tasks', (
    tester,
  ) async {
    await add('Old task', created: yesterday);
    await pumpApp(tester);

    await tester.tap(find.text('Move all to today'));
    await tester.pumpAndSettle();

    expect(find.byKey(carried), findsNothing);
    expect(find.text('Old task'), findsOneWidget);

    await disposeApp(tester);
  });

  testWidgets('at text scale 2.0 nothing overflows', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await add('Old task with a rather long name to make it wrap', created: yesterday);
    await add('Standup with the whole team about the quarterly plan',
        at: today.add(const Duration(hours: 9)));
    await add('Water the plants and then the other plants in the other room');
    await pumpApp(tester);

    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('an empty Today shows its message and no boxes', (tester) async {
    await pumpApp(tester);

    expect(find.text('Nothing logged yet'), findsOneWidget);
    expect(find.byType(SoftBox), findsNothing);

    await disposeApp(tester);
  });

  testWidgets('swiping an entry inside a box still marks it done', (
    tester,
  ) async {
    final id = await add('Water the plants');
    await pumpApp(tester);

    expect(material(tester, anytime).clipBehavior, Clip.antiAlias);
    await tester.drag(find.byKey(ValueKey('swipe_$id')), const Offset(500, 0));
    await tester.pumpAndSettle();

    expect((await repo.getById(id))!.status, EntryStatus.done);
    await disposeApp(tester);
  });

  testWidgets('on a wide window the list is centered and at most 640 dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await add('Water the plants');
    await pumpApp(tester);

    final box = tester.getRect(find.byKey(anytime));
    expect(box.width, lessThanOrEqualTo(640));
    expect(box.center.dx, closeTo(_paneCenter(tester), 1));

    await disposeApp(tester);
  });

  testWidgets('box titles are announced as headings', (tester) async {
    final handle = tester.ensureSemantics();
    await add('Old task', created: yesterday);
    await add('Water the plants');
    await pumpApp(tester);

    expect(
      tester
          .getSemantics(find.text('UNFINISHED FROM EARLIER (1)'))
          .getSemanticsData()
          .flagsCollection
          .isHeader,
      isTrue,
    );
    handle.dispose();
    await disposeApp(tester);
  });

  testWidgets('on a wide window the quick-add bar lines up with the list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await add('Water the plants');
    await pumpApp(tester);

    final bar = tester.getRect(find.byType(QuickAddBar));
    expect(bar.width, lessThanOrEqualTo(640));
    expect(bar.center.dx, closeTo(_paneCenter(tester), 1));

    await disposeApp(tester);
  });
}

/// The middle of the area right of the side rail, where the content is
/// centered on a laptop-sized window.
double _paneCenter(WidgetTester tester) {
  final railWidth = tester.getSize(find.byType(NavigationRail)).width;
  final window = tester.view.physicalSize.width;
  return railWidth + (window - railWidth) / 2;
}
