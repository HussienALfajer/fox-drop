# DS.6 The rest of wave 1 in Flutter with goldens

Status: Done · Tier: T2 · Branch: `feat/core-ui-wave-1`
Spec: [`docs/design/06-components.md`](../design/06-components.md) "Chips", "Badges", "Fields", "Quantity stepper", "Cards", "Basics", [`docs/design/rules.md`](../design/rules.md) "Shape" and "Components", [`docs/design/registry.json`](../design/registry.json) entries `Divider`, `Thumb`, `Avatar`, `Count badge`, `Step badge`, `Status badge`, `Tag`, `Status strip`, `Card`, `Number card`, `Chip`, `Option chip`, `Quantity stepper`, `Search field`, `Text field`, `Amount field` · Definition of done: the sixteen components exist with the registry's names and options; goldens of every variant pass on Linux CI in light and dark, right to left; the sixteen registry entries are `coded`.

Rollout step 3: the wave 1 families after the buttons (DS.4). Needs DS.4 and DS.5 merged.

**Owner decisions (2026-12-08):**

- **Progress is left out** (`Meter`, `Timer bar`, `Step bar`, the `_Fox head` copies): the family is not final. Its entries stay `approved`; it gets its own slice when the owner says it is final.
- **One slice for the six families**, about 40 hand-written files in one layer (Flutter), above the size of `docs/process/development-workflow.md` §3.1 by the owner's choice. To keep it resumable it is built in four checkpoints, each a green commit and a push, with "Stopped at" kept current.

**Parallel design work.** Phase 7 runs in Figma and `docs/design/` at the same time and may extend a component of this slice. The code follows the registry as it stands on `main` at build time, never this file's lists: step 0 re-reads it. This slice touches `docs/design/` only in the `status` and `code` fields of `registry.json`, the status line of `06-components.md` and the phase 6 row of `README.md`; rebase on `main` before the pull request. No change in Figma; web components and the apps' screens are out of scope.

## Goal

The wave 1 families other than the buttons and progress are in `packages/core_ui`, built from the generated tokens only, frozen by goldens, and marked coded in the registry, so the flows of phase 7 can be coded from the shared library.

## Plan

0. **Re-read the registry.** On a branch from current `main`, list the sixteen entries' `properties` and `nested`, and compare them with the lists in this file. An option added in Figma since this plan is built too; a removed or renamed one follows the registry; anything whose meaning is unclear is asked of the owner before it is coded. Look at each family's page and dark board in «Fox Drop · Components» (screenshots only, read-only) beside `06-components.md`.
1. **Names, as in DS.4.** The Dart class is `Fox` + the registry name in PascalCase (`FoxCountBadge`, `FoxQuantityStepper`, `FoxTextField`, …). Enums whose values are the registry options in camelCase (`FoxStatusBadgeEmphasis`, `FoxCardTone`, `FoxTextFieldLines`, …). Interaction states are not parameters: `disabled` is a null callback (or `enabled: false` for a field), `pressed` and `focused` come from a `WidgetStatesController` through `FoxPressable`, which the goldens use to force them; `selected`, `filled`, `error`, `min` and `max` come from the data (`selected: true`, the text, `error != null`, the quantity and its limits). Text properties are parameters; a boolean that shows a part becomes a nullable value (`icon`, `price`, `helper`, `action`). A spoken label for a part without text (the clear button, the stepper's signs) is a parameter: `core_ui` holds no string.
2. **The registry test** (`test/registry_test.dart`), extended before any component:
   - `State` stays out of the check unless the class gives it an enum: `Step badge` has `FoxStepBadgeState { current, done, upcoming }`, which is its content, not an interaction.
   - `Avatar`'s `Ring: [default, active]`: `default` is reserved in Dart, so the option becomes the boolean `active`. A `_flags` table names such properties (`{'FoxAvatar': {'Ring': 'active'}}`) and proves their options are exactly `[default, <flag>]`.
   - The "family is coded" test lists the sixteen names. `packages/core_ui/CLAUDE.md` says how `_enums` and `_flags` are filled.
3. **Checkpoint 1: basics and badges.**
   - `divider.dart`: `solid` or `dashed`, 1 px `border/divider`; the dashes drawn by a painter, their lengths from the tokens.
   - `thumb.dart`: a square of 48, 64 or 96 in the cards' shape (`foxBoxRadius`, no ember); an optional `ImageProvider`, else the bag icon on its fill. Loading and failed photo states are not built (06 "Open").
   - `avatar.dart`: a circle of 32, 40 or 56 with the initial; `active` adds the 2 px accent ring.
   - `count_badge.dart`: 20 or 24 high, as wide as its number and never narrower than high; tones `brand`, `dark`, `light`.
   - `step_badge.dart`: 28 or 40; `current` in the buttons' shape in orange, `done` a circle with a check, `upcoming` a circle with the number in `text/primary`.
   - `status_badge.dart`: a pill of 24 with an optional dot; `subtle` for the four tones, `solid` only for `danger` and `neutral` (an assert).
   - `tag.dart`: a pill of 28 with an optional icon; `outline` or `filled`.
   - `status_strip.dart`: full width in the buttons' shape; the icon follows the tone (a check for `success`, the alert icon for the others); an optional action (label and callback) drawn as the Figma board draws it.
4. **Checkpoint 2: cards.** The ember in `fox_box_shape.dart`: a filled orange quarter circle of 20 in the square bottom end corner, flipping with the direction. `card.dart`: an optional header (a title at the start, an optional step badge beside it, an optional action at the end as a `FoxLink` `standalone` with no chevron), any content, sizes `md` and `lg`, tones `surface`, `selected` (a 2 px `border/selected` outline and a check, the fill kept), `dark`, `danger`; a selected card takes no header action (an assert). `number_card.dart`: a caption, one large value with an optional unit and an optional note; tones `surface`, `dark`, `danger`.
5. **Checkpoint 3: chips and the stepper.**
   - `chip.dart`: unselected a pill (`radius/full`); selected the buttons' shape on `bg/selected`; pressed a `bg/track` fill; focused the buttons' ring; disabled the buttons' look; the width is the same in every state; a selected chip keeps its shape and fill while pressed (06 "Open"); semantics `selected`. Sizes `sm` and `md`, optional icon.
   - `option_chip.dart`: 44 high, a mark that fills with orange and a check when selected, a label and an optional price that takes `text/primary` when pressed.
   - `quantity_stepper.dart`: `quantity`, `max`, `onIncrement`, `onDecrement`, `onRemove`, sizes `sm` 36 and `lg` 44. The frame in the buttons' shape; the plus with the `brand` icon button's shape and colours; the minus with the same radius on four corners. At one the minus is a red bin on `bg/danger-subtle` and calls `onRemove`; at `max` the plus is `bg/track` and does nothing. Two `FoxPressable`s, so the pressed look and the focus ring belong to the inner button. Disabled when every callback is null. Each inner button keeps a 48 touch area.
6. **Checkpoint 4: fields.** Built on `EditableText`, never Material's `TextField`, so every colour, size and style comes from `core_theme`. One frame for the three: `radius/sm` with the square bottom end corner in every state; `bg/surface` and a thin `border/default` outline; focused a 2 px `border/selected` outline and an orange caret; error a 2 px `border/danger` outline and the message under the field, always shown; disabled the buttons' look; outlines drawn inside so the size never changes. A placeholder in `text/secondary`, a typed value bold `text/primary`. Each field takes a `TextEditingController` and a `FocusNode` from the caller, or owns them.
   - `search_field.dart`: 44 high, the search icon and a clear button (spoken label a parameter) shown when there is text; built: drawn in the field with a 48 by 44 touch area, since a nested icon button would make the 44 field taller; no label. `Show shortcut` is a keyboard hint of the web panel and is not built in Flutter (a note below).
   - `text_field.dart`: the label above a 52 high box; `Lines` `single` or `multi`; an optional helper, replaced by the error message.
   - `amount_field.dart`: a card in the buttons' shape with a caption, a large numeral, the currency and a helper; Western digits only (an input formatter). It gives the caller the text; the caller turns it into integer minor units (never a float).
7. **Goldens.** As DS.4: Alchemist, Linux only (`PlatformGoldensConfig`), the font from `.fonts/`, `TextDirection.rtl` with Arabic labels, one golden per component per theme with every variant (built: one per Figma page and theme, 12 images, every variant included). `display_golden_test.dart` for checkpoints 1 and 2, `controls_golden_test.dart` for 3 and 4. Made with `node scripts/goldens.mjs packages/core_ui --update`; the owner compares them with the Figma boards before they are locked.
8. **Registry and docs.** `status: coded` and `code: { name, path }` for the sixteen entries, those two fields only; the exports in `lib/core_ui.dart`; the notes in `docs/code/packages/core_ui.md`; the status line of `06-components.md`, the phase 6 row of `docs/design/README.md`, the roadmap line.

Files (hand-written count, about 40, one layer: Flutter; above §3.1 by the owner's decision):

- `core_ui` lib (18): `lib/core_ui.dart`, `lib/src/fox_box_shape.dart`, `lib/src/divider.dart`, `thumb.dart`, `avatar.dart`, `count_badge.dart`, `step_badge.dart`, `status_badge.dart`, `tag.dart`, `status_strip.dart`, `card.dart`, `number_card.dart`, `chip.dart`, `option_chip.dart`, `quantity_stepper.dart`, `search_field.dart`, `text_field.dart`, `amount_field.dart`.
- `core_ui` tests (9): `test/basics_test.dart`, `test/badges_test.dart`, `test/cards_test.dart`, `test/chips_test.dart`, `test/stepper_test.dart`, `test/fields_test.dart`, `test/display_golden_test.dart`, `test/controls_golden_test.dart`, `test/registry_test.dart`.
- Rules and docs (6): `docs/design/registry.json` (`status` and `code` only), `packages/core_ui/CLAUDE.md`, `docs/code/packages/core_ui.md`, `docs/design/06-components.md` (status line), `docs/design/README.md` (phase 6 row), `docs/roadmap.md`.
- Apart: the 32 golden images.

Tests written first (locked in the red phase, per checkpoint):

- `test/registry_test.dart`: every `coded` entry matches its Dart class, enums and flags; a `State` enum is checked when the class has one.
- `test/basics_test.dart`: the thumb's bag icon without a photo; the avatar's ring only when active; the dashed divider keeps 1 px.
- `test/badges_test.dart`: the count badge is never narrower than high; the current step's square corner sits at the bottom end and flips with the direction; `solid` with `warning` or `success` asserts; the strip's icon follows its tone; the strip's action is called.
- `test/cards_test.dart`: the ember sits in the square corner in both directions; a selected card keeps its fill and shows the check; a selected card with a header action asserts; the header action is a link.
- `test/chips_test.dart`: a chip's width is the same unselected, selected, pressed and disabled; semantics report `selected`; a null callback ignores taps; the touch area is at least 48.
- `test/stepper_test.dart`: at one the minus calls `onRemove`, above one `onDecrement`; at `max` the plus does nothing; each inner button has a 48 touch area and its own focus ring.
- `test/fields_test.dart`: the field keeps its size when focused and in error; the error message is shown and replaces the helper; the clear button shows with text and empties it; the amount field refuses anything but Western digits; a disabled field takes no input.
- `test/field_review_test.dart` (after the review): a long press shows the copy and paste menu; the amount field, a two-digit quantity and a long number-card value fit at 130% text; a stepper button without its callback looks disabled; the dark card keeps the theme's other extensions.
- `test/display_golden_test.dart`, `test/controls_golden_test.dart`: the images, made in the red phase of their checkpoint and compared with the Figma boards by the owner before they are locked.

## Stopped at

Built (2026-12-08): the sixteen components, their unit tests and the 12 goldens; the registry entries `coded`; the docs. The four checkpoints landed as one commit: the locked tests of checkpoints 3 and 4 did not compile before their widgets, so no earlier checkpoint could be green. Next: the review, then the pull request.

## Evidence

- `flutter test` in `packages/core_ui`: 121 tests pass; `flutter analyze`: no issues.
- `node --test scripts/figma/`: 22 pass (the registry matches `core_ui`).
- `node scripts/goldens.mjs packages/core_ui --update`: 12 images in `test/goldens/linux/` (basics, badges, cards, chips, stepper, fields; light and dark), one per Figma page and theme rather than one per component: the owner compares a page with a page.
- `node scripts/verify.mjs --changed`: "verify: the checks of the change passed" (raw design values, Prettier, Dart analyze, format and the Flutter tests of `core_ui`; 40 s).
- Goldens beside the Figma boards: sent to the owner with the pull request.
- Review: the `reviewer` at medium effort found nothing blocking and seven should-fix or minor findings, all fixed: the fields now have selection and the copy and paste menu (`TextSelectionGestureDetectorBuilder`), the amount row grows at a large text, the stepper's quantity and the number card's value shrink rather than clip or overflow, a stepper button without its callback takes the disabled look, the dark card keeps the theme's other extensions, the clear button's touch area is 48 wide, and this file is current. The clear button's touch area is 44 high, the field's height: the owner accepted it as a second exception to the 48 rule (rules.md "Components", 2026-12-08). Round 2: the fixes confirmed; the number card's value and unit shrink together on one baseline again, the amount test now measures the row, and the menu's colours went to `docs/backlog.md`. Final `verify --changed`: passed; `flutter test` in `core_ui`: 128 tests pass.

## Before deploying

Nothing: no app uses `core_ui` yet.

## To check on staging

Nothing new. The owner compares the golden images with the pages «Basics», «Badge», «Card», «Chip», «Stepper» and «Field» of «Fox Drop · Components».

## Notes for the next session

- Deviations, written in `docs/code/packages/core_ui.md` "What was decided (DS.6)": the search field draws its clear button (a 44 touch area, the field's height) instead of nesting `FoxIconButton`; a card header with an action is 48 high (the link keeps its touch area); a forced `focused` field shows no caret in the goldens.

- Progress (`Meter`, `Timer bar`, `Step bar`) is out on purpose until the owner calls it final; the fox mark will then need an SVG renderer and the two head files as assets.
- The search field's `Show shortcut` is not built in Flutter; if the registry test or the owner needs it, ask first.
- Token names in this file (`bg/danger-subtle`, `border/divider`, `radius/full`, …) are from `06-components.md`; use the generated constants in `core_theme`, and ask the owner if one is missing rather than writing a raw value.
- The lira sign has no glyph in CoFo (DS.4 notes): an amount or a price with `₺` shows a missing glyph in the goldens until its fallback-font slice (`docs/backlog.md`).
