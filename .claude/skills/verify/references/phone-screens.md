# Looking at the phone apps' screens on the emulator

What cost D.18d (2026-12-28) about 30 of its 110 minutes, as rules. The commands (`phone`, `shot`, `ui`) are in the skill; this is how to use them without losing time.

## Before the first picture

- **One emulator.** Look at the open ones (`adb devices`). A second one that this session did not start belongs to someone: ask the owner to close it, never close it yourself.
- **Check its memory** (`adb -s <serial> shell cat /proc/meminfo`). Under about 300 MB available, reboot it first: with 78 MB the app took 36 s to start, and every script timed out on a white screen that looked like a fault of the app.
- **List the states and what brings each one,** from the code: what the app keeps, for how long and for which place. The app may be right to show something else than you expect.

## A state that does not appear

- **After the first failed attempt, read the code that decides it,** before a second attempt with another wait. D.18d tried the loading state many times with longer waits, while `browseCacheRadiusMetres` said why: a kept list still serves a place less than 1 km away.
- **Wait for an event, not for a time:** the request in the server's log, or a text on the screen. A fixed wait is too short on a slow start, and gives a picture of the wrong moment that looks real.
- **Open every picture before going on.** Compare its time with the build's: a script that stopped leaves the old picture in its place.

## The order

1. Day, normal size, every state. Fix what they show.
2. The movements, recorded, since pictures miss them: a page that jumps, scenery that stays away, a card that is blank for a moment.
3. The last build, then night and the short phone (360×640 at 130%) once. Pictures taken before a fix are taken again, or named as older in the report.
4. The `critic`, on pictures of that one build.

## Measuring the movements

Pictures and recordings do not show a late frame, and an emulator's times say nothing of a phone. The customer app's new or changed screens are measured on the owner's phone, in a profile build:

1. Add the screen's presses to `scripts/smoothness/flows.mjs`, and its data to `answers.mjs` when the screen needs more. Never a press that leaves the app or asks for a permission.
2. `node scripts/local-run.mjs up`, then the build and the command at the top of `scripts/smoothness/measure.mjs`. The build is `com.foxdrop.customer.dev`: the staging apps and the phone's settings are left alone. Sign in once by hand, after `adb reverse tcp:13000 tcp:13000`; a measurement ends with that reverse removed.
3. Put the table in the slice file. Over the target (3% late, or a frame over 16.7 ms after the screen's first) needs a fix or a reason beside its row. Two runs of one build differ by about 5 points on a page's opening: a smaller difference is not a result.

## Large text

Android 14 and later enlarge text on a curve, and the tests' scale is linear: a layout can pass at 130% in the tests and overflow on the phone. A height counted from text goes through `lineHeight` (`docs/code/apps/customer.md`), and its test uses Android's table (`home_full_layout_test.dart`).
