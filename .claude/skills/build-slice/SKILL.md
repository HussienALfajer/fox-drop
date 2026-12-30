---
name: build-slice
description: Build one planned FOX DROP slice from its slice file in one session, test-first and layer by layer, to a pull request with auto-merge. Use when asked to build, start or continue a roadmap slice such as "2.40" or "the next slice".
argument-hint: '<slice id or slice file path>'
---

# Build one slice

Input: the slice, such as `1.14h`, or its file `docs/slices/<id>-<name>.md`. The process is `docs/process/development-workflow.md` §3; this is its build step.

## 1. Start

- Read the slice file. If it does not exist, or has no plan yet, stop: the slice is planned first with `/slice-plan` in a fresh session in plan mode. Note the time: the evidence says how long the slice took (workflow §3.1).
- `git fetch`, then `git status`. Switch to the branch the file names if it exists on `origin` (pull it), or create it from an up-to-date `origin/main`.
- Read the spec and architecture sections the file cites and their definition of done; for what a feature already does and why, grep the folder's `docs/code/<folder path>.md`. Build only what the cited sections say.
- The first slice of a phone app's screen: "The phone's list" of the screen before it is closed (workflow §5; what is left of one is in `docs/backlog.md`). If not, stop and tell the owner what is left. The last slice of a screen: try what its list calls unknown on the phone now, before building.
- Restate the goal and the tier to the owner in one line. The tier sets the effort (§2 of the workflow): T0 high or xhigh, T1 medium (high for tricky logic), T2 medium or low.

## 2. Red phase: the tests first

- Write `.claude/state/red-phase` (empty) with the Write tool: the Stop hook skips its light check while it exists.
- Write the failing tests the plan lists (for domain rules, order states, timers and money always) and run each test file on its own to see each fail for the right reason.
- List their paths in `.claude/state/locked-tests.txt`, one per line: the edit guard then refuses changes to them. If a locked test turns out wrong, stop and ask the owner.
- Delete `.claude/state/red-phase`.

## 3. Build layer by layer

In the plan's order: database and server module → routes, contract and generated clients (`pnpm generate:api`) → web (the panel and portal) → Flutter (the apps) → end-to-end. While building, run only the test files of what is being edited; the Stop hook checks the format and lint of the edited files by itself. `dart analyze --fatal-infos` runs once for each package before a checkpoint, not after each edit. A screen of the customer app is looked at as it grows with `pictures <screen> <state>`, never on the emulator. Send independent tool calls together in one message; change an existing file with Edit, never a rewrite with Write; search a log or a long output with Grep, never read it whole. At each checkpoint of the plan:

- the test files of what it changed pass. **T0 only:** run the check of §4 too, after each finished layer;
- update the slice file's "Stopped at" line, commit (Conventional Commits, the slice ID in the scope, the body says what and why; generated files in a commit of their own), then push once.

At a third compaction with building still left, stop at the next green checkpoint, tell the owner and plan the rest as a slice (workflow §3.1).

**The check,** once per slice (§4): `node scripts/verify.mjs --changed > .claude/state/verify.log 2>&1` in a Bash call with `run_in_background: true`, and go on with work that does not depend on it; you are told when it exits. It does the rest by itself (workflow §5): parallel parts, skips what passed unchanged, waits for the lock, one line per step, each step's whole output under `<git dir>/verify-runs/`. Grep the log for the failing steps. Never run it in the foreground, never pipe it into `tail`, never poll it, never start a second run for a docs-only edit. Fix at the root and run it again until it passes.

In the same slice: a rule an agent editing a folder would get wrong goes in that folder's `CLAUDE.md` (at most 4 KB; `pnpm verify` checks), a rule a machine can check goes in a test or a lint rule, and what the slice built, decided or left out goes in the folder's `docs/code/<folder path>.md`.

## 4. Before the pull request

In this order, so that the check runs once:

- For screens: when the whole slice is built, look at each state in Arabic, right to left, in one round (workflow §6 says which states, and what to do when one cannot be rendered). A web app's in the browser. The customer app's with `node scripts/local-run.mjs pictures <screen>`, drawn from the screen's layout tests (`.claude/skills/verify/references/phone-screens.md`; the table in the verify skill says how far), never a script of the slice's own. Give them to the `critic` agent with the spec sections and their definition-of-done items as what it is judged on; fix the real findings.
- For a screen of the customer app, the phone comes in its last slice only (workflow §5, no exception):
  - **A slice before the last:** no phone and no emulator. Write what is to be tried there under "The phone's list" in the last slice's file: each point with what to do and what should be seen, and "unknown" beside what might fail.
  - **The last slice,** once, after those fixes: one build (`local-run.mjs profile`) on the owner's phone, the walk through the whole list, and the movements measured (`phone-screens.md`), with what was seen beside each point and the table in the slice file. A point that could not be tried goes to the owner by name, and to `docs/backlog.md` if they let the slice merge without it.
- `node scripts/verify.mjs --changed` passes on that tree (in the background, as in §3). Nothing else that CI runs is run here; CI is the gate (everything on main).
- Write the evidence into the slice file: the commands and their summary lines, what the owner can try, and what the slice took (working time without the waits for the owner, and compactions). Fill "Before deploying" and "To check on staging".
- Review by tier (workflow §6): the `reviewer` agent with the branch, the slice file and the tier in its prompt, and the Agent tool's `effort` set to `medium` for T2 and T1 or `high` for T0 (it applies `REVIEW.md` from `origin/main`); for T0 also the `security-reviewer`, in the same message. Fix every blocking and should-fix finding and run the check again (§3); send the fixes' diff to the same reviewer (SendMessage) for the next round. After three rounds with a blocking finding still open, stop and ask the owner. Non-blocking findings go to `docs/backlog.md` with their source.

## 5. Pull request

- Empty `.claude/state/locked-tests.txt`.
- Mark the slice `[x]` in `docs/roadmap.md`, set the slice file's status to Done, and commit. These land with the merge; never write that the slice was merged or is on `main` before it is.
- `gh pr create --base main`: `## Summary` (what and why, the slice file, the spec sections, the tier), `## Test plan` (the evidence and what the owner can try), and `## Checks changed` when it touches `ci.yml`, `scripts/verify.mjs` or `REVIEW.md`. A pull request opened earlier for CI on a checkpoint is a draft (`--draft`) without auto-merge; now `gh pr ready` it.
- Only now: auto-merge with squash (`gh pr merge --auto --squash --delete-branch`) and the app's Auto-fix. If CI fails, fix the cause on the branch and push once; never skip or silence a check.

## 6. Report

In the format of "Reporting" in the root `CLAUDE.md`. Under «ما المطلوب منك», the slice's acceptance steps as numbered steps to run after the merge (a slice before the last of a phone app's screen has none on the phone: say that they come with the last one, and name it); under «الخطوة التالية», the next slice from `docs/roadmap.md`: whether its slice file exists (else `/slice-plan` first, in plan mode), its tier and effort, and its first message, such as `/build-slice 2.41`.

If the session ends with work open instead: update "Stopped at" and "Notes for the next session" in the slice file, commit what is green and push once; a pull request, if one is open, stays a draft.
