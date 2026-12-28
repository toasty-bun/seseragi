# Soft design, step 2: Timeline, Week and Collections

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Apply the soft look to the Timeline, Week and Collections screens (list, detail, create and edit sheets), reusing step 1's theme, `SoftBox` and `LeafDecoration`, and fix the three colors step 1 left unthemed: the orange flame in the habit streak and in the collection tiles, and the white check in the collection color picker.

**Architecture:** Step 1's `softTheme`, `SoftPalette`, `SoftBox` and `LeafDecoration` stay as they are. This step adds one palette value (`flame`), one contrast helper (`readableOn`), a few more theme parts (sheets, dialogs, chips, FAB, dividers, fields) and a small `SoftContent` wrapper that keeps lists at most 640 dp wide. Each screen then swaps its plain rows for `SoftBox` sections. All keys, callbacks and behavior stay.

**Tech Stack:** Flutter, `package:material_ui`, Riverpod.

**Spec:** `docs/superpowers/specs/2026-12-29-soft-design-design.md` (step 2 of Delivery; the "collection colors on soft boxes" item in "Left to the builder"). Builds on `docs/superpowers/plans/2026-12-29-soft-design-step1.md`.

**Base:** Step 1 is not on master yet (PR 6, branch `claude/soft-design-step1`). Branch step 2 off it, and rebase onto master once PR 6 merges.

## Global Constraints

- All of step 1's constraints still apply: bundled fonts only, Fraunces 700 headings and DM Sans body, minimum 12 sp for secondary text, hairline outline of 1 px at `line` about 30 percent, boxes keep at least 22 dp horizontal and 14 dp vertical padding, leaves are decoration (no semantics, no pointer events, never above text).
- Text contrast at least 4.5:1 for `ink` and `mute` on `bg` and every box fill. Icons and swatch outlines that carry meaning at least 3:1 on the surface they sit on.
- Tap targets stay at least 48 dp (`test/tap_targets_test.dart` keeps passing).
- No change to data, reminders, backup or behavior. Every existing widget key stays (`unscheduledPanel`, `unscheduledTask_<id>`, `scheduleTask_<id>`, `timelineNowLine`, `weekDay_<y>-<m>-<d>`, `weekAdd_<y>-<m>-<d>`, `weekAddField`, `habitDay_<iso>`, `paletteColor_<argb>`).
- Collection colors keep the eight stored values in `collectionPalette` (they are saved in the database); only how they are drawn changes.
- The Dusk palette must keep working: every new test that reads colors runs against `SoftPalette.all`.
- Before each commit run `git restore analysis_options.yaml`. Use `CI=true FLUTTER_SUPPRESS_ANALYTICS=true` for Flutter commands. Do not push or open a PR without asking.

## Review Focus

- Text scale 2.0 on Week (a day with five entries) and on a Collections tile with a long name and a streak: wraps inside its box, no overflow error.
- A pale collection color (the yellow `0xFFFDD835`) on a soft box fill: the dot and the picker swatch stay visible through an `ink` outline.
- Timeline note blocks: today they take `tertiaryContainer`, which falls back to `line` in the step 1 scheme, and `ink` on `line` is 3.55:1 for Stream, below 4.5:1. Text on every block type must read at 4.5:1 in every palette.
- Wide window (1200 dp): Week and Collections lists are centered and at most 640 dp wide; the Timeline grid keeps its full width.
- Empty states ("No collections yet", "Nothing planned", "No entries yet") and a habit with a streak of zero: still readable, no empty boxes, flame shown muted.

---

### Task 1: Flame color and readable-on helper

**Files:**
- Modify: `lib/ui/theme/soft_palette.dart`, `lib/ui/theme/soft_theme.dart`
- Test: `test/soft_palette_test.dart`

**Interfaces:**
- Produces: `SoftPalette.flame` (`final Color flame`, required in the constructor) set for Stream `0xFFB4530A`, Sage `0xFF9A4A10`, Dusk `0xFFFFB067`; top-level `Color readableOn(Color fill, SoftPalette p)` returning white (`0xFFFFFFFF`) or `p.ink`, whichever has the higher `contrastRatio` against `fill`.

- [ ] **Step 1: Write the failing tests** in `test/soft_palette_test.dart`:
  - `the flame reads at 3:1 on the page and on every box fill, for every palette`.
  - `readableOn picks white on the deep red and ink on the yellow`: with `SoftPalette.stream`, `readableOn(Color(0xFFE53935), stream) == Colors.white` and `readableOn(Color(0xFFFDD835), stream) == stream.ink`.
  - `readableOn reaches 3:1 on every collection color, for every palette` (loops `collectionPalette` and `SoftPalette.all`).
- [ ] **Step 2: Run** `flutter test test/soft_palette_test.dart`. Expected: FAIL.
- [ ] **Step 3: Implement** `flame` and `readableOn` in `soft_palette.dart`. If the 3:1 test fails for a value above, darken (light palettes) or lighten (Dusk) it until it passes; never lower the threshold.
- [ ] **Step 4: Run again.** Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/ui/theme test/soft_palette_test.dart && git commit -m "Add a flame color and a readable-on helper to the palettes"`.

### Task 2: Shared theme parts and SoftContent

**Files:**
- Create: `lib/ui/theme/soft_content.dart`
- Modify: `lib/ui/theme/soft_theme.dart`, `lib/ui/rapid_log/rapid_log_screen.dart` (use `SoftContent` in place of its inline center and 640 dp constraint)
- Test: `test/theme_test.dart`, `test/soft_box_test.dart`

**Interfaces:**
- Produces: `class SoftContent extends StatelessWidget` with `const SoftContent({super.key, required Widget child, double maxWidth = 640})`, which centers `child`, limits it to `maxWidth` and pads it 20 dp left and right. In `softTheme`: `bottomSheetTheme`, `dialogTheme`, `floatingActionButtonTheme`, `chipTheme`, `dividerTheme`, `inputDecorationTheme`, `segmentedButtonTheme` as listed in Step 3.

- [ ] **Step 1: Write the failing tests.** In `test/theme_test.dart`: `sheets and dialogs use a soft box fill and the soft corner shapes` (`bottomSheetTheme.backgroundColor == stream.boxes[2]`, `dialogTheme.backgroundColor == stream.boxes[2]`, `bottomSheetTheme.shape` is a `RoundedRectangleBorder` whose `borderRadius == softShapes[2]`-style top corners, `bottomSheetTheme.elevation == 0`); `the add button is a soft pill in box 0` (`floatingActionButtonTheme.backgroundColor == boxes[0]`, `foregroundColor == ink`, `elevation == 0`); `dividers are the hairline` (`dividerTheme.color == line` at alpha about 0.3, `thickness == 1`). In `test/soft_box_test.dart`: `SoftContent limits its child to 640 dp and centers it on a 1200 dp window`, and `on a 360 dp window it leaves 20 dp on each side`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement.** `SoftContent` in `soft_content.dart`. Extend `softTheme`: bottom sheet and dialog `backgroundColor: boxes[2]`, `surfaceTintColor: transparent`, elevation 0, soft shapes with 24 dp top corners for sheets; FAB with `StadiumBorder` shape; `chipTheme` filled `boxes[3]`, label `ink`, side the hairline; `dividerTheme` hairline; `inputDecorationTheme` filled with `boxes[1]`, outline border with soft 16 dp corners in `line`; `segmentedButtonTheme` selected `boxes[0]`. In `rapid_log_screen.dart` replace the inline `Center` and `ConstrainedBox(maxWidth: 640)` with `SoftContent` and keep its tests green.
- [ ] **Step 4: Run** `flutter test test/theme_test.dart test/soft_box_test.dart test/today_soft_test.dart test/today_ergonomics_test.dart`. Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/ui test && git commit -m "Soften sheets, dialogs, buttons and dividers, and share the width limit"`.

### Task 3: Collection colors, flame and the picker check (left over from step 1)

**Files:**
- Modify: `lib/ui/collections/widgets/collection_palette.dart`, `lib/ui/collections/widgets/collection_tile.dart`, `lib/ui/collections/widgets/habit_streak_view.dart`
- Create: `lib/ui/collections/widgets/collection_dot.dart`
- Test: `test/collection_soft_test.dart` (new)

**Interfaces:**
- Consumes: `softOf`, `SoftPalette.flame`, `readableOn` from Tasks 1 and 2 of this plan and step 1.
- Produces: `class CollectionDot extends StatelessWidget` with `const CollectionDot({super.key, required Color color, double radius = 16, bool selected = false})`: a circle in `color` with a 1.5 dp `ink` outline and, when `selected`, a check icon colored `readableOn(color, palette)`. Both the tile (radius 16, never selected) and the picker use it.

- [ ] **Step 1: Write the failing tests** in `test/collection_soft_test.dart`:
  - `the picker check is readable on every collection color` (pump `CollectionColorPicker` once per color selected, in each of `SoftPalette.all`; the `Icon(Icons.check)` color equals `readableOn(color, palette)`; none is `Colors.white` on the yellow).
  - `the dot has an ink outline` (the `CollectionDot` decoration border color is `palette.ink`, width 1.5).
  - `a streak shows the palette flame, not orange` (`HabitStreakView` with `currentStreak: 3`: the flame `Icon.color == palette.flame`; with 0: `== palette.mute`); same for the flame in `CollectionTile` (find `Icons.local_fire_department`, `color == palette.flame`).
- [ ] **Step 2: Run it.** Expected: FAIL.
- [ ] **Step 3: Implement `CollectionDot`**, use it in `CollectionTile` (leading) and `CollectionColorPicker` (inside the existing 48 dp target, `selected` from the existing comparison; keep the `Semantics` and key). Replace both `Colors.orange` uses with `softOf(context).flame` and the zero-streak color with `palette.mute`. In `HabitStreakView` the filled history square uses `palette.line` (not `primary`), today's outline `palette.ink`, so the grid reads on a box.
- [ ] **Step 4: Run** `flutter test test/collection_soft_test.dart test/habit_streak_widget_test.dart test/collection_editing_test.dart test/tap_targets_test.dart`. Expected: PASS.
- [ ] **Step 5: Verify none are left.** Run `grep -rn "Colors.orange\|Colors.white" lib/ui`. Expected: no output (apart from lines in `lib/ui/theme/`, if any).
- [ ] **Step 6: Commit** `git add lib/ui/collections test/collection_soft_test.dart && git commit -m "Theme the collection dot, picker check and streak flame"`.

### Task 4: Collections list and detail

**Files:**
- Modify: `lib/ui/collections/collections_screen.dart`, `lib/ui/collections/collection_detail_screen.dart`, `lib/ui/collections/widgets/collection_tile.dart`, `habit_streak_view.dart`, `habit_schedule_row.dart`, `habit_reminder_row.dart`, `weekday_chips.dart`, `create_collection_sheet.dart`, `edit_collection_sheet.dart`
- Test: `test/collections_soft_test.dart` (new)

**Interfaces:**
- Consumes: `SoftBox`, `SoftContent`, `LeafDecoration`, `softOf`, `CollectionDot`.
- Produces: keys `Key('collectionBox_<id>')` on each list box, `Key('habitBox')` on the detail screen's habit box, `Key('entriesBox')` on its entries box.

- [ ] **Step 1: Write the failing tests** in `test/collections_soft_test.dart`:
  - `each collection is its own soft box, cycling the four fills` (five collections; box 0 and 4 share a fill, boxes 0 to 3 differ; each is tappable and opens its detail).
  - `the list is centered and at most 640 dp wide on a 1200 dp window`.
  - `a habit's detail shows streak, schedule and reminder in one box, and the entries in another`.
  - **Review Focus:** `at text scale 2.0 a long collection name and a streak do not overflow` (`tester.takeException == null`); `no collections shows 'No collections yet' and no boxes`; `no entries shows 'No entries yet' inside the entries box`; `a yellow collection's dot is outlined in ink`.
  - `the create and edit sheets still create and edit a collection` (reuse the flow from `test/collection_editing_test.dart`, now under the soft theme).
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Collections list.** Replace `ListView.separated` and its dividers by a `ListView` in `SoftContent`, 12 dp apart, each `CollectionTile` inside `SoftBox(index: i)` (no title). `CollectionTile` drops its own `ListTile` padding conflicts: keep `ListTile` with `contentPadding: EdgeInsets.zero` and `tileColor: Colors.transparent`; the "Habit"/"Custom" chip uses the theme chip. Add one `LeafDecoration(size: 32)` at the right end of the app bar title row (`AppBar.flexibleSpace` not needed: put it in `actions` before the help button, wrapped in `Padding`, excluded from the tap-target test by being non-interactive) and one peeking at the right edge as in Today.
- [ ] **Step 4: Detail screen.** Habit streak, schedule row and reminder row go into one `SoftBox(index: 0, title: 'Habit')`; the entries list goes into `SoftBox(index: 1)` with the dividers removed, both inside `SoftContent`; the `QuickAddBar` stays below, outside the scroll area, as now. Replace the `AlertDialog` text buttons only if the theme leaves them under 48 dp; do not change their wording.
- [ ] **Step 5: Sheets.** Create and edit sheets pick up the sheet theme from Task 2; give `weekday_chips.dart` `ink` and `boxes[0]` selected colors through the chip theme, not hard-coded values.
- [ ] **Step 6: Run the new tests, then `flutter test test/collections_test.dart test/collection_editing_test.dart test/habit_*_test.dart test/tap_targets_test.dart`.** Expected: PASS. Fix code, not tests, unless a test pinned a divider or the old tile layout.
- [ ] **Step 7: Commit** `git add lib/ui/collections test/collections_soft_test.dart && git commit -m "Show Collections and their detail in soft boxes"`.

### Task 5: Week

**Files:**
- Modify: `lib/ui/week/week_screen.dart`
- Test: `test/week_soft_test.dart` (new)

**Interfaces:**
- Consumes: `SoftBox`, `SoftContent`, `LeafDecoration`, `softOf`.

- [ ] **Step 1: Write the failing tests** in `test/week_soft_test.dart`:
  - `each of the seven days is a soft box keyed weekDay_<y>-<m>-<d>, with the day title as the box title` (the title text is uppercase, announced as a heading).
  - `the selected day is marked by an ink outline`, not by the left border bar (the selected box's border side color is `palette.ink` at width 2; the others are the hairline).
  - `tapping a day still opens it on Today, and the plus still adds to that day` (reuse the flows from `test/week_and_shared_day_test.dart`).
  - `'+ n more' and 'Nothing planned' are readable` (`mute` or `ink`, 4.5:1 on the box fill, in every palette).
  - **Review Focus:** `at text scale 2.0 five entries with long titles do not overflow` (entries keep `maxLines: 1` with ellipsis); `on a 1200 dp window the week is centered at most 640 dp`.
  - `the week add sheet uses the soft sheet and still creates the entry`.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Implement.** `ListView` inside `SoftContent`; `_DaySection` builds a `SoftBox(index: i, title: formatHeaderDate(day), action: add button)`, with the relative label ("Today", "Tomorrow") as a small `ink` label beside the title instead of the primary-colored span; rows keep their icons and `mute` text. The tappable header region must stay at least 48 dp tall. The selected day's outline must follow the soft shape, so give `SoftBox` an optional `bool emphasized` (default false) that draws a 2 dp `ink` outline in its own shape; write its test in `test/soft_box_test.dart` first. Add one `LeafDecoration` in the app bar and one at the right edge.
- [ ] **Step 4: Run the new tests, `test/week_and_shared_day_test.dart` and `test/tap_targets_test.dart`.** Expected: PASS.
- [ ] **Step 5: Commit** `git add lib/ui/week lib/ui/theme test && git commit -m "Show the week in soft boxes"`.

### Task 6: Timeline

**Files:**
- Modify: `lib/ui/timeline/timeline_screen.dart`, `widgets/unscheduled_panel.dart`, `widgets/timeline_grid.dart`, `widgets/timeline_entry_block.dart`, `widgets/schedule_entry_sheet.dart`, `widgets/reminder_settings_sheet.dart`, `lib/ui/theme/soft_theme.dart` (tertiary colors)
- Test: `test/timeline_soft_test.dart` (new)

**Interfaces:**
- Consumes: `SoftBox`, `softShapes`, `softOf`.
- Produces: `ColorScheme` in `softTheme` sets `tertiary: palette.leaf`, `onTertiary: palette.bg`, `tertiaryContainer: palette.pills[2]`, `onTertiaryContainer: palette.ink`, so note blocks no longer fall back to `line`.

- [ ] **Step 1: Write the failing tests** in `test/timeline_soft_test.dart`:
  - `block text reads at 4.5:1 for tasks, events, notes and dropped entries, in every palette` (pump a grid with one of each, read each block's `Material.color`, check `contrastRatio(palette.ink, color) >= 4.5`).
  - `the not-scheduled panel is a soft box titled NOT SCHEDULED (n), with the key unscheduledPanel`, hidden when empty and on past days (as before).
  - `hour lines are the hairline, and the now-line is the palette's flame` (the `timelineNowLine` dot color equals `palette.flame`, not `colorScheme.error`, so it stays distinct from errors).
  - `blocks keep their soft rounded shape and a tap still opens the entry, a long press still opens actions` (reuse `test/timeline_test.dart` flows).
  - **Review Focus:** `overlapping entries in three columns on a 360 dp window keep their text (one line, ellipsis) without overflow`; `at text scale 2.0 the panel rows and day title do not overflow`; `the grid still scrolls to now/first entry/7 AM exactly as before` is covered by the existing `timeline_reveal_test.dart` and must stay green.
- [ ] **Step 2: Run them.** Expected: FAIL.
- [ ] **Step 3: Theme.** Add the tertiary colors above to `softTheme`; confirm in Dusk with the contrast test.
- [ ] **Step 4: Panel.** `UnscheduledPanel` wraps its content in `SoftContent` and a `SoftBox(index: 0, title: 'Not scheduled (n)')`, keeping `Key('unscheduledPanel')` on the box, the three-row max height and the 48 dp rows; drop the trailing `Divider`.
- [ ] **Step 5: Grid and blocks.** Hour lines use `palette.line` at about 30 percent; hour labels `mute`; now-line uses `flame`. Blocks use `BorderRadius.circular(14)`, a 1 px hairline, and fills: tasks `boxes[0]`, events `boxes[1]`, notes `pills[2]`, dropped `boxes[3]` (all checked by the Step 1 test); the 0.6 opacity for finished entries stays only if the test still reads 4.5:1 on the blended color, otherwise fade the text decoration (strikethrough) instead of opacity.
- [ ] **Step 6: App bar and sheets.** The day title button keeps its tap target; a `LeafDecoration` goes beside the title and one at the right edge. `ScheduleEntrySheet` and `ReminderSettingsSheet` take the theme from Task 2; no markup change expected, only fix anything that reads `colorScheme.primary` for text on a box.
- [ ] **Step 7: Run the new tests, then `flutter test test/timeline_test.dart test/timeline_polish_test.dart test/timeline_reveal_test.dart test/timeline_layout_test.dart test/unscheduled_timeline_test.dart test/tap_targets_test.dart`.** Expected: PASS.
- [ ] **Step 8: Commit** `git add lib/ui test && git commit -m "Show the timeline in the soft look"`.

### Task 7: Wrap-up and visual check

**Files:**
- Modify: `README.md`
- Test: whole suite

- [ ] **Step 1: Run `flutter analyze`.** Expected: no issues.
- [ ] **Step 2: Run the full `flutter test`.** Expected: all pass. If some fail, re-run only those until fixed, then once more in full.
- [ ] **Step 3: Grep for leftovers.** `grep -rn "Colors\.\(orange\|white\|red\)\|Color(0x" lib/ui | grep -v lib/ui/theme/ | grep -v collection_palette.dart`. Expected: no output.
- [ ] **Step 4: Visual check** on Windows (`.claude/skills/run-seseragi`) or Android: Timeline (note, event and task blocks, the not-scheduled box), Week, Collections with a yellow and a red collection, a habit with a streak, and the same in Dusk. Compare with the mockups; list anything off in the PR description rather than guessing.
- [ ] **Step 5: README.** Extend the "Look and feel" paragraph: screens covered so far (Today, Timeline, Week, Collections), the `flame` and `readableOn` rules for colors on boxes, and that collection colors are drawn with an ink outline.
- [ ] **Step 6: Commit** `git add README.md && git commit -m "Document the soft look on all main screens"`.

---

Left for step 3 (own plan): backup screen, search, onboarding walkthrough, edit entry screen restyle beyond the shared theme, and the color picker with the saved choice. The spec's step 2 text lists "detail and edit screens, search, backup screen, onboarding"; this plan covers the collection detail and edit sheets and leaves the rest for a follow-up so each PR stays reviewable. Say if you want them in this one.
