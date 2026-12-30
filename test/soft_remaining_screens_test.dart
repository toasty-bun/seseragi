import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/data/repositories/entry_repository.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/ui/backup/backup_screen.dart';
import 'package:seseragi/ui/edit_entry/edit_entry_screen.dart';
import 'package:seseragi/ui/onboarding/walkthrough_screen.dart';
import 'package:seseragi/ui/search/search_screen.dart';
import 'package:seseragi/ui/theme/soft_box.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';
import 'package:seseragi/ui/theme/soft_theme.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> open(
    WidgetTester tester,
    Widget screen, {
    SoftPalette palette = SoftPalette.stream,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(400, 2000);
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
        child: MaterialApp(
          theme: softTheme(palette),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: screen,
        ),
      ),
    );
    // Not pumpAndSettle: the backup list shows a progress bar while loading.
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('search shows each result in its own soft box', (tester) async {
    final repo = EntryRepository(db);
    await repo.createEntry(content: 'Plan the trip', type: EntryType.task);
    await repo.createEntry(content: 'Plan dinner', type: EntryType.task);
    await open(tester, const SearchScreen());
    expect(find.byType(SoftBox), findsNWidgets(2));
    await disposeApp(tester);
  });

  testWidgets('backup groups its parts into soft boxes', (tester) async {
    await open(tester, const BackupScreen());
    expect(find.byType(SoftBox), findsNWidgets(4));
    await disposeApp(tester);
  });

  testWidgets('every walkthrough page is a soft box', (tester) async {
    await open(tester, const WalkthroughScreen());
    expect(find.byType(SoftBox), findsOneWidget);
    await disposeApp(tester);
  });

  for (final palette in SoftPalette.all) {
    testWidgets('edit entry uses soft boxes and survives text scale 2 in '
        '${palette.name}', (tester) async {
      final repo = EntryRepository(db);
      final id = await repo.createEntry(
        content: 'A rather long entry to see how the box wraps its text',
        type: EntryType.task,
      );
      final entry = (await repo.getById(id))!;
      await open(
        tester,
        EditEntryScreen(entry: entry),
        palette: palette,
        textScale: 2,
      );
      expect(find.byType(SoftBox), findsNWidgets(3));
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    });
  }
}
