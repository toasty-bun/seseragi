import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seseragi/ui/theme/doodle_decoration.dart';
import 'package:seseragi/ui/theme/leaf_decoration.dart';
import 'package:seseragi/ui/theme/soft_box.dart';
import 'package:seseragi/ui/theme/soft_content.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';
import 'package:seseragi/ui/theme/soft_theme.dart';

Widget host(Widget child) => MaterialApp(
  theme: softTheme(SoftPalette.stream),
  home: Scaffold(body: Center(child: SizedBox(width: 320, child: child))),
);

Material boxMaterial(WidgetTester tester) => tester.widget<Material>(
  find
      .descendant(of: find.byType(SoftBox), matching: find.byType(Material))
      .first,
);

void main() {
  const palette = SoftPalette.stream;

  testWidgets('fills with the box color for its index, wrapping after four', (
    tester,
  ) async {
    for (final (index, expected) in [
      (0, palette.boxes[0]),
      (1, palette.boxes[1]),
      (3, palette.boxes[3]),
      (4, palette.boxes[0]),
    ]) {
      await tester.pumpWidget(
        host(SoftBox(index: index, child: const Text('x'))),
      );
      expect(boxMaterial(tester).color, expected, reason: 'index $index');
    }
  });

  testWidgets('its outline is a one-pixel hairline in the line color at 30%', (
    tester,
  ) async {
    await tester.pumpWidget(host(const SoftBox(index: 0, child: Text('x'))));
    final shape = boxMaterial(tester).shape! as RoundedRectangleBorder;
    expect(shape.side.width, 1);
    expect(shape.side.color.a, closeTo(0.3, 0.01));
    expect(shape.side.color.toARGB32() & 0x00FFFFFF,
        palette.line.toARGB32() & 0x00FFFFFF);
  });

  testWidgets('each index has its own shape', (tester) async {
    expect(softShapes, hasLength(4));
    expect(softShapes.toSet(), hasLength(4));
    for (final i in [0, 1, 2, 3, 5]) {
      await tester.pumpWidget(host(SoftBox(index: i, child: const Text('x'))));
      final shape = boxMaterial(tester).shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, softShapes[i % 4], reason: 'index $i');
    }
  });

  testWidgets('the title is uppercase, underlined and a heading', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      host(const SoftBox(index: 0, title: 'Tasks', child: Text('x'))),
    );
    final title = tester.widget<Text>(find.text('TASKS'));
    expect(title.style!.decoration, TextDecoration.underline);
    expect(title.style!.fontFamily, headingFont);
    expect(
      tester
          .getSemantics(find.text('TASKS'))
          .getSemanticsData()
          .flagsCollection
          .isHeader,
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('no title means no title row, and an action sits beside it', (
    tester,
  ) async {
    await tester.pumpWidget(host(const SoftBox(index: 0, child: Text('x'))));
    expect(find.byType(Semantics).evaluate().any((e) =>
        (e.widget as Semantics).properties.header == true), isFalse);

    await tester.pumpWidget(
      host(
        SoftBox(
          index: 0,
          title: 'Carried',
          action: TextButton(onPressed: () {}, child: const Text('Move all')),
          child: const Text('x'),
        ),
      ),
    );
    expect(find.text('Move all'), findsOneWidget);
    expect(find.text('CARRIED'), findsOneWidget);
  });

  testWidgets('keeps content at least 22 dp from the left edge', (
    tester,
  ) async {
    const key = Key('inner');
    await tester.pumpWidget(
      host(
        const SoftBox(
          index: 0,
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(key: key, width: 10, height: 10),
          ),
        ),
      ),
    );
    final boxLeft = tester.getTopLeft(find.byType(SoftBox)).dx;
    expect(tester.getTopLeft(find.byKey(key)).dx - boxLeft, greaterThanOrEqualTo(22));
  });

  testWidgets('the leaf is hidden from accessibility and lets taps through', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      host(
        Stack(
          alignment: Alignment.center,
          children: [
            TextButton(onPressed: () => tapped++, child: const Text('Under')),
            const LeafDecoration(size: 200),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Under'));
    expect(tapped, 1);
    expect(
      find.descendant(
        of: find.byType(LeafDecoration),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
  });

  testWidgets('every doodle paints, ignores touches and is hidden from readers',
      (tester) async {
    for (final doodle in Doodle.values) {
      var tapped = 0;
      await tester.pumpWidget(
        host(
          Stack(
            alignment: Alignment.center,
            children: [
              TextButton(
                onPressed: () => tapped++,
                child: const Text('Under'),
              ),
              DoodleDecoration(doodle, size: 200),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Under'));
      expect(tapped, 1, reason: '$doodle');
      expect(
        find.descendant(
          of: find.byType(DoodleDecoration),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
        reason: '$doodle',
      );
      expect(tester.takeException(), isNull, reason: '$doodle');
    }
  });

  testWidgets('SoftContent limits its child to 640 dp and centers it',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: softTheme(SoftPalette.stream),
        home: const SoftContent(child: SizedBox.expand(key: Key('c'))),
      ),
    );
    final rect = tester.getRect(find.byKey(const Key('c')));
    expect(rect.width, 600); // 640 minus 20 dp each side
    expect(rect.center.dx, 600);
  });

  testWidgets('SoftContent leaves 20 dp at each side on a phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: softTheme(SoftPalette.stream),
        home: const SoftContent(child: SizedBox.expand(key: Key('c'))),
      ),
    );
    final rect = tester.getRect(find.byKey(const Key('c')));
    expect(rect.left, 20);
    expect(rect.right, 340);
  });

  testWidgets('an emphasized box has a 2 dp ink outline in its own shape', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const SoftBox(index: 2, emphasized: true, child: Text('x'))),
    );
    final shape = boxMaterial(tester).shape! as RoundedRectangleBorder;
    expect(shape.side.width, 2);
    expect(shape.side.color, palette.ink);
    expect(shape.borderRadius, softShapes[2]);
  });

  testWidgets('onTap makes the whole box tappable', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        SoftBox(
          index: 0,
          title: 'Day',
          onTap: () => taps++,
          child: const Text('x'),
        ),
      ),
    );
    await tester.tap(find.text('DAY'));
    await tester.tap(find.text('x'));
    expect(taps, 2);
  });
}
