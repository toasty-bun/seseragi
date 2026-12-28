# Soft design: a calm, journal-like look for Seseragi

Status: awaiting approval. Date: 2026-12-29.

## Intent and why

Seseragi is a planner for ADHD brains. Opening it on a hard morning should feel
like opening a fresh journal page, not a task manager: calm, uncluttered, with
each kind of thing in its own soft box. The look is chosen by the person: they
pick a page color, and the text, outlines and boxes follow as darker and
lighter shades of it, with a few things (habit pills, collection colors)
standing out in their own colors.

The look was agreed from mockups ("Seseragi design directions", directions D,
E, F). Direction F's outline is to be even fainter than the mockup.

## Goals

- One app-wide look: page color, box tints, ink, outline, headings, and a few
  leaf decorations, applied to every screen.
- The person picks the page color; the choice is remembered and applies to the
  whole app.
- Readable first: all text meets WCAG AA contrast on every color option.
- Nothing about how the app behaves changes.

## Non-goals and anti-goals

- No changes to data, reminders, backup, habits, or behavior of any screen.
- No cross-device sync (a separate project, discussed later).
- No per-box color choices beyond the page color and the existing collection
  colors.
- Anti-goal: pretty but hard to read. Faint outlines are fine; faint text is
  not. Also no network access for the look (see constraints).

## Constraints

- The app has no network access. Fonts must be bundled as assets (Fraunces for
  headings and DM Sans for body text, both under the SIL Open Font License,
  with their license text included), never fetched at runtime, so no
  `google_fonts` runtime download.
- Flutter with `package:material_ui` and Riverpod; settings persist through
  `settingsStoreProvider` (`lib/providers/settings_providers.dart`), which is
  also included in the Android Auto Backup.
- Tap targets stay at least 48 dp (`test/tap_targets_test.dart`).
- All existing tests keep passing, except `test/theme_test.dart` which asserts
  the old purple light and dark pair; it is updated on purpose in step 1.
- Each step lands as its own PR, with analyze and the full test suite green.

## Approaches considered

- **A. Theme first, then screens (chosen).** A page-color setting builds the
  whole palette; shared widgets (soft box, heading, leaf) are used by every
  screen. The color choice is app-wide by construction. Costs more before the
  first screen changes.
- **B. Restyle screens one by one with fixed colors.** Faster to a first
  visible result, but the colors would be hard-coded and redone when the
  picker arrives. Rejected.
- **C. Replace Material widgets with a custom kit.** Most control, but a large
  rewrite that risks accessibility, tap targets and passing tests. Rejected.

## Design

### Palette recipe

Each page color defines: `bg` (page), four box fills, `ink` (dark text and
filled bullets), `mute` (secondary text), `line` (outline and filled dots),
`leaf`, and three pill fills. Boxes use the fills in order by position, so the
same kind of box keeps the same tint on a screen.

Values agreed in the mockups:

| Color | bg | box fills | ink | mute | line | leaf |
| --- | --- | --- | --- | --- | --- | --- |
| Stream | #F3F8F6 | #F8E1B8, #D2E5E2, #E3EEE9, #E8E0D3 | #17403F | #335F5D | #5E9A96 | #2F6B4F |
| Sage | #F5F8F0 | #F3DDC4, #DCE8CF, #E9EFDF, #E9E3D6 | #2F3F1F | #4B6030 | #8DA56C | #4B6B2A |
| Dusk (dark) | #262033 | derived | #F1EAFB | derived | #B7A7DC | derived |

Cream, Rose and Lavender follow the same recipe from the page-color sheet
(Cream ink #5A3E2B, Rose ink #4A2420, Lavender ink #34285A); their box fills,
mute and leaf are derived by the builder from the same recipe and checked by
test.

### Shapes and outlines

- Boxes are soft organic rectangles, built with elliptical corner radii (four
  fixed shapes chosen by position, so boxes never reshuffle). Fill only, plus a
  hairline outline: 1 px, `line` at roughly 30 percent opacity.
- Text never sits near a heavily rounded corner: boxes keep at least 22 dp of
  horizontal and 14 dp of vertical padding.
- The quick-add bar and bottom navigation use the same shapes. The selected
  navigation item is a soft pill.

### Type

- Headings ("Today" and each screen title): Fraunces 700. Section titles inside
  boxes: Fraunces 700, small, uppercase, letter-spaced, underlined.
- Body: DM Sans. Minimum text size 12 sp for secondary lines.

### Leaves

- A small leaf in each screen header and one peeking in at a screen edge,
  decoration only: excluded from accessibility, never under text, never
  intercepting taps.

### Color choice

- There is no settings screen today. The picker opens from a palette button on
  the Collections app bar, next to the existing backup button, as a bottom
  sheet showing the six colors as small previews (my call; can change).
- A settings key stores the chosen color; default Stream.
- Options: Stream, Sage, Cream, Rose, Lavender, Dusk.
- If the phone is in dark mode, Dusk is used until the person picks a color
  themselves (my call; can change).

### Delivery

1. Theme, shared pieces (soft box, headings, leaf, fonts) and the Today
   screen. Updates `test/theme_test.dart`.
2. Timeline, Week, Collections and their detail and edit screens, search,
   backup screen, onboarding.
3. The color picker, saved choice and Dusk.
4. The app icon, drawn in the same style (wired in with
   `flutter_launcher_icons`), after the artwork is agreed.

## Verification

- A unit test checks `ink` and `mute` against every box fill and the page
  color, for every option, at 4.5:1.
- Widget tests cover the picker persisting and the app rebuilding with the new
  colors; the tap-target tests keep passing.
- Visual checks against the mockups, since pixel results are not covered by
  unit tests.

## Left to the builder

- Exact box fills, mute and leaf values for Cream, Rose, Lavender and Dusk,
  within the recipe and the contrast test.
- How collection colors (the eight-color palette) sit on the soft boxes while
  staying readable.
- Whether a shared widget or a theme extension is the better carrier for the
  shapes.
