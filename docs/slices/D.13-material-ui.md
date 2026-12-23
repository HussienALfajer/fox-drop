# D.13 The apps on `material_ui`

Status: Planned (owner approval 2026-12-24) · Tier: T2 · Branch: `chore/material-ui`
Spec: [design method](../process/design-method.md) §2 step 2 · Definition of done: none of the four lists

## Goal

The three Flutter apps draw with the `material_ui` package instead of the framework's Material library, which Flutter 3.50 deprecates, before the first component is built on either. Nothing changes for a user.

## Plan

After D.12, whose `material_ui` pin (1.11.1, the version already locked through go_router) it uses. No other Flutter slice may be in flight: it touches nearly every screen.

1. `material_ui: 1.11.1` in the five packages that import Material: the three apps, `core_maps` and `core_platform`.
2. `dart fix --apply --code=migrate_design_widgets` with the pinned SDK. On 2026-12-24 it covers 172 files, 121 of them in `lib/` and 51 in tests, one import line in each. It goes in a commit of its own.
3. By hand, the localization delegates: `AppLocalizations.localizationsDelegates` lists the framework's `GlobalMaterialLocalizations`, which `material_ui`'s widgets do not read. Each `app.dart` and the restaurant app's `account_screen_test.dart` pass `AppLocalizations.delegate` and `GlobalMaterialLocalizations.delegates` of `material_ui`.
4. No `MaterialUiCompatibilityBridge`: of the locked packages that still import the framework's Material, only `window_manager`'s `VirtualWindowFrame` was found to read its theme (2026-12-24), and no app uses it. Look again if a dependency changed.
5. Docs: `.claude/rules/flutter-apps.md` names the package; the design method's step 2 says the move is done.

Files (hand-written count: 14): five `pubspec.yaml`, three `lib/src/app.dart`, `apps/merchant/test/account_screen_test.dart`, `scripts/dependency-pins.test.mjs`, `.claude/rules/flutter-apps.md`, `docs/process/design-method.md`, `docs/roadmap.md`, this file. The files `dart fix` changes are counted apart: with them the slice passes the limit of workflow §3.1, which the owner accepted on 2026-12-24, since the change is mechanical and half a move would mix the two libraries.

Tests written first (locked in the red phase):

- `scripts/dependency-pins.test.mjs`: no Dart file of the workspace imports `package:flutter/material.dart` or `package:flutter/cupertino.dart`.
- One widget test per app, in an existing test file: Material's own labels (such as the back button's tooltip) are Arabic. It passes before the move and must pass after it.

Checks: `--changed` once on the final tree; CI builds the native releases, since the lock file changes; the restaurant app opened once on Windows. Review: `reviewer` at medium, short list, on the hand-written commit and a sample of the mechanical one.

## Stopped at

Not started.

## Evidence

- `node scripts/verify.mjs --changed`: not run yet
- Screenshots or recordings (outside the repository): none yet
- Review: not done yet

## Before deploying

The three apps are rebuilt.

## To check on staging

Nothing new: every screen looks and works as before.

## Notes for the next session

- The theme of D.12 is still not wired here: the first designed screen does it.
