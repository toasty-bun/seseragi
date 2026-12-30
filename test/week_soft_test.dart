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
import 'package:seseragi/util/date_format.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  late AppDatabase db;
  late EntryRepository repo;
  final today = dateOnly(DateTime.now());
  DateTime inDays(int n) => DateTime(today.year, today.month, today.day + n);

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

  Future<void> openWeek(
    WidgetTester tester, {
    Size size = const Size(800, 3000),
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
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Finder dayKey(DateTime d) =>
      find.byKey(Key('weekDay_${d.year}-${d.month}-${d.day}'));

  testWidgets('each day is a soft box titled with its date, as a heading', (
    tester,
  ) async {
    await openWeek(tester);

    for (var i = 0; i < 7; i++) {
      final box = find.descendant(
        of: dayKey(inDays(i)),
        matching: find.byType(SoftBox),
      );
      expect(box, findsOneWidget, reason: 'day $i');
      expect(tester.widget<SoftBox>(box).index, i);
    }
    final title = find.text(formatHeaderDate(inDays(1)).toUpperCase());
    expect(title, findsOneWidget);
    expect(
      find.ancestor(
        of: title,
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.header == true,
        ),
      ),
      findsOneWidget,
    );
    await disposeApp(tester);
  });

  testWidgets("the selected day has an ink outline, the others the hairline", (
    tester,
  ) async {
    await openWeek(tester);
    await tester.tap(find.text(formatHeaderDate(inDays(2)).toUpperCase()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    RoundedRectangleBorder shapeOf(DateTime d) =>
        tester
                .widget<Material>(
                  find
                      .descendant(
                        of: dayKey(d),
                        matching: find.byType(Material),
                      )
                      .first,
                )
                .shape!
            as RoundedRectangleBorder;
    expect(shapeOf(inDays(2)).side.color, SoftPalette.stream.ink);
    expect(shapeOf(inDays(2)).side.width, 2);
    expect(shapeOf(inDays(4)).side.width, 1);
    await disposeApp(tester);
  });

  testWidgets('the plus adds to that day and the sheet is soft', (
    tester,
  ) async {
    await openWeek(tester);
    await tester.tap(
      find.byKey(
        Key('weekAdd_${inDays(2).year}-${inDays(2).month}-${inDays(2).day}'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Material>(
            find
                .descendant(
                  of: find.byType(BottomSheet),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color,
      SoftPalette.stream.boxes[2],
    );
    await tester.enterText(find.byKey(const Key('weekAddField')), 'Dentist');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Dentist'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('"+ n more" and "Nothing planned" read at 4.5:1', (tester) async {
    for (var i = 0; i < 7; i++) {
      await repo.createEntry(
        content: 'Busy $i',
        type: EntryType.task,
        plannedDate: inDays(1),
      );
    }
    await openWeek(tester);
    for (final text in ['+ 2 more', 'Nothing planned']) {
      final finder = find.text(text).first;
      final color = tester.widget<Text>(finder).style!.color!;
      final fill = tester
          .widget<Material>(
            find.ancestor(of: finder, matching: find.byType(Material)).first,
          )
          .color!;
      expect(
        contrastRatio(color, fill),
        greaterThanOrEqualTo(4.5),
        reason: text,
      );
    }
    await disposeApp(tester);
  });

  testWidgets('at text scale 2.0 five long entries do not overflow', (
    tester,
  ) async {
    for (var i = 0; i < 5; i++) {
      await repo.createEntry(
        content: 'A very long entry title that keeps going and going $i',
        type: EntryType.task,
        timestamp: inDays(1).add(Duration(hours: 8 + i)),
      );
    }
    await openWeek(tester, size: const Size(360, 3000), textScale: 2);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('on a 1000 dp window the week is centered, at most 640 dp wide', (
    tester,
  ) async {
    await openWeek(tester, size: const Size(1000, 3000));
    final rect = tester.getRect(dayKey(inDays(1)));
    expect(rect.width, lessThanOrEqualTo(640));
    expect(rect.center.dx, closeTo(_paneCenter(tester), 1));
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
