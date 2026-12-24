# packages/core_ui

## The typeface (slice D.14)

- **Fetched, never committed:** `scripts/fetch-fonts.mjs` holds the pinned commit of the private `fox-drop-fonts` and each file's SHA-256. `scripts/fetch-fonts.test.mjs` proves that Git tracks no font, embedded ones included, and that only jobs of the `staging` environment read the key.
- **Loaded, not declared:** `loadFoxFonts` uses `FontLoader` on what the `fonts/` asset folder holds. Font entries in the pubspec would fail every test, clone and pull request without the files, and would put `packages/core_ui/` before the family's name. The engine matches the weights the same way on both routes (checked on a Windows release build, and in `fonts_test.dart`).
- **Book's own weight is 450.** Asking for 400 finds it because no 400 file ships: adding CoFo's Regular (400) would silently replace it.
- **«₺»** is `FoxDrop Lira`, the sign of DM Sans (owner's choice, 2026-12-24). Its three weights match the width of CoFo's stems, not DM Sans's names; its line metrics are CoFo's, so a line with the sign is as high as one without. The private repository holds the script that makes it. A cut from a variable font must lose its `STAT` table: with it the engine took the three files for one weight and drew Book for all.
- **A missing file is loud:** a release build throws in `main` before its first screen, as with `API_BASE_URL`, and the jobs that ship check the built app with `--check`. A pull request's release builds are never run, so they build without the fonts and without the key.
