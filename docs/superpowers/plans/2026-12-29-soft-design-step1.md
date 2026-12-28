# Soft design, step 1: theme, shared pieces and the Today screen

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the default purple Material look with the soft, journal-like look (palette, bundled fonts, soft boxes, leaves) and apply it to the Today screen, quick-add bar and navigation bar.

**Architecture:** A `SoftPalette` value type describes each page color. `softTheme(palette)` turns it into a `ThemeData` (colors, fonts, app bar, navigation bar) and stores the palette in a `SoftColors` theme extension. Shared widgets (`SoftBox`, `LeafDecoration`) read it. Screens swap plain sections for `SoftBox`. The color picker and the other palettes come in step 3; this step ships Stream (default), Sage and Dusk (dark).

**Tech Stack:** Flutter, `package:material_ui`, Riverpod, bundled TTF fonts (Fraunces, DM Sans; SIL OFL).

**Spec:** `docs/superpowers/specs/2026-12-29-soft-design-design.md`

## Global Constraints

- No network access at runtime: fonts are bundled assets, never `google_fonts` downloads.
- Fraunces 700 for headings and box titles; DM Sans for body; minimum text size 12 sp.
- Text contrast at least 4.5:1 for `ink` and `mute` on `bg` and on every box fill, and for `ink` on every pill fill.
- Hairline outline: 1 px, `line` at about 30 percent opacity. Boxes keep at least 22 dp horizontal and 14 dp vertical padding.
- Tap targets stay at least 48 dp (`test/tap_targets_test.dart` keeps passing).
- Leaves are decoration: excluded from accessibility, ignore pointers, never above text.
- No change to data, reminders, backups or behavior. `ThemeMode.system` stays: light uses the chosen palette (Stream), dark uses Dusk.
- Before each commit run `git restore analysis_options.yaml` (the Flutter tool edits it). Use `CI=true FLUTTER_SUPPRESS_ANALYTICS=true` for Flutter commands.
- Branch `claude/soft-design-step1` off master; do not open a PR unless asked.

## Review Focus

- Large text size (system font scale 2.0) on Today: every section wraps inside its box, no overflow error.
- Empty Today (no entries, none carried over): still shows "Nothing logged yet", centered, with no empty boxes.
- Swiping an entry inside a box: the swipe background is clipped to the box's rounded shape and the actions still fire.
- Wide window (Windows desktop, 1200 dp wide): the Today list is centered and no wider than 640 dp rather than stretching boxes across the screen.
- Screen reader: box titles are announced as headings; leaves are not announced.

---

### Task 1: Palettes and the contrast guarantee

**Files:**
- Create: `lib/ui/theme/soft_palette.dart`
- Test: `test/soft_palette_test.dart`

**Interfaces:**
- Produces: `class SoftPalette` (const constructor) with `String name`, `Brightness brightness`, `Color bg`, `List<Color> boxes` (length 4), `Color ink`, `Color mute`, `Color line`, `Color leaf`, `List<Color> pills` (length 3); statics `SoftPalette.stream`, `SoftPalette.sage`, `SoftPalette.dusk`, and `static const List<SoftPalette> all = [stream, sage, dusk]`. Top-level `double contrastRatio(Color a, Color b)` (WCAG, using `Color.computeLuminance`).

- [ ] **Step 1: Write the failing test** `test/soft_palette_test.dart`:
  - `every palette has four box fills and three pills`.
  - `ink and mute read at 4.5:1 on the page and on every box fill, for every palette` (loops `SoftPalette.all`, asserts `contrastRatio(p.ink, fill) >= 4.5` and the same for `p.mute`, for `p.bg` and each of `p.boxes`).
  - `ink reads at 4.5:1 on every pill fill`.
  - `Stream matches the agreed mockup`: `stream.bg == Color(0xFFF3F8F6)`, `boxes == [0xFFF8E1B8, 0xFFD2E5E2, 0xFFE3EEE9, 0xFFE8E0D3]`, `ink == 0xFF17403F`, `mute == 0xFF335F5D`, `line == 0xFF5E9A96`, `leaf == 0xFF2F6B4F`, `pills == [0xFFBFE0DC, 0xFFF3D9A8, 0xFFD9D2EE]`.
  - `Sage matches the agreed mockup`: `bg 0xFFF5F8F0`, `boxes [0xFFF3DDC4, 0xFFDCE8CF, 0xFFE9EFDF, 0xFFE9E3D6]`, `ink 0xFF2F3F1F`, `mute 0xFF4B6030`, `line 0xFF8DA56C`, `leaf 0xFF4B6B2A`, `pills [0xFFD5E4C0, 0xFFF1D9B4, 0xFFE3DAE8]`.
  - `Dusk is dark`: `brightness == Brightness.dark`, `bg == 0xFF262033`, `ink == 0xFFF1EAFB`, `line == 0xFFB7A7DC`.
- [ ] **Step 2: Run it** `flutter test test/soft_palette_test.dart`. Expected: FAIL (file does not exist).
- [ ] **Step 3: Implement** `soft_palette.dart` with the signatures above. Dusk's `boxes`, `mute`, `leaf` and `pills` are yours to choose: dark purple-grey fills a little lighter than `bg` (start from `0xFF322B42` for the first box), `mute` a soft lilac. Adjust any derived value until the contrast tests pass; never loosen the 4.5 threshold.
- [ ] **Step 4: Run it again.** Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/ui/theme/soft_palette.dart test/soft_palette_test.dart && git commit -m "Add soft palettes with a contrast test"`.

### Task 2: Bundled fonts and the soft theme

**Files:**
- Create: `lib/ui/theme/soft_theme.dart`, `assets/fonts/` (TTFs and `OFL-Fraunces.txt`, `OFL-DMSans.txt`)
- Modify: `pubspec.yaml` (fonts section), `lib/ui/app.dart`, `test/theme_test.dart`
- Test: `test/theme_test.dart`

**Interfaces:**
- Consumes: `SoftPalette` from Task 1.
- Produces: `class SoftColors extends ThemeExtension<SoftColors>` with `final SoftPalette palette` (and `copyWith`, `lerp`); `ThemeData softTheme(SoftPalette palette)`; `SoftPalette softOf(BuildContext context)` (reads the extension); constants `const headingFont = 'Fraunces'` and `const bodyFont = 'DMSans'`.

- [ ] **Step 1: Fonts.** Download the static TTFs of Fraunces (700) and DM Sans (400, 500, 700) from the families' official releases (the Google Fonts download zip's `static/` folder, or the `google/fonts` repository under `ofl/`), plus each family's OFL license text. Declare them in `pubspec.yaml` as families `Fraunces` and `DMSans` with the matching weights. If the sandbox cannot fetch them, stop and ask the user to place the files in `assets/fonts/`.
- [ ] **Step 2: Write the failing tests** in `test/theme_test.dart` (keep the existing system-theme test unchanged; it still holds):
  - `light theme is Stream, dark theme is Dusk`: `app.theme!.extension<SoftColors>()!.palette == SoftPalette.stream`; `app.darkTheme!...palette == SoftPalette.dusk`.
  - `the page color is the scaffold background`: `app.theme!.scaffoldBackgroundColor == SoftPalette.stream.bg`.
  - `headings are Fraunces and body text is DM Sans`: `textTheme.titleLarge!.fontFamily == 'Fraunces'` and `bodyMedium!.fontFamily == 'DMSans'`.
  - `the app bar is flat and the same color as the page`: `appBarTheme.elevation == 0`, `appBarTheme.backgroundColor == stream.bg`.
- [ ] **Step 3: Run them.** Expected: FAIL.
- [ ] **Step 4: Implement `softTheme`** in `soft_theme.dart`: an explicit `ColorScheme` (primary `ink`, onPrimary `bg`, secondary `line`, surface `bg`, onSurface `ink`, onSurfaceVariant `mute`, outline `line`, primaryContainer `boxes[0]`, surfaceContainerLow/High/Highest from `boxes`, a readable error red for the brightness); `textTheme` with `display*`, `headline*` and `titleLarge` in Fraunces 700 and all else DM Sans; `AppBarTheme` flat, transparent surface tint, centered title; `NavigationBarThemeData` with `backgroundColor: boxes[2]`, `indicatorColor: boxes[0]`, `indicatorShape: StadiumBorder()`; `scaffoldBackgroundColor: bg`; `extensions: [SoftColors(palette)]`. Update `lib/ui/app.dart` so `theme: softTheme(SoftPalette.stream)` and `darkTheme: softTheme(SoftPalette.dusk)`, still `ThemeMode.system`.
- [ ] **Step 5: Run `flutter test test/theme_test.dart`, then the whole suite.** Expected: PASS (other screens now use the new colors; if an existing test depended on purple, fix the test, not the theme).
- [ ] **Step 6: Commit** the fonts, theme, app and tests: `git add assets pubspec.yaml lib/ui test && git commit -m "Add the soft theme and bundle its fonts"`.

### Task 3: SoftBox and LeafDecoration

**Files:**
- Create: `lib/ui/theme/soft_box.dart`, `lib/ui/theme/leaf_decoration.dart`
- Test: `test/soft_box_test.dart`

**Interfaces:**
- Consumes: `softOf(context)`, `headingFont` from Task 2.
- Produces: `const List<BorderRadius> softShapes` (four, below); `class SoftBox extends StatelessWidget` with `const SoftBox({super.key, required int index, String? title, Widget? action, required Widget child})`; `class LeafDecoration extends StatelessWidget` with `const LeafDecoration({super.key, double size = 40, double angleDegrees = 20})`.
- Shapes, corner order top-left, top-right, bottom-right, bottom-left, as `Radius.elliptical(horizontal, vertical)`: 0: h `34,52,40,58` v `44,38,56,40`; 1: h `54,36,56,38` v `40,52,38,50`; 2: h `40,58,36,52` v `52,40,54,36`; 3: h `56,40,52,36` v `38,54,40,52`.

- [ ] **Step 1: Write the failing tests** in `test/soft_box_test.dart`, pumping under `MaterialApp(theme: softTheme(SoftPalette.stream))`:
  - `fills with the box color for its index, wrapping after four`: index 0 uses `boxes[0]`, index 4 uses `boxes[0]`, index 1 uses `boxes[1]` (read the `Material` color found under the `SoftBox`).
  - `its outline is a one-pixel hairline in the line color at 30 percent`: border side `width == 1` and `color.a` about `0.3` of `line`'s alpha.
  - `each index has its own shape`: the four `softShapes` are all different, and `SoftBox(index: 1)` uses `softShapes[1]`.
  - `the title is shown uppercase, underlined, and announced as a heading` (find `Text('TASKS')`, check `decoration == TextDecoration.underline`, and `tester.getSemantics(...)` has `isHeader`).
  - `no title means no title row`, and `an action is shown beside the title`.
  - `its padding keeps text at least 22 dp from the left edge`: a child `SizedBox` laid out inside has `getTopLeft.dx - boxTopLeft.dx >= 22` when the child is plain content.
  - `the leaf is not in the semantics tree and ignores taps`: tap through the leaf position onto a button underneath and assert the button's callback ran; `find.byType(LeafDecoration)` has no semantics node.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement `SoftBox`** as a `Material` with `color`, `clipBehavior: Clip.antiAlias` and a `ShapeBorder` made from `softShapes[index % 4]` and the hairline side, containing a column: an optional title row (padding left 22, top 14) then the child; title text uses `headingFont` 700, size 14, letter spacing about 2, uppercase, underlined with offset 4 and thickness 1.5, color `ink`, wrapped in `Semantics(header: true)`.
- [ ] **Step 4: Implement `LeafDecoration`** as `ExcludeSemantics(child: IgnorePointer(child: Transform.rotate(... CustomPaint)))` painting a leaf (one curved filled path in `palette.leaf` plus a vein line in `palette.bg`) in a `size` square.
- [ ] **Step 5: Run `flutter test test/soft_box_test.dart`.** Expected: PASS.
- [ ] **Step 6: Commit** `git add lib/ui/theme test/soft_box_test.dart && git commit -m "Add the soft box and leaf decoration"`.

### Task 4: The Today screen in soft boxes

**Files:**
- Modify: `lib/ui/rapid_log/rapid_log_screen.dart`, `lib/ui/rapid_log/widgets/entry_tile.dart`
- Test: `test/today_soft_test.dart` (new), plus the existing Today tests must still pass

**Interfaces:**
- Consumes: `SoftBox`, `LeafDecoration`, `softOf` from Tasks 2 and 3.
- Produces: keys `Key('todaySection_carried')`, `Key('todaySection_scheduled')`, `Key('todaySection_anytime')` on the three section boxes.

- [ ] **Step 1: Write the failing tests** in `test/today_soft_test.dart`, building the app as `test/today_ergonomics_test.dart` does:
  - `carried-over tasks, scheduled entries and anytime entries each sit in their own soft box` (create one of each; the three keys are found; their fills differ).
  - `a lone section has no title and the day's title stays in the app bar` (only anytime entries: no `Text('ANYTIME')`/`'TODAY'` box title, same rule as today).
  - `Move all to today still moves every carried-over task` (reuse the existing behavior check).
  - **Review Focus:** `at text scale 2.0 nothing overflows` (wrap the app in `MediaQuery(textScaler: TextScaler.linear(2.0))`, long entry titles, assert `tester.takeException == null`); `empty Today shows 'Nothing logged yet' and no boxes` (`find.byType(SoftBox)` is empty); `swiping an entry inside a box marks it done and its swipe background is clipped to the box` (drag right, assert entry done; assert the `SoftBox`'s `Material.clipBehavior == Clip.antiAlias`); `on a 1200 dp wide window the list is centered and at most 640 dp wide` (`tester.view.physicalSize` set, `tester.getSize(find.byKey(todaySection_anytime)).width <= 640`); `box titles are headings` (semantics `isHeader` for 'UNFINISHED FROM EARLIER').
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Restyle `_buildList`.** Wrap the content in `Center` with a `ConstrainedBox(maxWidth: 640)` and horizontal padding 20; each present section becomes a `SoftBox` (indices 0, 1, 2 for carried, scheduled, anytime) with the section's current title (only when more than one section, as now) and the carried box's "Move all to today" button as `action`; 12 dp between boxes; the entry tiles go inside unchanged. Replace `_SectionHeader` (no longer used). Put a `LeafDecoration(size: 32)` in the 32 dp top margin of the scrolling content at the right, and a second `LeafDecoration` positioned at the right edge (`right: -14`) behind the scroll view in a `Stack` so it only shows in the margin. Keep every key, callback and the `_scrollToJustAdded` behavior as they are.
- [ ] **Step 4: Entry tile.** Make the `ListTile` background transparent explicitly, keep the 48 dp bullet, and change the swipe background colors to `softOf(context).boxes[1]` (done) and `boxes[3]` (drop) so they sit well inside the box.
- [ ] **Step 5: Run the new tests, then `test/today_ergonomics_test.dart`, `test/day_view_test.dart`, `test/tap_targets_test.dart` and the full suite.** Expected: PASS. Fix code, not tests, unless a test pinned the old section header widget.
- [ ] **Step 6: Commit** `git add lib/ui/rapid_log test/today_soft_test.dart && git commit -m "Show Today in soft boxes"`.

### Task 5: Quick-add bar, navigation bar, and the wrap-up

**Files:**
- Modify: `lib/ui/common/quick_add_bar.dart`, `README.md`
- Test: `test/quick_add_soft_test.dart` (new)

**Interfaces:**
- Consumes: `softOf`, `softShapes` from Tasks 2 and 3. Task 2's `NavigationBarThemeData` already styles the bottom bar.

- [ ] **Step 1: Write the failing tests** in `test/quick_add_soft_test.dart`: `the quick-add bar is a flat soft container (no elevation) filled with box 2` (find the bar's `Material`, `elevation == 0`, `color == palette.boxes[2]`); `typing and adding still works` (enter text in `Key('quickAddField_null')`, tap the add button, the entry appears); `the add and type buttons are at least 48 dp`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Restyle** the `Material(elevation: 8)` in `QuickAddBar.build` to elevation 0, `color: softOf(context).boxes[2]`, a stadium-like shape with small elliptical corners (use `softShapes[2]`), horizontal margin 20 and bottom margin 8, keeping the controller, focus, keys, preview chip and `SafeArea`.
- [ ] **Step 4: Run** the new test, then `flutter analyze` and the full `flutter test`. Expected: no analyzer issues, all tests pass.
- [ ] **Step 5: README.** Add a short "Look and feel" paragraph (the palette recipe, bundled fonts, that colors come from `lib/ui/theme/`) under "How it is built". Credit the fonts and their licenses there.
- [ ] **Step 6: Visual check.** Run the app on Windows (`flutter run -d windows`, see `.claude/skills/run-seseragi`) or Android and compare Today against mockup F (hairline lighter than the mockup). Note anything off in the PR description rather than guessing.
- [ ] **Step 7: Commit** `git add lib README.md test && git commit -m "Soften the quick-add bar and document the look"`.

---

Later steps (own plans): step 2 other screens, step 3 color picker with Stream, Sage, Cream, Rose, Lavender and Dusk, step 4 app icon.
