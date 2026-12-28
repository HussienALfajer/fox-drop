# Looking at the customer app's screens

`node scripts/local-run.mjs screens <screen> [<state or movement>…]` does the work, in the background with its output in a log: it opens the emulator, builds (a debug build for that one phone, and none when no file of the app changed), signs in to made-up answers, and says for each state how long it took or what was on the screen instead. The home's 22 states in all three looks and its 3 movements took 18 minutes. A profile build is for measuring alone: six of them for pictures cost D.19b 40 minutes.

## A slice's states

- A screen is one file, `scripts/screens/<screen>.mjs`; `home.mjs` is the example and the top of `run.mjs` names the fields. List the states from the spec and the code, and what brings each one: an answer (delay, failure, no connection, a changed body) or a step.
- `shows` is a text that only this state has. A name that is on the screen anyway passes on the wrong moment.
- New data goes in `scripts/smoothness/answers.mjs`, which the measuring uses too. The command names the requests no answer is written for.
- Nothing waits for a time: a step waits for a text, for the screen to stand still, or for a request (`steps.mjs`).

## The order

1. `--modes=day`, every state, and the movements. Fix what they show.
2. The whole command once, on the last build. Open the sheet and each movement: a page that jumps, a card that is blank for a moment.
3. The `critic`, on those pictures.

After a fix, only the states it changes: a run replaces the pictures of the screen, so copy the sheet first when both are needed.

## When a state does not come

- Read the code that decides it before a second try. The app may be right: D.18d tried the loading state many times, while `browseCacheRadiusMetres` said why (a kept list still serves a place less than 1 km away).
- Everything fails, «the app is not in front», or the app takes half a minute to start instead of 6 s: an emulator that this session started has tired (after an hour of work, or under about 300 MB available in its `/proc/meminfo`). `adb -s <serial> reboot`, and run the failed states again.
- Another emulator that this session did not start belongs to someone: never close it, ask the owner.
- `phone`, `shot` and `ui` are for looking around by hand, against the real local server. Do not run them while `screens` runs: the phone reads its texts for one program at a time.

A real phone only when the owner names its serial: `--serial=<serial>`. Its settings and its session stay as they are: sign in on it by hand first. There is one mode, and the states that need the app signed out or with nothing kept are skipped. The debug build takes the place of a profile build there: build that again before measuring.

## Measuring the movements

Pictures and recordings do not show a late frame, and an emulator's times say nothing of a phone. The customer app's new or changed screens are measured on the owner's phone, in a profile build:

1. Add the screen's presses to `scripts/smoothness/flows.mjs`, and its data to `answers.mjs` when the screen needs more. Never a press that leaves the app or asks for a permission.
2. `node scripts/local-run.mjs up`, then the build and the command at the top of `scripts/smoothness/measure.mjs`. The build is `com.foxdrop.customer.dev`: the staging apps and the phone's settings are left alone. Sign in once by hand, after `adb reverse tcp:13000 tcp:13000`; a measurement ends with that reverse removed.
3. Put the table in the slice file. Over the target (3% late, or a frame over 16.7 ms after the screen's first) needs a fix or a reason beside its row. Two runs of one build differ by about 5 points on a page's opening: a smaller difference is not a result.

## Large text

Android 14 and later enlarge text on a curve, and the tests' scale is linear: a layout can pass at 130% in the tests and overflow on the phone. A height counted from text goes through `lineHeight` (`docs/code/apps/customer.md`), and its test uses Android's table (`home_full_layout_test.dart`).
