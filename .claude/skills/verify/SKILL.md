---
name: verify
description: Run FOX DROP on this machine and use it as a person would, to see a change work outside its tests. Use before calling a server, panel or portal change done when someone could see or feel it, when asked to run, open, try or screenshot the panel or the portal, or to place a test order end to end («شغّل المشروع», «جرّبه فعليًا», «تأكد أنه يعمل»).
---

# Run it and use it

Tests prove the parts; this proves a person can use the result. It replaces no check of workflow §5. Skip it for docs, types, tests and tooling.

## 1. Start

`node scripts/local-run.mjs up` (Docker running, `pnpm install` done; about 25 s, 90 s the first time) builds the server and starts everything with test data: the services, `api`, `worker`, `dispatcher`, the panel and the portal. It has its own Compose project (`fox-drop-local`), ports and volumes, so the development data and other projects' containers are untouched. It reads `.env.example`, never `.env`.

- Panel http://localhost:5173, portal http://localhost:5174, API http://127.0.0.1:13000/v1/.
- The web apps reload an edit by themselves. After a server change run `up` again; the data stays. One run per machine: `up` in another worktree replaces this one, and `cycle` then refuses to answer for the wrong code.
- «ports in use»: something else holds the port. Find out what it is and leave it alone unless this session started it.

## 2. Use what changed

Go through the changed screen or route yourself, in the browser pane, and look at the result:

- **Panel:** `node scripts/local-run.mjs login` prints the test owner's email, password and a code that lasts up to 30 s and works once. Type them at once. After each page load the panel shows only a button until one click allows its alert sounds.
- **Portal:** ask for a code in the page for `0900000001` (the demo restaurant's owner), then read it with `node scripts/local-run.mjs codes`. A number gets one code a minute, 3 an hour and 6 a day: keep the session.
- **The customer app:** `node scripts/local-run.mjs phone` (in the background: a build takes minutes the first time) starts an Android emulator, builds and installs the app and opens it in Azaz; run it again after an edit. `--avd=<name>` picks another emulator, which it then keeps using; `down` leaves the emulator open. `shot` saves a picture of the screen and prints its path; `ui` lists the texts on it with where to tap, and the command that taps. A guest signs in with any mobile; `codes` prints its code. Checkout says «الضغط عالٍ» until a captain is on duty: `on-duty` keeps the demo captain online with a fresh position until `cycle`, `up` or `down`.
- **A screen's states:** `node scripts/local-run.mjs pictures <screen>` draws every state and movement of a screen from its layout tests in about a minute, on no phone and without `up`: one sheet (day, night, 360×640 at 130% text) and the frames of each movement, in `.claude/state/pictures/<screen>/`. `node scripts/local-run.mjs window` opens the app on this computer for the owner to try. Never write a picture or phone script of your own: add the state to the layout test. How: `references/phone-screens.md`. How far to go:

  | The change                                       | Pictures                                                     | On a phone                                                |
  | ------------------------------------------------ | ------------------------------------------------------------ | --------------------------------------------------------- |
  | A new or redesigned screen                       | every state and movement: `pictures <screen>`                | in its last slice only: the whole list, and one measuring |
  | A slice of it before the last                    | what it builds: `pictures <screen> <state> <movement>`       | nothing: it writes "The phone's list" (workflow §5)       |
  | A fix of a finished screen                       | only what it changes: `pictures <screen> <state> <movement>` | only for what a picture cannot show                       |
  | Nothing a phone shows (server, web, tests, docs) | nothing                                                      | nothing                                                   |

- **The other apps' routes:** the captain and restaurant apps have no sign-in screen yet, so their side runs over HTTP, as `cycle` does. Copy a call from `scripts/local-run.mjs` for a route it does not cover.
- **An order:** `node scripts/local-run.mjs cycle` takes one from the quote to the door as all four parties, checks two requests that must be refused, compares the ledger with AP §8.4, waits for the worker to relay its events and hands the captain's cash in at the desk. Run it for any change to ordering, captains, merchants, settings or money. It assigns the captain by hand, so a change to automatic dispatch, a timer or real time needs its own steps. It leaves a delivered order to look at.

For each change try the case that should work, one that should be refused, and the empty state when a screen has one. Then read the console, and `node scripts/local-run.mjs status`; the logs are in `<git dir>/local-run/*.log`. Expected there: `ECONNREFUSED 127.0.0.1:5001–5004` (OSRM is not started, so distances are the straight line × 1.3) and `push is not configured`.

## 3. Finish

- A failure is a finding: fix the cause, add the test that would have caught it, and run the same steps again.
- Report what was used and what was seen (a screenshot for a screen, the `cycle` output for an order), and name what was not tried.
- `node scripts/local-run.mjs down` when done. `down --wipe` also deletes this run's data: use it for a clean start, such as after a `cycle` that stopped halfway and left the demo captain with an order.

Not covered: automatic dispatch, timers running out, the captain and restaurant apps' screens, WhatsApp and push delivery, maps and real road distances, and anything only staging has (nginx, its Content-Security-Policy, backups).
