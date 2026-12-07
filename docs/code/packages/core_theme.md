# packages/core_theme

The design tokens of the Flutter apps ([`docs/design/06-tokens.md`](../../design/06-tokens.md)), generated from the DTCG JSON of `packages/design-tokens` by its build. Built in slice DS.2 ([`docs/slices/DS.2-flutter-theme-and-icons.md`](../../slices/DS.2-flutter-theme-and-icons.md)). No app reads it yet: the apps move to it flow by flow in phase 7.

## What it holds

- `lib/src/generated/fox_tokens.dart` (exported by `package:core_theme/core_theme.dart`):
  - `FoxColors extends ThemeExtension<FoxColors>`: one `Color` field per colour role, the constants `light` and `dark`, `copyWith` and `lerp` (`Color.lerp` per role). An app puts one in `ThemeData.extensions` and reads it with `Theme.of(context).extension<FoxColors>()`. The palette has no Dart name (rules.md "Tokens"): only the roles.
  - `FoxSpace`, `FoxRadius`, `FoxStroke`, `FoxSize`: a `static const double` per variable, in logical pixels.
  - `FoxTextStyles`: one `TextStyle` per text style: family, size, weight, `height` = line height / size, letter spacing 0.
- `test/generated/fox_tokens_by_name.dart`: every role, scale and text style by its token path, so that `test/core_theme_test.dart` compares each with the JSON it reads from `packages/design-tokens/tokens`, and fails on a token missing on either side.

## What was decided

- **Names** are the variables' ANDROID code names as exported (camelCase); a colour role drops its group because the class names it (`colorBgCanvas` → `FoxColors.bgCanvas`); a scale keeps it (`FoxSpace.space16`: a Dart name cannot start with a digit). Text styles have no code name in Figma: they are named by their path (`text/body/md-underline` → `FoxTextStyles.bodyMdUnderline`). The build refuses a missing name, a name that is no Dart identifier and two tokens of the same name.
- **The underline of `body/md-underline`:** `TextStyle` has no underline offset, and its `decorationThickness` is a factor of the font's own thickness, not pixels; skip-ink does not exist in Flutter (it never skips). So the style carries `decoration: TextDecoration.underline`, and its 4 px offset and 1.5 px thickness are the constants `FoxTextStyles.bodyMdUnderlineOffset` and `bodyMdUnderlineThickness`, for the Link widget (DS.4) to draw it.
- **Formatting without a Dart SDK:** the build runs in CI's format job, which has no Flutter, so it writes the Dart as `dart format` would (`fits` in `formats/dart.mjs`: a call on one line when it fits in 80 columns, else one argument a line, a too-long named argument's value on the next line). The workspace's `dart format` check is the backstop: if a new token ever produces a line the formatter would change, that check fails and `fits` learns the shape.
- The font family is the token's value (`Noto Sans Arabic` today); bundling the font is DS.3.
