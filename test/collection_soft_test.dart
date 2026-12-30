import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/ui/app.dart';
import 'package:seseragi/ui/collections/widgets/collection_dot.dart';
import 'package:seseragi/ui/collections/widgets/collection_palette.dart';
import 'package:seseragi/ui/collections/widgets/habit_streak_view.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';
import 'package:seseragi/ui/theme/soft_theme.dart';
import 'package:seseragi/util/habit_streak.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Widget under(SoftPalette p, Widget child) =>
      MaterialApp(theme: softTheme(p), home: Scaffold(body: child));

  testWidgets('the picker check is readable on every collection color',
      (tester) async {
    for (final p in SoftPalette.all) {
      for (final color in collectionPalette) {
        await tester.pumpWidget(
          under(p, CollectionColorPicker(selected: color, onChanged: (_) {})),
        );
        await tester.pumpAndSettle();
        final icon = tester.widget<Icon>(find.byIcon(Icons.check));
        expect(icon.color, readableOn(color, p), reason: '${p.name} $color');
      }
    }
  });

  testWidgets('the yellow gets an ink check, not a white one',
      (tester) async {
    const yellow = Color(0xFFFDD835);
    await tester.pumpWidget(
      under(
        SoftPalette.stream,
        CollectionColorPicker(selected: yellow, onChanged: (_) {}),
      ),
    );
    expect(
      tester.widget<Icon>(find.byIcon(Icons.check)).color,
      SoftPalette.stream.ink,
    );
  });

  testWidgets('the dot has an ink outline', (tester) async {
    await tester.pumpWidget(
      under(
        SoftPalette.stream,
        const CollectionDot(color: Color(0xFFFDD835)),
      ),
    );
    final box = tester.widget<Container>(find.byType(Container).first);
    final border = (box.decoration! as BoxDecoration).border! as Border;
    expect(border.top.color, SoftPalette.stream.ink);
    expect(border.top.width, 1.5);
  });

  HabitStreakStats stats(int current) => HabitStreakStats(
    currentStreak: current,
    longestStreak: current,
    recentHistory: const {},
    recentScheduled: const {},
  );

  testWidgets('a streak shows the palette flame, a zero streak the mute color',
      (tester) async {
    for (final p in SoftPalette.all) {
      await tester.pumpWidget(under(p, HabitStreakView(stats: stats(3))));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Icon>(find.byIcon(Icons.local_fire_department)).color,
        p.flame,
        reason: p.name,
      );
      await tester.pumpWidget(under(p, HabitStreakView(stats: stats(0))));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Icon>(find.byIcon(Icons.local_fire_department)).color,
        p.mute,
        reason: p.name,
      );
    }
  });

  testWidgets('the flame on a collection tile is the palette flame',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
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
    await tester.tap(find.byTooltip('New collection'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('createCollectionNameField')),
      'Drink Water',
    );
    await tester.tap(find.text('Habit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drink Water'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.fiber_manual_record));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    final icon = tester.widget<Icon>(find.byIcon(Icons.local_fire_department));
    expect(icon.color, SoftPalette.stream.flame);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
