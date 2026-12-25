# packages/core_ui

## The first components (slice D.16b)

- **What there is:** `FoxButton` (main, second, quiet), `FoxRoundButton`, `FoxNote`, `FoxIcon`, from the customer's sign-in, the first screen drawn. `FoxPress` is what the buttons share (tap, keyboard, focus edge, screen reader, the small give under a finger) and is not exported.
- **Busy is words:** `busyLabel` is what a screen reader says while the dots move, so a button cannot be busy in silence. The text keeps its place under the dots, so the button keeps its size.
- **The main button's height is the customer's and the restaurant's (60).** The captain's is 64 (`FoxApp.mainHeight`): the first captain screen decides how a component learns its app.
- **The second button is filled with `pick`,** as the approved sign-in draws it. The outlined one of the values' table has no screen yet, so it is not built.
- **The icons are drawn in code** on a grid of 24, five of them: an icon joins with the screen that needs it.
- **Goldens** are alchemist's CI pictures only, one per component by day and one by night with every state in it: text is drawn as blocks, so they are the same on Windows and on CI and need no font. `flutter test --update-goldens` in the package rewrites them; look at the picture before committing it.
- **The workshop** is `packages/core_ui/widgetbook`: `flutter run -d chrome` from that folder. Its Widgetbook is built on the framework's Material and our components on `material_ui`, so the theme reaches them through a `ThemeAddon` of our own.
- **`scripts/raw-values.mjs`** refuses a colour, a size or a text style written by hand in `lib/` here and in each folder on its list. A size computed from tokens passes; a drawing's coordinates (`moveTo`, `Offset`) are not sizes.

## The typeface (slice D.14)

- **Fetched, never committed:** `scripts/fetch-fonts.mjs` holds the pinned commit of the private `fox-drop-fonts` and each file's SHA-256. `scripts/fetch-fonts.test.mjs` proves that Git tracks no font, embedded ones included, and that only jobs of the `staging` environment read the key.
- **Loaded, not declared:** `loadFoxFonts` uses `FontLoader` on what the `fonts/` asset folder holds. Font entries in the pubspec would fail every test, clone and pull request without the files, and would put `packages/core_ui/` before the family's name. The engine matches the weights the same way on both routes (checked on a Windows release build, and in `fonts_test.dart`).
- **Book's own weight is 450.** Asking for 400 finds it because no 400 file ships: adding CoFo's Regular (400) would silently replace it.
- **«₺»** is `FoxDrop Lira`, the sign of DM Sans (owner's choice, 2026-12-24). Its three weights match the width of CoFo's stems, not DM Sans's names; its line metrics are CoFo's, so a line with the sign is as high as one without. The private repository holds the script that makes it. A cut from a variable font must lose its `STAT` table: with it the engine took the three files for one weight and drew Book for all.
- **A missing file is loud:** a release build throws in `main` before its first screen, as with `API_BASE_URL`, and the jobs that ship check the built app with `--check`. A pull request's release builds are never run, so they build without the fonts and without the key.
