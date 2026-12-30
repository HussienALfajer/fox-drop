# apps/customer

The customer app «تطبيق الزبون» (Android, iOS), a Flutter app in the Dart pub workspace (architecture §11, §13). The rules shared by the three Flutter apps (layout, libraries, API, money, commands, live state, tests, Arabic, the design stop, run and test commands) are `.claude/rules/flutter-apps.md`; they load by themselves here.

## Rules

- **Feature folders:** `browsing/`, `restaurant/`, `search/`, `item/`, `cart/`, `checkout/`, `orders/`, `codes/`, `location/`, `notifications/`, `reports/`, `account/`, `profile/`, `sign_in/`, `fox/`, `food/`, `scenery/`, `opening_ride/`, each with its logic in plain files and its screens and sheets beside it.
- **Every state of a screen is a layout test** (`test/<screen>_layout_test.dart`) that ends with `picture`, and every movement a `film` (`test/pictures.dart`): `node scripts/local-run.mjs pictures <screen>` draws them. The only list of states; a photo in a test comes from `TestApp`, a keyboard from `showKeyboard`.
- **Smooth movements** (why, and what was measured: `docs/performance/customer-app.md`). `scripts/smoothness.mjs` refuses what it can see of the first two:
  1. Never put a page, a sheet's body, a long list or a sliver inside `Opacity`, `FadeTransition`, `SliverOpacity`, `AnimatedOpacity` or `ShaderMask`. Paint the ground's colour over it as it fades (`home/opening.dart`), or fade a still picture (`StillFade`). A small thing may fade: say why it is small or rare right above it, `// smooth: <why>`.
  2. Read `MediaQuery.sizeOf`, `paddingOf`, `viewInsetsOf` or `textScalerOf`, never `MediaQuery.of`. A screen that stays under others is in a `Covered`, so their keyboard does not build it.
  3. Never lay text out in a build that runs on each frame: `textSize` keeps the sizes.
  4. A movement without an end runs on `EndlessLoop`, not on an `AnimationController`, and only while it is in sight (`InSight`).
  5. A drawing is made at the size it is shown at (`DrawnAt`).
  6. A new or changed screen's movements are measured on the phone, once, in a profile build of the finished slice (`local-run.mjs profile`, `scripts/smoothness/measure.mjs`); the table goes in the slice file. Target: at most 3% late and no frame over 16.7 ms.
  7. Do not scale a page or a long text as it moves: its letters are drawn anew at every size. Open its frame (`OpenFrom.wide`), or show a still picture on its way out (`LeavesStill`).

## More

Behaviour, decisions and history: `docs/code/apps/customer.md`. Grep it for what you change; never read it whole.
