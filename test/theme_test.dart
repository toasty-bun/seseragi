import 'package:seseragi/data/database.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/ui/app.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';
import 'package:seseragi/ui/theme/soft_theme.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_notification_service.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  // See test/widget_test.dart for why this is needed.
  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('app follows the system theme with a real dark variant',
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

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.themeMode, ThemeMode.system);
    expect(app.theme?.colorScheme.brightness, Brightness.light);
    expect(app.darkTheme?.colorScheme.brightness, Brightness.dark);

    await disposeApp(tester);
  });

  group('the soft theme', () {
    test('the page color is the scaffold background', () {
      final theme = softTheme(SoftPalette.stream);
      expect(theme.scaffoldBackgroundColor, SoftPalette.stream.bg);
      expect(theme.brightness, Brightness.light);
      expect(softTheme(SoftPalette.dusk).brightness, Brightness.dark);
    });

    test('headings are Fraunces and body text is DM Sans', () {
      final text = softTheme(SoftPalette.stream).textTheme;
      expect(text.titleLarge!.fontFamily, headingFont);
      expect(text.headlineSmall!.fontFamily, headingFont);
      expect(text.bodyMedium!.fontFamily, bodyFont);
      expect(text.labelLarge!.fontFamily, bodyFont);
      expect(headingFont, 'Fraunces');
      expect(bodyFont, 'DMSans');
    });

    test('the app bar is flat and the same color as the page', () {
      final bar = softTheme(SoftPalette.stream).appBarTheme;
      expect(bar.elevation, 0);
      expect(bar.backgroundColor, SoftPalette.stream.bg);
    });

    test('the navigation bar uses box colors and a stadium indicator', () {
      final nav = softTheme(SoftPalette.stream).navigationBarTheme;
      expect(nav.backgroundColor, SoftPalette.stream.boxes[2]);
      expect(nav.indicatorColor, SoftPalette.stream.boxes[0]);
      expect(nav.indicatorShape, isA<StadiumBorder>());
    });

    test('the palette travels with the theme', () {
      final theme = softTheme(SoftPalette.sage);
      expect(theme.extension<SoftColors>()!.palette, SoftPalette.sage);
    });
  });

  testWidgets('the app is Stream by day and Dusk by night', (tester) async {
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

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.extension<SoftColors>()!.palette, SoftPalette.stream);
    expect(app.darkTheme!.extension<SoftColors>()!.palette, SoftPalette.dusk);

    await disposeApp(tester);
  });

  test('sheets and dialogs use a soft box fill with the hairline', () {
    final theme = softTheme(SoftPalette.stream);
    expect(theme.bottomSheetTheme.backgroundColor, SoftPalette.stream.boxes[2]);
    expect(theme.bottomSheetTheme.elevation, 0);
    expect(theme.dialogTheme.backgroundColor, SoftPalette.stream.boxes[2]);
    expect(theme.dialogTheme.elevation, 0);
  });

  test('the add button is a soft pill in box 0', () {
    final fab = softTheme(SoftPalette.stream).floatingActionButtonTheme;
    expect(fab.backgroundColor, SoftPalette.stream.boxes[0]);
    expect(fab.foregroundColor, SoftPalette.stream.ink);
    expect(fab.elevation, 0);
    expect(fab.shape, isA<StadiumBorder>());
  });

  test('dividers are the hairline', () {
    final divider = softTheme(SoftPalette.stream).dividerTheme;
    expect(divider.thickness, 1);
    expect(divider.color!.a, closeTo(0.3, 0.01));
  });
}
