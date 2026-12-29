# D.21 The app's opening scene, «الرحلة إلى بابك»

Status: Done · Tier: T2 · Branch: `feat/opening-ride`
Spec: owner decision of 2026-12-29, written into CU §2 (the next free U number) and CU §6 by this slice; CU §7.1; [brand](../brand/README.md) «Which drawing a screen uses», «How the fox moves» · Definition of done: [design method](../process/design-method.md) §5

## Goal

The customer opens the app and the fox rides through an orange town that becomes the home's own town, while the logo over him goes to its place in the pill of the delivery place.

## Plan

**Changed while building (owner, 2026-12-29):** after seeing the short version on their phone the owner asked for about 3 s. There is one version, the whole one, on every opening: 3 s, or 3.2 s with no place yet. What the plan below says of two versions, their times and the first opening remembered (`ride_store.dart`) no longer holds. The logo stands still for up to 0.45 s before that, while the first screen is built under it.

The approved drawing is `.claude/state/splash/` (start with its `README.md`; the page is `ride.html`, motion 5, and its movement is the branch `way==='e'` of `ways2.js`), on the owner's machine only, so this slice is built **locally**. Its code never enters the repository.

Rules of the scene (approved with the plan, owner, 2026-12-29):

- **When it plays:** each time the app starts from nothing. Whole on the first opening after installing or updating to it (2.7 s, or 2.9 s with no place yet), short on the others (1.7 s). Not when the app comes back from the background.
- **When it does not:** the app started by a tapped notification goes straight to its target; reduced motion shows the still logo on orange, then the screen, with no movement.
- **It never makes the customer wait:** session, place and restaurants are read behind it from the first frame. A touch anywhere ends it within 200 ms.
- **When the home is not ready at the end:** the scene ends on time, and the home shows its own waiting state under the landed logo. Only when the session or the kept place is still being read does he ride on, with no pause to be seen, until it is known.
- **Where the logo lands:** on the mark in `PlacePill`; with no place («أين نوصل طلبك؟»), on the pin of the phone the fox holds. On any other first screen (`/blocked`, «أكمل بياناتك», another question) there is no mark: logo and orange fade out.
- **One fox at a time:** the home's own fox rises only after the rider has left.

Steps:

1. **The hand-over, tried first** (the unknown of this slice). A layer over the router in `MaterialApp.router`'s `builder` paints the sky, the town, the rider and the logo. The real home is under it from the start, moved down as one piece and uncovered below the road, so its page and its bottom bar rise with no copy of them. The mark's place is measured from the real widget, never a fixed number. Tried on the owner's phone in a profile build before the rest is polished. If building the home during the ride costs frames, the ride plays over a still ground and the home is built in its calm part.
2. **The scene:** one `AnimationController` for each version; the times and curves of `ways2.js`, from the design tokens where one fits. The town is painted by `scenery.dart`'s own painter, so it is the same town. The rider is `order-riding-fox.svg`, whole: he only leans and bounces, and the wheels do not turn.
3. **The system's launch screen:** orange by day and by night with the logo at the size and place of the scene's first frame, on Android 11 and older (`launch_background.xml`), Android 12 and later (`values-v31`, the system's splash) and iOS (`LaunchScreen.storyboard`). `StartingScreen` loses its circle, and is orange under the scene.
4. **The first opening** is remembered with `DeviceStore`.
5. **Docs:** CU §2 and §6; the brand README: `riding` may also open the app, where no order is shown beside it; `docs/code/apps/customer.md`; `docs/performance/customer-app.md` with the measured frames.

Size (workflow §3.1): 120 to 150 minutes and two or three compactions, measured against D.19d (145 minutes, three), which was movements over screens that existed. One slice: the scene and the launch screen are accepted in one look.

Files:

- `apps/customer/lib/src`: `opening_ride/ride.dart`, `opening_ride/ride_scene.dart`, `opening_ride/ride_shapes.dart` (the logo's paths), `opening_ride/ride_spots.dart` (what the home leaves to the scene) (four new), `app.dart`, `starting_screen.dart`, `scenery/scenery.dart`, `home/place_pill.dart`, `home/ask_view.dart`, `home/stage.dart`, `home_screen.dart`, `home/shell.dart`, `router.dart`, `notifications/push.dart`; `packages/core_ui/lib/src/loader.dart` (the mark's shape).
- `apps/customer/android/app/src/main/res`: `drawable/launch_background.xml`, `drawable-v21/launch_background.xml` (deleted: it said the same), `drawable/launch_mark.xml` (new), `values/colors.xml`, `values/styles.xml`, `values-night/styles.xml`, `values-v31/styles.xml` (new; the night's falls back to it); `MainActivity.kt` (the system's splash leaves at once).
- `apps/customer/ios/Runner`: `Base.lproj/LaunchScreen.storyboard`, `Assets.xcassets/LaunchImage.imageset/`.
- `apps/customer/test`: `opening_ride_test.dart`, `opening_ride_layout_test.dart`, `opening_ride_change_test.dart` (three new), `support.dart`.
- `scripts/smoothness/` (the flow `opening`), `scripts/screens/opening.mjs` (new) and `run.mjs`.
- No file of D.20a. With D.20b only `docs/code/apps/customer.md` and `CU §2` meet, so the two are not built side by side: the owner moved this slice before D.20b and beside D.20a (2026-12-29).

Tests written first:

- The first opening plays whole, the next one short, and the background plays nothing.
- A start from a notification shows its order with no scene; reduced motion asks for no moving frame.
- The logo's last frame is the mark of the pill: same place, size and colour, by day and by night, on a short phone, a wide one and with large text. The same for the pin when there is no place.
- The first frame matches the launch screen's logo.
- Never two foxes in one frame; the rider is outside the screen before the home's fox shows.
- A home slower than the scene shows its waiting state; a session slower than it keeps him riding and then ends; `/blocked` and «أكمل بياناتك» get the fade.
- A touch ends it within 200 ms, and does not press what is under it.
- A screen reader hears the home, nothing of the scene.

Checkpoints: the hand-over on the phone (**the owner looks**); the short version and the other endings; the launch screens.

## Stopped at

Finished; nothing is left to build.

## Evidence

- `node scripts/verify.mjs --changed`: `the checks of the change passed` (2 min 40 s; Flutter tests of 5 packages, analyze, format, lint; the server's tests skipped, no change they read). The Android build output was set aside for the format step, whose paths are too long for it on Windows.
- Measured on the owner's phone (Galaxy A56, 120 Hz, profile build, `node scripts/smoothness/measure.mjs opening`, 3 rounds, 2026-12-29):

  | Step      | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late | Result         |
  | --------- | ------ | -------------------- | --------------------- | ---- | -------------- |
  | `opening` | 1118   | 11.6 / 47.6          | 6.9 / 30.2            | 1.9% | one slow frame |

  The slow frames are the first 0.5 s, where the home is built under the still logo and nothing moves. In the 3 s that move, one frame was late in three openings (13.8 ms). Measured before the fixes of the review, which only look at the first screen on each frame of the arrival; not measured again.

- Screenshots or recordings (outside the repository): the scene filmed on the owner's phone, seen and its length accepted by the owner; `.claude/state/screens/opening/` (emulator); sheets of the test app by day, by night, small and wide.
- Critic: two findings. Fixed: the top of the home fox's disc showed for a moment on the ground above the rising page (`RideSkyCut`). Kept: at night the logo's colours pass through a middle tone for 70 ms as it lands, as in the approved drawing.
- Took: about 1.5 hours (16:41 to 18:10, the wait for the owner included), two compactions.
- Review: two rounds, nothing blocking. Fixed: the scene landed its logo on another screen that came during the arrival; a touch waited for the phone to say what started the app; two docs lines and a weak test. Left: when that other screen comes, the pill goes at once while the rest fades (180 ms, rare).
- Not seen: the iOS launch screen (built by CI only), the launch screen on Android 11 and older, reduced motion and a start from a notification on a device (tests cover both).

## Before deploying

A new build of the app. Native files change, so the pull request runs the native release builds.

## To check on staging

Install the app anew and open it, close it and open it again, open it by night, open it from a notification, and open it with no connection.

## Notes for the next session

- iOS cannot be run on the owner's computer: its launch screen is only built by CI, and said so in the report.
- Left out on purpose: turning wheels (the fox and his scooter are one drawing), sound, and the captain and restaurant apps.
