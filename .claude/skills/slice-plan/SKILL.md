---
name: slice-plan
description: Split a phase, a spec section or a feature of FOX DROP into vertical slices (one session and one pull request each), give each a risk tier, write one slice file per slice with a layered, test-first plan, and get the owner's approval. Use in plan mode in a fresh session before building anything.
argument-hint: '<phase, spec section or feature>'
effort: high
---

# Plan vertical slices

Input: what to plan, such as "Phase 2", "2.3" or a spec section like "RA §9 Menu". Run in a fresh session in plan mode (`docs/process/development-workflow.md` §3).

## 1. Read

- `docs/README.md`, then `docs/roadmap.md` for the phase and what is already done.
- The spec sections in scope, their definition of done (the last numbered section of each spec), and the domain and architecture sections they cite. A feature with no written spec gets one first with `/spec`.
- The code that already exists for this scope: grep `docs/code/<folder path>.md` and `docs/backlog.md` for it.
- Every open item the scope touches (`docs/open-questions.md`). Never guess one: ask the owner.

## 2. Split

A slice is one pull request that one session can finish. It:

- delivers one behaviour through every layer it touches (database, server module, API contract and generated clients, real-time events, each app screen that shows it, tests), so it can be tried end to end;
- names the spec sections it implements and the definition-of-done items it closes;
- states how it is verified: the tests and, for screens, what the owner can try;
- leaves `main` working;
- has the size of `docs/process/development-workflow.md` §3.1: a whole screen or behaviour the owner accepts at one time.

Start from one slice and split it only for a reason of §3.1: a T0 area, a part built at the same time, a decision or unknown that stops the rest, or a size expected to pass two compactions. Never a slice of parts alone: a component is built with the first screen that uses it. Estimate the time and the compactions from what built slices took (their evidence), and write them with the reason for each split in the plan. List every file the slice creates or changes by hand (generated files and images apart), to keep slices apart: their number is no limit. No two slices in flight on the same hand-written file or dependency (name the files so parallel slices can be checked); a new dependency's version is pinned once, in the slice that adds it.

Order the slices by dependency, then by risk: the money flows, the order state machine, timers and dispatch come before screens that only display data. Schema and API-contract changes are serialised. A screen comes after the API it uses.

A phone app's screen is tried on a phone in its last slice only (workflow §5, no exception). Write "The phone's list" in that slice's file with what the plan already knows is to be tried, what is unknown there first, and count its time: a build of 6 to 9 minutes for what is unknown and another at the end, the walk, the measuring. In the slices before it plan no phone and no emulator, and put what might fail on a phone behind one widget.

Give each slice a tier (`docs/process/development-workflow.md` §2): **T0** money, ledger, order states and timers, auth, migrations, secrets, deploy and CI; **T1** domain services, routes, contracts; **T2** UI, docs, tests.

## 3. Write the slice files

For each slice copy `docs/slices/_template.md` to `docs/slices/<id>-<kebab-title>.md` and fill it in: goal, tier, branch (`feat/`, `fix/`, `test/`, `chore/` plus a topic), cited spec sections and definition-of-done items, the plan by layer, the tests written first mapped to the definition of done, and the checkpoints of a large slice. Point to spec lines instead of copying them.

## 4. Present and stop

A T0 slice's plan is critiqued first, in this session: start a fresh `reviewer` agent (effort `high`) with the slice file and the spec sections, asked to refute the plan and not to review a branch: rules missed, wrong order, an untested case, a size over the limit. Fix what is real, write its findings and what became of each into the slice file, and tell the owner in one line what it changed.

Show the owner, in Arabic: the slices in order (one line each: what it delivers, its tier, its expected time, what the owner can try), and the open items that need an answer. Wait for approval or changes.

## 5. Record

After approval: add the slices to the phase in `docs/roadmap.md`, one line each, marked `[ ]`; commit the slice files and the roadmap on a `docs/` branch; open the pull request with auto-merge (squash) and Auto-fix as in the root `CLAUDE.md`.
