import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seseragi/ui/collections/widgets/collection_palette.dart';
import 'package:seseragi/ui/theme/soft_palette.dart';

void main() {
  test('every palette has four box fills and three pills', () {
    for (final p in SoftPalette.all) {
      expect(p.boxes, hasLength(4), reason: p.name);
      expect(p.pills, hasLength(3), reason: p.name);
    }
  });

  test('ink and mute read at 4.5:1 on the page and on every box fill', () {
    for (final p in SoftPalette.all) {
      for (final fill in [p.bg, ...p.boxes]) {
        expect(contrastRatio(p.ink, fill), greaterThanOrEqualTo(4.5),
            reason: '${p.name} ink on $fill');
        expect(contrastRatio(p.mute, fill), greaterThanOrEqualTo(4.5),
            reason: '${p.name} mute on $fill');
      }
    }
  });

  test('ink reads at 4.5:1 on every pill fill', () {
    for (final p in SoftPalette.all) {
      for (final fill in p.pills) {
        expect(contrastRatio(p.ink, fill), greaterThanOrEqualTo(4.5),
            reason: '${p.name} ink on pill $fill');
      }
    }
  });

  test('every palette has a bubble color for each name, and ink reads on it', () {
    for (final p in SoftPalette.all) {
      expect(p.bubbles, hasLength(SoftPalette.bubbleNames.length),
          reason: p.name);
      for (final fill in p.bubbles) {
        expect(contrastRatio(p.ink, fill), greaterThanOrEqualTo(4.5),
            reason: '${p.name} ink on bubble $fill');
      }
    }
  });

  test('an unknown or missing bubble color position means no color', () {
    const p = SoftPalette.stream;
    expect(p.bubbleAt(null), isNull);
    expect(p.bubbleAt(-1), isNull);
    expect(p.bubbleAt(99), isNull);
    expect(p.bubbleAt(0), p.bubbles[0]);
  });

  test('Stream matches the agreed mockup', () {
    const p = SoftPalette.stream;
    expect(p.bg, const Color(0xFFF3F8F6));
    expect(p.boxes, const [
      Color(0xFFF8E1B8),
      Color(0xFFD2E5E2),
      Color(0xFFE3EEE9),
      Color(0xFFE8E0D3),
    ]);
    expect(p.ink, const Color(0xFF17403F));
    expect(p.mute, const Color(0xFF335F5D));
    expect(p.line, const Color(0xFF5E9A96));
    expect(p.leaf, const Color(0xFF2F6B4F));
    expect(p.pills, const [
      Color(0xFFBFE0DC),
      Color(0xFFF3D9A8),
      Color(0xFFD9D2EE),
    ]);
  });

  test('Sage matches the agreed mockup', () {
    const p = SoftPalette.sage;
    expect(p.bg, const Color(0xFFF5F8F0));
    expect(p.boxes, const [
      Color(0xFFF3DDC4),
      Color(0xFFDCE8CF),
      Color(0xFFE9EFDF),
      Color(0xFFE9E3D6),
    ]);
    expect(p.ink, const Color(0xFF2F3F1F));
    expect(p.mute, const Color(0xFF4B6030));
    expect(p.line, const Color(0xFF8DA56C));
    expect(p.leaf, const Color(0xFF4B6B2A));
    expect(p.pills, const [
      Color(0xFFD5E4C0),
      Color(0xFFF1D9B4),
      Color(0xFFE3DAE8),
    ]);
  });

  test('Dusk is dark', () {
    const p = SoftPalette.dusk;
    expect(p.brightness, Brightness.dark);
    expect(p.bg, const Color(0xFF262033));
    expect(p.ink, const Color(0xFFF1EAFB));
    expect(p.line, const Color(0xFFB7A7DC));
  });

  test('the flame reads at 3:1 on the page and on every box fill', () {
    for (final p in SoftPalette.all) {
      for (final fill in [p.bg, ...p.boxes]) {
        expect(contrastRatio(p.flame, fill), greaterThanOrEqualTo(3),
            reason: '${p.name} flame on $fill');
      }
    }
  });

  test('readableOn picks white on the deep red and ink on the yellow', () {
    const stream = SoftPalette.stream;
    expect(readableOn(const Color(0xFFE53935), stream), const Color(0xFFFFFFFF));
    expect(readableOn(const Color(0xFFFDD835), stream), stream.ink);
  });

  test('readableOn reaches 3:1 on every collection color', () {
    for (final p in SoftPalette.all) {
      for (final color in collectionPalette) {
        expect(contrastRatio(readableOn(color, p), color),
            greaterThanOrEqualTo(3),
            reason: '${p.name} on $color');
      }
    }
  });
}
