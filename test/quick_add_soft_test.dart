import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/ui/app.dart';
import 'package:seseragi/ui/common/quick_add_bar.dart';
import 'package:seseragi/ui/theme/soft_box.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';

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

  testWidgets('the bar is a flat soft container filled with box 2', (
    tester,
  ) async {
    await pumpApp(tester);

    final bar = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(QuickAddBar),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(bar.elevation, 0);
    expect(bar.color, SoftPalette.stream.boxes[2]);
    expect((bar.shape! as RoundedRectangleBorder).borderRadius, softShapes[2]);

    await disposeApp(tester);
  });

  testWidgets('typing and adding still works', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), 'Buy stamps');
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Buy stamps'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('the type and add buttons meet the Android tap-target size', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    handle.dispose();
    await disposeApp(tester);
  });
}
