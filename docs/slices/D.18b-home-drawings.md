# D.18b The drawings of the home screen, and how they move

Status: In progress · Tier: T2 · Branch: `feat/home-drawings`
Spec: [brand](../brand/README.md) «Every empty screen has the fox», «How the fox moves» with its exception for the running order, «The loading indicator», «The food categories»; [icons](../brand/icons.md); [design method](../process/design-method.md) §4, §5 · Definition of done: design method §5 for each part

## Goal

Everything drawn on the home screen is in the app and moves as approved, and the owner sees it all in the workshop before any screen uses it.

## Plan

The approved drawing is `.claude/state/home/` (owner, 2026-12-27), on the owner's machine only and ignored by Git, so this slice is built **locally**. Look at the live page, `out/index.html`: the pictures `out/day-*.png`, `night-*.png` and `full-day.png` are older than the final choice of the bottom bar. Ignore `alt/` and `out/alt*`. Its code never enters the repository, and the folder stays until the owner says to delete it.

1. **Six new scenes of the fox**, started first: `zone-voted`, `no-restaurants`, `order-ready`, `no-results`, `no-notifications`, `no-orders` (approved pictures in `.claude/state/home/fox/`). Vectorized the way the other scenes were (brand README, rule 4): the ground removed, a frame of 1024 (`order-ready` joins `order-stages/` as `fox-order-ready.svg`, with their frame of 552 and their cream outline), paths alone, three decimals. This needs Figma's Vectorize, which the owner allowed for this slice (2026-12-27), **in the browser**.
2. **The scenes the app does not hold yet:** `locate`, `location-off`, `outside-zone`, `emergency-stop`, `asleep`, `morning`, `noon`, `evening`, `night`, `sign-in`, and the new ones. None of them has a shut-eyes patch, and the approved drawing has no blink on the home: `Fox` and its tests take a scene without one. The sign-in and details scenes keep theirs.
3. **The running order** (`order_fox.dart`, new): `waiting`, `cooking`, `ready`, `riding` and `at-door`, each cut into the parts `layers.mjs` names (paper; pan, food, steam; sparks; wheels and speed lines; door and bell). `scripts/fox-layers.mjs` cuts them from `docs/brand/character/order-stages/`, by shape and not by a window over a picture, and refuses a drawing whose shapes changed place. At rest the parts make the drawing again. The loops are those of `src/motion.js`: 2 to 3 seconds, calm in part, ending where they began. They stop off the screen, under another screen, in the background, and with reduced motion.
4. **The heads** for the thin bar: `smile`, `cooking`, `delivering`, `riding`, `happy`.
5. **The eight foods** (`food/food_art.dart`, new): `shawarma`, `burger`, `kebab`, `pizza`, `falafel`, `knafeh`, `chicken`, `juice`. The only source is `ART` in `.claude/state/directions/art.js`, so they first become `docs/brand/food/food-<code>.svg`, with their moving parts as named groups. Each movement is the one of `FOODS` in `src/parts.js`. An unknown code or none: the caller's picture takes one small hop. «الكل» is the mix of four.
6. **The loading indicator** (`FoxLoader` in `core_ui`), by the brand's rules, in place of the three dots of `FoxButton`. Every button that waits changes with it, the sign-in's and the details' included.
7. **Icons with their ember:** `home`, `orders`, `user`, `bell`, `locate`, `star`, and any other the drawing uses that `FoxGlyph` lacks (paths in `src/data.js`).
8. **The workshop:** every scene by day and by night, the running order with each stage playing, the foods with a press, the loader in its three places.
9. **Docs:** the brand README's table and its list of what has a shut-eyes patch; `icons.md`; `docs/code` for `core_ui` and the customer app.

Files (hand-written, 21; the drawings, goldens and documents apart):

- `packages/core_ui/lib` (4): `src/loader.dart` (new), `src/button.dart`, `src/icons.dart`, `core_ui.dart`.
- `packages/core_ui/test` (2): `loader_test.dart` (new), `button_test.dart`.
- `packages/core_ui/widgetbook/lib` (4): `buttons.dart`, `fox.dart`, `food.dart` (new), `main.dart`.
- `apps/customer/lib/src` (4): `fox/fox.dart`, `fox/fox_scene.dart`, `fox/order_fox.dart` (new), `food/food_art.dart` (new).
- `apps/customer/pubspec.yaml` (1): the assets.
- `apps/customer/test` (3): `fox_test.dart`, `order_fox_test.dart` (new), `food_art_test.dart` (new).
- `scripts` (3): `fox-layers.mjs`, `fox-layers.test.mjs`, `raw-values.mjs` (`fox` stays out as today; `food` joins).

Tests written first:

- Loader: the mark fills from below, never under 24 wide; white on an orange button; the button keeps its width while busy; its label is what is awaited; with reduced motion only the strength changes.
- Fox: every scene has its drawing; those with a patch blink, those without never try; scene to scene changes the stage.
- Running order: at rest the parts together are the drawing (compared as pictures); each loop ends where it began; it is still when hidden, covered, in the background or with reduced motion, and no frame is asked for then; a change of stage in the middle of a loop shows no jump.
- Foods: each movement is under a second and ends at rest; a press during it does not break it; an unknown code hops the picture.
- `fox-layers.test.mjs`: the layers are current; shapes in another order are refused.

Checkpoints: the vectors (**the owner looks at the six beside their pictures**); the scenes and heads; the running order; the foods; the loader and icons; the workshop.

## Stopped at

Everything is built (2026-12-27): the cloud's part, then on the owner's computer the six vectors, the ready stage and the workshop run in a browser. Left: the owner looks at the six drawings and at the workshop. The pull request stays a draft until then.

## Evidence

- Tests written first: the loader's, the scenes', the order's, the foods' and the layers' failed for the missing code. Two of the later ones were tried against the fault they stand for (the old cut at the door, a home scene that blinks) and failed on it.
- At rest, the parts of each of the five stages are the drawing in `docs/brand/` (compared as pictures, square by square).
- `node scripts/verify.mjs --changed` in the cloud: hooks and scripts, design values, format, Dart analysis and every Flutter test of the five packages passed. Its web step needs Chromium, which that machine does not have; CI runs it, green on the first push (pull request 525).
- The workshop was built for the web and run in the browser: `fox/scenes` and `fox/order` by day and by night, `fox/order-try` through three changes, `food/categories` by day, `buttons/loader` by night. No error in the console.
- The six vectors against their pictures: the mean difference is 1.4 to 1.9 of 255, and at most 0.02 % of the points are far apart. What still differs is small: soft darker folds in the orange cloth and the light rims of the gloves.
- Review of the owner's-computer part: `critic`, five findings, all fixed (the inside of the bell, the folds of the map, the shadow of four tails, the shine of the dish cover and the fur of an ear, and the ready fox standing 10 units high); `reviewer`, nothing blocking, five findings in two rounds, all fixed.
- Review: `critic`, two rounds on pictures from the real code, by day and by night: the speed lines stood in cream boxes at night, slits opened at the door and the paper was cut straight, all fixed; one point waits for the owner (`docs/backlog.md`, the dotted path of `outside-zone`). `reviewer`: nothing blocking, seven smaller findings, all fixed.

Decided while building:

- **The drawing was read from the branch `design/home-drawings`** (the owner's choice, 2026-12-27), which is never merged.
- **`FoxScene` and `OrderStage` had the six names from the cloud session on,** marked `awaited`, so D.18c could build with them. The mark went when the vectors came.
- **More files than the plan:** the loops are in `fox/order_motion.dart`, beside `order_fox.dart`, as the sign-in's are in `fox_motion.dart`; and small edits in `fox/fox_parts.dart`, `lib/fox.dart`, `fox_change_test.dart` and `icons_test.dart`.
- **The compiler's overdraw optimizer is off** for every drawing, the sign-in's too: it lost thin shapes and opened hairlines. The files are smaller.
- **While he moves each part has its own rounded cream edge,** where the prototype cut the one edge along straight lines: the paper and the hand under it, the door and he. The speed lines are bare, ivory at night, as in the prototype. When he stands still (reduced motion) the drawing's own edge is shown.
- **A list let go: the mark goes on from full,** where the prototype began again from empty, so nothing drops at once.
- **The mix ends within a second** (950 ms; 1,070 in the prototype), as the brand's rule says. The sparks grow in their place.
- **`ready` is cut in another place than the approved line:** that line ran straight through the cream, which showed as he bounced. The cream around the sparks touches his in two narrow places, and only those are cut, each side rounded. The sparks lie under him, so they never cover his glove as they draw in.
- **Shades put back by hand:** Vectorize merges tones that are close. The flat shades it lost (the ears, the tails, the folds of the map, the dish cover) were traced from the approved pictures, one path each, right over the shape they shade.
- **`ready` is moved by (14, 14), not (14, 4):** with 4 his shoes stood 10 units over those of `waiting`, `cooking` and `riding`, and he hopped when the stage changed.
- **One speck of `ready` left out:** a shape of 4 % strength that nobody sees.

## Before deploying

The server of D.18a first (migration `0153`), as before any customer app built after it. Then new staging APKs of the customer app: its buttons change their waiting mark.

## To check on staging

The workshop, on the owner's machine: the six new drawings, each stage of the order, each food pressed. In the app: «إرسال الرمز» shows the mark filling.

## Notes for the next session

- The owner's words on the six drawings and the workshop come first: `flutter run -d chrome` from `packages/core_ui/widgetbook`, the pages `fox/scenes`, `fox/order`, `fox/order-try`, `food/categories` and `buttons/loader`, by day and by night. Fix what they find, run `--changed`, and finish the pull request.
- Figma's Vectorize in the browser: one picture at a time. Three at once hung for five minutes; alone each takes about ten seconds.
- The size of the drawings in the app, compiled and compressed: 572 KB before the slice, 1,188 KB now.
