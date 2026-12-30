# Looking at the customer app's screens

From the quickest to the slowest; each shows what the one before cannot. None but `phone` needs Docker or `up`.

| Command (`node scripts/local-run.mjs …`) | What it is                                                            | When                                                  |
| ---------------------------------------- | --------------------------------------------------------------------- | ----------------------------------------------------- |
| `pictures <screen>`                      | every state and movement, drawn by the layout tests in 15 to 80 s     | while building, and for the `critic`                  |
| `window`                                 | the app itself in a window of this computer, each edit on it in 2–3 s | the owner tries it and dictates small changes         |
| the owner's phone, or `screens <screen>` | what only Android shows                                               | in the screen's last slice: one walk, never per state |

## Pictures

`pictures <screen> [<state or movement>…]` runs `apps/customer/test/<screen>*_layout_test.dart` and leaves in `.claude/state/pictures/<screen>/`: `sheet.png` (every state by day and by night at 390×844, and at 360×640 with 130% text), each state alone, and `film-<movement>-<n>.png`, the movement frame by frame with its milliseconds.

- **The layout tests are the one list of a screen's states.** A state is the test «<state>, <size>» that ends with `await picture(tester, '<state>')`; a movement is `film(tester, '<name>', (frame) => …)`; the phone and its keyboard are `showPhone` and `showKeyboard` (`test/pictures.dart`; `restaurant_layout_test.dart` is the example). List the states from the spec and the code before building the screen: each is a test of its layout and a picture at once.
- **What arrives late is a movement too.** Each read of the screen that can answer after the rest is on it (the categories, a quote) has a film of its answer coming, as `the categories come` of the home: a state is drawn at rest, so it never shows a page that jumps.
- A film goes on until the app rests, for one second at most after its `lasts` (give a longer movement its own), and checks every frame for an error in every run of the tests. While drawing, a frame that is unlike both its neighbours is marked red and named after «LOOK AT»: open that strip.
- Open the sheet and every strip, fix what they show, and draw again only the states named. Then the `critic`, on those pictures.
- They match the emulator to within 1% of the points (12 states of the restaurant's page, 2026-12-29). They cannot show: the phone's own keyboard, permission questions and share sheets, the map, the back gesture, the launch screen, vibration, and whether a frame is late.

## The window

`window`, in the background, opens the customer app beside the owner's other windows (Windows only; three minutes the first time, a little over one after that), signed in, with the made-up answers of `scripts/smoothness/answers.mjs`; the mouse is a finger. An edit under `apps/customer/lib` or `packages/*/lib` is on it by itself; a wrong one is named in the output. The owner closes it, and the command ends.

## On the phone, in the last slice

Only in the last slice of the screen (workflow §5), so that the owner's phone is free through the others:

1. **At its start,** what "The phone's list" calls unknown, on a build of what is merged.
2. **On its last build,** one walk through the whole list, for what the pictures cannot show (above), while the movements are measured.

Build first, then ask the owner to unlock the phone and leave it. Without a phone: ask the owner, and with their word the few states that need Android, on the emulator, `screens <screen> <state>…`, in the background.

- `scripts/screens/<screen>.mjs` holds the emulator's states (home, restaurant, opening); the top of `run.mjs` names the fields. A new screen gets no file there unless it has a state only Android shows.
- When a state does not come, read the code that decides it before a second try: the app may be right. D.18d tried the loading state many times, while `browseCacheRadiusMetres` said why.
- Everything fails, «the app is not in front», or the app takes half a minute to start instead of 6 s: an emulator that this session started has tired. `adb -s <serial> reboot`, and run the failed states again. Another emulator belongs to someone: never close it, ask the owner.
- `phone`, `shot` and `ui` are for looking around by hand, against the real local server; not while `screens` runs.
- A real phone only when the owner names its serial: `--serial=<serial>`. Its settings and its session stay as they are: sign in on it by hand first. There is one mode, and the states that need the app signed out are skipped. The debug build takes the place of the profile build there.

## Measuring the movements

Pictures do not show a late frame, and an emulator's times say nothing of a phone. A new or changed screen is measured on the owner's phone, once, on the last build of its last slice:

1. Add the screen's presses to `scripts/smoothness/flows.mjs`, and its data to `answers.mjs` when the screen needs more. Never a press that leaves the app or asks for a permission.
2. `node scripts/local-run.mjs up`, then `node scripts/local-run.mjs profile --serial=<serial>` (in the background; it builds nothing when no file of the app changed) and the command at the top of `scripts/smoothness/measure.mjs`. The build is `com.foxdrop.customer.dev`: the staging apps and the phone's settings are left alone. Sign in once by hand, after `adb reverse tcp:13000 tcp:13000`; a measurement ends with that reverse removed.
3. Put the table in the slice file. Over the target (3% late, or a frame over 16.7 ms after the screen's first) needs a fix or a reason beside its row, and one more build for all the fixes together. Two runs of one build differ by about 5 points on a page's opening: a smaller difference is not a result.

## Large text

Android 14 and later enlarge text on a curve, and the tests' scale is linear: a layout can pass at 130% in the tests and overflow on the phone. The pictures use Android's curve. A height counted from text goes through `lineHeight` (`docs/code/apps/customer.md`), and its test uses Android's table (`home_full_layout_test.dart`).
