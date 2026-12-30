import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/ui/app.dart';
import 'package:seseragi/ui/rapid_log/rapid_log_screen.dart';
import 'package:seseragi/ui/week/week_screen.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  late AppDatabase db;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));

  tearDown(
    () => db.close().timeout(const Duration(seconds: 2), onTimeout: () {}),
  );

  Future<void> open(WidgetTester tester, Size size) async {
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
          data: MediaQueryData(size: size),
          child: const BujoApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('a phone-sized window keeps the bottom bar', (tester) async {
    await open(tester, const Size(400, 800));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await close(tester);
  });

  testWidgets('a laptop-sized window uses a side rail and one screen', (
    tester,
  ) async {
    await open(tester, const Size(900, 800));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(RapidLogScreen), findsOneWidget);
    expect(find.byType(WeekScreen), findsNothing);
    await close(tester);
  });

  testWidgets('a wide window shows Today beside Week', (tester) async {
    await open(tester, const Size(1400, 900));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(RapidLogScreen), findsOneWidget);
    expect(find.byType(WeekScreen), findsOneWidget);

    // Timeline still gets the whole window.
    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();
    expect(find.byType(WeekScreen), findsNothing);
    await close(tester);
  });
}
