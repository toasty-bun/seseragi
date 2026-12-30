import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/data/repositories/collection_repository.dart';
import 'package:seseragi/data/repositories/entry_repository.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/ui/app.dart';
import 'package:seseragi/ui/collections/widgets/collection_dot.dart';
import 'package:seseragi/ui/theme/soft_box.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  late AppDatabase db;
  late CollectionRepository collections;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final notifications = FakeNotificationService();
    collections = CollectionRepository(db, EntryRepository(db), notifications);
  });

  tearDown(
    () => db.close().timeout(const Duration(seconds: 2), onTimeout: () {}),
  );

  Future<int> add(String name, {int color = 0xFFE53935, bool habit = false}) =>
      collections.createCollection(
        name: name,
        color: color,
        templateType: habit
            ? CollectionTemplateType.habit
            : CollectionTemplateType.custom,
      );

  Future<void> openCollections(WidgetTester tester) async {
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
    await tester.tap(find.text('Collections'));
    await tester.pumpAndSettle();
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Color fillOf(WidgetTester tester, Finder box) => tester
      .widget<Material>(
        find.descendant(of: box, matching: find.byType(Material)).first,
      )
      .color!;

  testWidgets('each collection is its own soft box, cycling the four fills', (
    tester,
  ) async {
    final ids = [for (var i = 0; i < 5; i++) await add('List $i')];
    await openCollections(tester);

    final fills = [
      for (final id in ids)
        fillOf(tester, find.byKey(Key('collectionBox_$id'))),
    ];
    expect(fills.take(4).toSet(), hasLength(4));
    expect(fills[4], fills[0]);

    await tester.tap(find.text('List 2'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('entriesBox')), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('the list is centered and at most 640 dp wide on a wide window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final id = await add('Wide');
    await openCollections(tester);

    final rect = tester.getRect(find.byKey(Key('collectionBox_$id')));
    expect(rect.width, lessThanOrEqualTo(640));
    expect(rect.center.dx, closeTo(_paneCenter(tester), 1));
    await disposeApp(tester);
  });

  testWidgets('a habit shows its streak, days and reminder in one box and '
      'its entries in another', (tester) async {
    await add('Drink Water', habit: true);
    await openCollections(tester);
    await tester.tap(find.text('Drink Water'));
    await tester.pumpAndSettle();

    final habit = find.byKey(const Key('habitBox'));
    expect(
      find.descendant(of: habit, matching: find.text('0 days')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: habit,
        matching: find.byKey(const Key('editHabitDays')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: habit, matching: find.text('Set reminder')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('entriesBox')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('entriesBox')),
        matching: find.byIcon(Icons.fiber_manual_record),
      ),
      findsOneWidget,
    );
    await disposeApp(tester);
  });

  testWidgets('at text scale 2.0 a long name and a streak do not overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await add(
      'A very long collection name that keeps going and going for ages',
      habit: true,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(
            FakeNotificationService(),
          ),
        ],
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(2),
          ),
          child: const BujoApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Collections'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('A very long'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('no collections shows the empty message and no boxes', (
    tester,
  ) async {
    await openCollections(tester);
    expect(find.text('No collections yet'), findsOneWidget);
    expect(find.byType(SoftBox), findsNothing);
    await disposeApp(tester);
  });

  testWidgets('no entries shows its message inside the entries box', (
    tester,
  ) async {
    await add('Empty');
    await openCollections(tester);
    await tester.tap(find.text('Empty'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('entriesBox')),
        matching: find.text('No entries yet'),
      ),
      findsOneWidget,
    );
    await disposeApp(tester);
  });

  testWidgets("a yellow collection's dot is outlined in ink", (tester) async {
    await add('Sunny', color: 0xFFFDD835);
    await openCollections(tester);
    final dot = find.descendant(
      of: find.byType(CollectionDot),
      matching: find.byType(Container),
    );
    final decoration =
        tester.widget<Container>(dot.first).decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFFFDD835));
    expect((decoration.border! as Border).top.color, SoftPalette.stream.ink);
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
