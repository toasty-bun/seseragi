import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/data/database.dart';
import 'package:seseragi/providers/database_provider.dart';
import 'package:seseragi/providers/dictation_providers.dart';
import 'package:seseragi/providers/notification_providers.dart';
import 'package:seseragi/services/dictation_service.dart';
import 'package:seseragi/ui/app.dart';

import 'fakes/fake_notification_service.dart';

/// A dictation service the test speaks into.
class _FakeDictation implements DictationService {
  _FakeDictation({this.isSupported = true});

  @override
  final bool isSupported;

  ValueChanged<String>? onText;
  VoidCallback? onDone;
  ValueChanged<String>? onError;
  int stops = 0;

  @override
  Future<void> start({
    required ValueChanged<String> onText,
    required VoidCallback onDone,
    required ValueChanged<String> onError,
  }) async {
    this.onText = onText;
    this.onDone = onDone;
    this.onError = onError;
  }

  @override
  Future<void> stop() async {
    stops++;
    onDone?.call();
  }
}

void main() {
  late AppDatabase db;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));

  tearDown(
    () => db.close().timeout(const Duration(seconds: 2), onTimeout: () {}),
  );

  Future<void> pumpApp(WidgetTester tester, DictationService dictation) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          notificationServiceProvider.overrideWithValue(
            FakeNotificationService(),
          ),
          dictationServiceProvider.overrideWithValue(dictation),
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

  final mic = find.byKey(const Key('quickAddDictate'));

  testWidgets('there is no microphone where dictation is not on-device', (
    tester,
  ) async {
    await pumpApp(tester, _FakeDictation(isSupported: false));
    expect(mic, findsNothing);
    await disposeApp(tester);
  });

  testWidgets('spoken words fill the field, are refined, and are read for a '
      'day and time like typed ones', (tester) async {
    final dictation = _FakeDictation();
    await pumpApp(tester, dictation);

    await tester.tap(mic);
    await tester.pump();
    expect(find.byIcon(Icons.stop), findsOneWidget);

    dictation.onText!('call');
    await tester.pump();
    dictation.onText!('call mum tomorrow at 3 pm');
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(TextField, 'call mum tomorrow at 3 pm'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('quickAddPreview')), findsOneWidget);
    expect(find.textContaining('Tomorrow'), findsWidgets);

    // Nothing is saved until it is added.
    expect(await db.select(db.entries).get(), isEmpty);

    await tester.tap(mic);
    await tester.pumpAndSettle();
    expect(dictation.stops, 1);
    expect(find.byIcon(Icons.mic_none), findsOneWidget);

    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    final entries = await db.select(db.entries).get();
    expect(entries.single.content, 'call mum');
    expect(entries.single.timestamp?.hour, 15);
    await disposeApp(tester);
  });

  testWidgets('dictating after typing adds to what is there', (tester) async {
    final dictation = _FakeDictation();
    await pumpApp(tester, dictation);

    await tester.enterText(find.byType(TextField), 'buy milk');
    await tester.tap(mic);
    await tester.pump();
    dictation.onText!('and eggs');
    await tester.pump();
    dictation.onText!('and eggs and bread');
    await tester.pump();

    expect(
      find.widgetWithText(TextField, 'buy milk and eggs and bread'),
      findsOneWidget,
    );
    await disposeApp(tester);
  });

  testWidgets('a failure says what to do and leaves the field alone', (
    tester,
  ) async {
    final dictation = _FakeDictation();
    await pumpApp(tester, dictation);

    await tester.enterText(find.byType(TextField), 'keep me');
    await tester.tap(mic);
    await tester.pump();
    dictation.onError!(dictationUnavailableMessage);
    await tester.pump();

    expect(find.text(dictationUnavailableMessage), findsOneWidget);
    expect(find.widgetWithText(TextField, 'keep me'), findsOneWidget);
    expect(find.byIcon(Icons.mic_none), findsOneWidget);
    await disposeApp(tester);
  });

  test('the real service only runs on Android and iOS, never the browser', () {
    final service = SpeechDictationService();
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        service.isSupported,
        platform == TargetPlatform.android || platform == TargetPlatform.iOS,
        reason: '$platform',
      );
    }
    debugDefaultTargetPlatformOverride = null;
  });
}
