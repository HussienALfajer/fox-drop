# packages/core_ui

The look of the three Flutter apps (`docs/process/design-method.md` §4): the values, the theme and, from their first use, the shared components.

## Rules

- **Values:** `lib/src/generated/tokens.dart` is written by `pnpm generate:tokens` from `packages/tokens/tokens.json`; never edit it. Colours come from `Theme.of(context).extension<FoxColors>()!`, the rest from `FoxType`, `FoxSpace`, `FoxRadius`, `FoxSize`, `FoxStroke` and `FoxMotion`. What differs per app is `FoxApp`.
- **Theme:** `foxTheme(app, brightness)` maps Material's scheme onto the roles, for Material's own widgets. Its error is `alarm`, since `bad` is a text colour that turns light at night. The customer's and the restaurant's `primary` is the orange, which is never a text colour and takes white only at 19 bold: the theme corrects Material's buttons; check any other Material widget that draws with `primary` (a tick box, a focused field) before using it.
- **Material** is the `material_ui` package here, never `package:flutter/material.dart`: a theme of one is not read by the widgets of the other. The three apps draw with it too (D.13), and the customer app uses this package's theme (D.16c); each of the other two wires it with its first designed screen.
- **The typeface:** its files are never committed (`fonts/README.md`); each app's `main.dart` loads them with `loadFoxFonts()` before the first frame. Use a `FoxType` style or the theme's: a style built by hand loses the family that draws «₺», which CoFo lacks. A computer with CoFo installed shows it even when the files did not load.
- A component is built with the first screen that needs it, in the shape the owner approved there. It takes plain values and callbacks, never an API model or a provider, and its text comes from the caller.
