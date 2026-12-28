# Development workflow

Status: Accepted (owner, 2026-11-23) · Owner: product owner

How FOX DROP is built: almost all code is written by Claude Code under the owner's direction. This document is the operating model every session follows: risk tiers, the slice loop, verification, review, pull requests, instruction files and the Claude Code configuration. It is modelled on the owner's Shifa project; five FOX DROP pieces that measurably sped work up stay (§5, §8).

## 1. Principles

1. **Harness over prompt.** Rules that must never break are enforced by hooks, tests, lint rules and CI, not by prose. A written rule ignored twice becomes a hook or a test.
2. **Verify with evidence.** Every change is proven by a check that passes or fails; the command and its result are the evidence. "Done" without evidence is not done.
3. **Specs first.** The specs under `docs/product/` and `docs/domain/` are the source of truth. No feature code without a spec section and its definition of done; a feature beyond them gets one with `/spec`. Never guess an open item: ask the owner.
4. **Small slices.** One slice per session, one slice per pull request, sized by §3.1.
5. **Independent review.** The session that wrote the code never approves it: a fresh-context `reviewer` checks it against the slice file and the specs.
6. **Compounding.** A correction made twice becomes a rule, a skill, a hook or a test. A bug found after a merge becomes a `REVIEW.md` item or a test in its fix's pull request.

## 2. Risk tiers

Every slice and every pull request carries a tier. The tier sets the effort and the review.

| Tier          | Areas                                                                                                | Effort                         | Review                                                                                            |
| ------------- | ---------------------------------------------------------------------------------------------------- | ------------------------------ | ------------------------------------------------------------------------------------------------- |
| T0 critical   | Money and the ledger, order states and timers, auth and sessions, migrations, secrets, deploy and CI | high or xhigh                  | `reviewer` at high, full list, + `security-reviewer`                                              |
| T1 core       | Domain services, routes, API contracts                                                               | medium (high for tricky logic) | `reviewer` at medium, full list                                                                   |
| T2 peripheral | UI, docs, tests                                                                                      | medium or low                  | `reviewer` at medium, short list, for code; none for docs only; `critic` for what people see (§6) |

How the calling session passes the tier and the effort is §6. Branch protection and green CI are the gate. The owner may read any pull request before CI finishes.

## 3. The slice loop

1. **Spec** (only for features the written specs do not cover): `/spec` interviews the owner with recommended options and writes the spec sections with a definition of done. The owner approves.
2. **Plan:** a fresh session in plan mode runs `/slice-plan`: the split into slices, a tier each, one file each in [`docs/slices/`](../slices/README.md) with the plan by layer and the tests written first, each sized by §3.1. A T0 plan is critiqued by a fresh `reviewer` agent inside the planning session before the owner sees it (owner, 2026-12-25; a separate session before). The owner approves.
3. **Build:** one session runs `/build-slice` from the slice file: the red phase (failing tests, then locked), then layer by layer (database and server → contract and clients → web → Flutter → end-to-end), a commit at each green checkpoint: the test files of what was built pass, and for T0 `node scripts/verify.mjs --changed` too (§5).
4. **Verify:** `node scripts/verify.mjs --changed` passes on the final tree; screens are run in Arabic, right to left. The evidence goes into the slice file.
5. **Review** by tier (§6); real findings fixed, non-blocking ones to [`backlog.md`](../backlog.md).
6. **Pull request:** one slice, the slice file and spec sections linked, the evidence, the tier; a draft until the slice is complete, then auto-merge (squash) and Auto-fix (§6).
7. **Close:** the roadmap line `[x]`, the slice file Done, `docs/code` notes current, the owner report (root `CLAUDE.md`, Reporting).

### 3.1 Slice size

A slice is a whole screen or a whole behaviour that the owner accepts at one time (owner, 2026-12-28; before that at most 25 files, which did not follow the work). Keeping work together is the default. It is split only for one of four reasons:

1. **A T0 area** (§2) gets a slice of its own, apart from the screens that show it.
2. **A part that can be built at the same time** as the rest, such as the server in the cloud while a screen is built locally. The server and its contract merge first, and `main` works after each merge.
3. **A decision or a technical unknown** that stops the rest. An unknown that does not is tried first, inside the slice.
4. **A size expected to pass two compactions** of the session's context. A slice already built is the measure: D.14 took 48 minutes and no compaction, D.17 (one screen with its components) 166 minutes and three.

So:

- A shared component, an icon or a drawing is built in the first slice whose screen uses it, never in a slice of parts.
- Small fixes that share their code and their check are one slice: every slice repeats the final check, the reviews, the emulator and CI.
- The plan still names every file changed by hand, to keep parallel slices apart (§7). Their number is no limit.
- The plan states the expected time and compactions, and the slice file's evidence the real ones, so that the next plan is measured against them.
- At a third compaction with building still left, the session stops at its next green checkpoint, says so to the owner and plans the rest as a slice.

Measured on 2026-12-28 over six build sessions (about 11 hours without the long pauses): tests, the emulator, commands and waiting for them took about 60%, the model's own work 26%. Hence one full check for each slice (§5) and one round of pictures (§6).

## 4. Definition of done

- Every definition-of-done item the slice closes is met and proven by a test or a staging demonstration.
- `--changed` green locally; CI's full check green; no new lint suppression without a written reason.
- Money: integer minor units, balances only through the ledger, every journal balanced per currency, repeated requests and timer jobs post once.
- UI: Arabic right to left, start and end, strings in translation files.
- No secrets or real personal data in code, fixtures, logs or screenshots.
- `docs/code/<folder path>.md`, folder `CLAUDE.md` files and the slice file updated; the roadmap line ticked.

## 5. Verification

- `pnpm verify` is the whole check; `node scripts/verify.mjs --changed` runs only what the change since `origin/main` can break (the paths are classified by `scripts/classify-changes.mjs`, which CI uses too). CI runs as parallel jobs what a pull request can break and everything on `main`, and stays the gate. **Nothing runs here that CI runs on the same tree,** beyond the one `--changed` below (owner, 2026-12-28), also for a change to the checks themselves: CI then runs every job. A run longer than 30 minutes belongs to a night the owner names, and holds back no merge.
- **One full check per slice.** While building, the session runs only the test files of what it is editing. `--changed` runs once, on the finished slice before its review, and again only after a change of code, such as the review's fixes. A T0 slice runs it after each finished layer too. It is a Bash call with `run_in_background: true` and its output redirected to a log file; Claude Code says when it exits, and the session goes on meanwhile with work that does not depend on it. Never in the foreground (the Bash tool moves a command to the background after 180 s), never piped into `tail`, never polled, never a second run for a docs-only edit.
- **Checks sized to the change.** A change of at most three hand-written code files (tests, docs and generated files apart) that touches no T0 area (§2) runs the test files that cover it (failing first where a test is new) until they pass, then `--changed` on the final tree, and no other check; the review and the critic of §6 still apply. At every size, a check that passed is not run again on the same tree, and there is no benchmark, comparison of old with new or extra exploratory run unless the owner asks. A T0 change, a migration and a bug that is hard to reproduce are checked as deeply as they need. When the owner says more changes are coming, each is applied without a check or a pull request and the reply says the checks are pending; they run once when the owner says the batch is done. (Measured 2026-11-24 to 2026-12-22: the 13 sessions that changed one to three code files ran `--changed` 33 times.)
- `--changed` needs no help: it runs the format checks and the contract first, then the TypeScript, server and Dart parts at the same time; it skips a server, Dart or contract step whose inputs are unchanged since it last passed, and Turborepo replays the builds and tests whose inputs did not change (`--fresh` runs everything again); a Markdown-only change runs the format checks alone. It prints one line per step and a final table; it writes each step's whole output to `<git dir>/verify-runs/<time>/`, and when a step fails the other parts still finish and the failure is printed cut to what failed. The session reads the log with Grep or a ranged Read, never whole.
- One check at a time in a folder: `verify.mjs` takes a lock in the folder's git directory; a second check waits for it, up to 20 minutes (`--no-wait` exits with 3 instead), so a session never writes a sleep loop on the lock.
- A passing `--changed` or full run records the tree (`scripts/green-tree.mjs`); the Stop hook says once per tree when the full check has not run on it.
- The Stop hook checks only the files the session edited since its last pass, in seconds: Prettier, the pinned `dart format` and ESLint per package. It never runs tests, builds, type checks or analyzers, and an untracked file nobody edited through the tools never starts it.
- CI's filters skip all but Prettier and the instruction size check for a change of Markdown and `docs/` only (only the spec files a test reads count as code: `SPEC_FILES_READ_BY_TESTS` in `scripts/classify-changes.mjs`), and the Dart and Flutter parts for a change without Dart. On a pull request (owner, 2026-11-27) the `lint` and `e2e` jobs run only for a TypeScript change, the server's shards only for a change its tests read and the contract for any server change or what builds the Dart client (`ciJobs`), and Turborepo checks only the affected packages (`verify.mjs lint|e2e --affected=<base>`: `...[base]` plus each package whose `turbo.json` task reads a changed file outside it, `turboScope`; every package for a root manifest, lock, shared configuration or root script). On `main`, and for a change to the check engine (`CHECK_ENGINE`: `ci.yml`, `turbo.json`, `verify.mjs` and its scripts), every job runs on every package, forced, as before: what a pull request's narrower run misses, main catches.
- `pnpm generate:api` skips its Dart half (the Java generator, `build_runner`, `dart format`) outside CI when the OpenAPI document and everything that builds the client are as its last full run in that checkout left them (`DART_CLIENT_INPUTS`); `--force` and CI always run it.
- **Use it, too.** A change someone could see or feel in the server, the panel or the portal is run and used once before it is called done: the `/verify` skill (`node scripts/local-run.mjs`: its own Compose project, ports and data) starts the whole system and takes an order through its cycle with its ledger checked. A screen of the customer app goes through `local-run.mjs screens`, as far as the skill's table says for the change. Once means on the finished change, before its pull request: not before each commit, which Claude Code's own shell instructions ask for. It replaces no check above.
- Money has property tests with fast-check (every journal balances per currency, rounding round-trips, a repeated request or timer job posts once); new money rules extend them.

## 6. Pull requests

- Branch from `main` as `feat/`, `fix/`, `docs/`, `chore/`, `refactor/` or `test/` plus a topic. Conventional Commits; the body says what and why.
- The body has `## Summary` and `## Test plan`, and `## Checks changed` when the change touches `ci.yml`, `scripts/verify.mjs` or `REVIEW.md`.
- **Decisions travel with their work** (owner, 2026-12-25). A decision or an approval is committed on the branch of the work it belongs to and merges with it, never in a pull request of its own per approval. A documentation-only pull request is for a plan, a spec, or the decisions of a session collected at its end, one per session; and for a decision another session needs on `main` first. (Measured 2026-11-22 to 2026-12-25: 110 of 247 merged pull requests were documentation only.)
- **Draft until complete.** A pull request opened before its slice is complete is a draft (`gh pr create --draft`) without auto-merge. When the slice is complete and reviewed: `gh pr ready`, then auto-merge with squash (`gh pr merge --auto --squash --delete-branch`) and Auto-fix. The branch is deleted on merge (`git branch -D` locally, since a squash merge is not an ancestor).
- **Nothing pushed that is known to fail** (§5). A checkpoint of a T1 or T2 slice is green when the test files of what it changed pass; the full check comes with the finished slice. One push per green checkpoint: everything the checkpoint holds is committed first, then pushed once; never two pushes in a row, since each starts CI.
- **Honest records.** The slice file, the roadmap and the pull request state only what has happened: "merged" or "on `main`" is written after the merge, never ahead of it.
- **Review by tier** (§2). The calling session names the tier in the `reviewer` prompt and passes the effort as the Agent tool's `effort`: T2 `medium` (the short list), T1 `medium` (the full list), T0 `high` (the full list) with `security-reviewer` in parallel at its own `xhigh`. The session that wrote the code never approves it. `REVIEW.md` is read by the reviewer from `origin/main`, never from the branch under review.
- **Fresh eyes on what people see.** A new or changed screen, page, generated image or PDF, or a document written for someone other than the owner, is not shown as finished until the `critic` agent has looked at it. It gets the rendered result (in Arabic, right to left: every state the spec names for a new screen, the states a change touches for an existing one), the spec sections and what the result is judged on, never the session's own opinion of the work. Every state is captured in one round, once the whole screen is built, not state by state while building. Renders come from the running app or page and are saved in `.claude/state/`, never committed; no golden or screenshot test is added for them. A state that cannot be rendered in the session is named in the report as not checked; code is never sent in its place. The session checks each finding, fixes the real ones and sends the new render for a second round on the fixes alone: two rounds at most. The owner report says under «ما وجدته» what is still weak and what could not be checked. `reviewer` still reads the code. Not for what only sessions read (instruction files, slice files, internal scripts). (Measured 2026-11-24 to 2026-12-22: 15 of the 34 sessions that produced something to look at had no fresh-context critique.)

## 7. Working with Claude Code

- **Model and effort:** Opus 5.6 by default (the `opus` alias of `.claude/settings.json`), Fable 5.2 for long work that leads many agents or runs unattended (owner, 2026-12-22); chosen when the session starts. Effort levels do not carry over between models: a tier that proves slow or weak on a new model has its level tried again. Effort by tier (§2): `medium` by default (`.claude/settings.json`), `high` or `xhigh` for T0. Never switch the model in a session (it rewrites the prompt cache). `reviewer` runs on Opus at the effort its caller passes (§6), `security-reviewer` on Opus at xhigh.
- **Context:** one slice per session, `/clear` between tasks, plan mode for work across packages. Read files with Read and Grep a range at a time; an existing file is changed with Edit, never rewritten with Write; send independent tool calls together in one message (on 2026-11-25, 68% of requests carried a single call). Use subagents (the built-in `Explore`, `Plan` and `general-purpose`, and the project's `reviewer`, `security-reviewer` and `critic`) for independent review and noisy exploration; the session runs the check itself (§5).
- **Parallel work:** two or three sessions in separate git worktrees on independent slices; never two slices in flight on the same hand-written file or the same dependency (owner, 2026-11-26: the files, not the package; each slice file names its files, and append-only shared files such as an `index.ts` or a changelog are resolved when the second slice rebases, one merge at a time); schema and API-contract changes one at a time. A dependency's version is pinned once, in the slice that adds it; a later slice uses that pin. A worktree uses the main checkout's pinned Flutter: never `fvm install` or `fvm use` in one, and remove a worktree only after removing its `.fvm/flutter_sdk` link alone (Git Bash `rm -f <worktree>/.fvm/flutter_sdk`, PowerShell `cmd /c rmdir`), since `git worktree remove` follows the link and empties the shared SDK (2026-11-25); the shell guard refuses both.
- **Cloud sessions:** `scripts/cloud-setup.sh` is the setup script of the cloud environment (the owner pastes it into the environment's settings, and again after a change of the Node, pnpm or Flutter pin); a session there starts with `foxdrop-start`, as the SessionStart hook tells it.
- **Cloud or local** (owner, 2026-12-26): each task a report names under «الخطوة التالية» says where it runs, with the reason in a few words. «في السحابة» only when every step of it, its checks and its `/verify` included, is in the first list. One step from the second list, or one nobody has tried in the cloud, makes it «محليًا». The lists follow what a cloud session measured on 2026-12-26, one check of each kind; when a limit is lifted or a new one is met, they change in the same pull request.
  - **In the cloud:** docs, specs, slice plans and reviews; the server's code and its tests; the web apps' code and their browser tests; `/verify` with `scripts/local-run.mjs`, so a server, panel or portal change someone could see (§5); Dart logic, widget tests and `node scripts/verify.mjs`' format and lint parts. A cloud session has only what is pushed: a first message for it names no local file.
  - **Local:** a plain `docker compose up`, whose Garage needs IPv6 and the cloud's machine has none (`local-run.mjs` and the server's tests give it IPv4 addresses). A screen of a phone app, being designed or looked at on the emulator. Android and Windows builds outside CI. The brand fonts, Figma, Codex pictures, staging and `ssh`, the WhatsApp number and the owner's own trials. Work whose material is on this computer only: `.claude/state/`, Claude's memory, a branch not pushed.
- **The cleanup command** (owner, 2026-12-27): a report on work with a pull request ends with it under «التنظيف», one PowerShell line in its own code block, with the real number and branch: `if ((gh pr view <number> --json state -q .state) -eq 'MERGED') { git fetch --prune origin; git switch main; if ($?) { git pull --ff-only }; if ($?) { git branch -D <branch> } } else { 'Not merged yet' }`. A squash merge needs `-D`, so the line checks the merge first. `/sync` does the same for every branch at once. Without a pull request, the section is left out.

## 8. Instruction files

| File                                 | Budget         | Contains                                                                                                              |
| ------------------------------------ | -------------- | --------------------------------------------------------------------------------------------------------------------- |
| Root `CLAUDE.md`                     | ≤ 10 KB        | Where things are, commands, non-negotiables, how to work, hooks, reporting                                            |
| Folder `CLAUDE.md`                   | ≤ 4 KB         | The rules for working in that folder                                                                                  |
| `.claude/rules/*.md` (path-scoped)   | ≤ 4 KB         | Rules shared by several folders that one folder's `CLAUDE.md` cannot carry (the three Flutter apps, the two web apps) |
| `docs/code/<folder path>.md`         | none (grep it) | What each feature does, what was decided and why                                                                      |
| Skills (`.claude/skills/*/SKILL.md`) | short          | Procedures used sometimes                                                                                             |

`pnpm verify` checks the budgets. Write only what the code does not show; state each rule once and point to it.

## 9. Session protocol

- **Start:** read the slice file and the roadmap line; `git status` and the branch; restate the goal and the tier. For a task that is not a slice (not a question): one or two lines with the whole job as understood, what the result is judged on (from the specs and the owner's words; «احترافي» alone names no criterion, so the session names them) and how the session will check it itself; then start, without waiting for a confirmation.
- **During:** one commit and one push at each green checkpoint (§6); keep "Stopped at" current. One line before a stretch longer than a minute, and when a major part starts, the plan changes or something slow is launched: the owner interrupts when nothing shows.
- **Asking:** a turn never ends by asking whether to start or continue a step inside the task the owner asked for: a step that can be undone is done and reported. Work stops wherever a rule or a skill says to stop, ask or wait for approval (the root `CLAUDE.md` list, a spec or a plan waiting for approval, a wrong locked test, three failed attempts or review rounds), and for a real choice between alternatives the specs do not settle; what must be asked is asked together, in one card, the recommendation first. The next task named in the report is never started in the same session. (Measured 2026-11-24 to 2026-12-22: 71 of the owner's replies were only a go-ahead, the work idle until each came.)
- **End:** the slice file and roadmap updated; the pull request ready, with auto-merge and Auto-fix (§6); the owner report in Arabic. For a next task that is not a slice, the first message the report gives states the whole job, what the result is judged on and how the session checks itself, so the owner sends it as it is; a slice's stays `/build-slice <id>`. When that task's effort is at most this session's, the app's session card carries the same message, so the owner starts it with a click instead of copying it; a card cannot raise the effort, so a T0 task after a `medium` session is always started by hand. One card per next task, and a stale one is withdrawn.

## 10. Claude Code configuration

- **Settings** (`.claude/settings.json`): model `opus`, `effortLevel` `medium`; `permissions.allow` lists every built-in tool, with no deny list (the owner's decision, 2026-11-23: secret files are readable and editable; `.gitignore` keeps them out of git. Since 2026-11-27 the `format` job runs gitleaks, pinned by version and checksum, over every commit a pull request or a push to `main` adds (merge commits included), with `.gitleaks.toml` and no `.gitleaksignore`; it runs after the push, which has already published what it finds, so a hit means rotating the secret). `permissions.ask` asks the owner before `ssh`, `scp`, `sftp` and `rsync` in every permission mode: the owner's server also hosts live sites (2026-12-23). No sandbox: Windows with Git Bash. The permission mode is the owner's choice (reviewed on 2026-12-23 and kept); Claude never starts a session that skips permissions. The guards and that question are a net for mistakes, not a sandbox: they read the command's text, never what a script or a package does once it runs.
- **Boundaries** (owner, 2026-12-23):
  - **The project folder.** Nothing outside it is written, moved or deleted before the owner's yes, Claude's own memory and scratch folder included. Temporary files go to `.claude/state/` (ignored by Git). What the project's own commands write by themselves (package stores, build caches, a test's temporary folder) is not meant. The edit guard asks for Edit and Write; a shell command that writes outside is not caught, so the rule holds by itself there.
  - **Sources.** A colour, a font, a ratio, a rule or a decision comes from the repository or from the owner's message, never from a file elsewhere on the machine. What the repository lacks is asked.
  - **Figma** is not opened by any route (its connector, a skill, a browser, an export) unless the owner asks for it, for that task only. The connector's name differs per account, so its question sits in the owner's `.claude/settings.local.json`.
  - **The deleted design system** is not looked up anywhere (Git history, old pull requests, outside files or Figma) until the owner asks. Its icons are the one part brought back (2026-12-25, `docs/brand/icons.md`).
- **Hooks** (`.claude/hooks/`, policy in `lib/policy.mjs` with unit tests in `hooks.test.mjs`, run by `pnpm verify`; the guards fail closed):
  - `session-start.mjs`: puts the pinned Dart and Flutter first on PATH for the session's Bash commands (`CLAUDE_ENV_FILE`; PowerShell commands never get it, so the shell guard asks them for the prefix), and sends a cloud session to `foxdrop-start` (§7);
  - `guard-bash.mjs`: refuses shell writes into `apps/`, `packages/`, `scripts/`, `infra/`, `.claude/`, `--no-verify`, force pushes, pushes to `main`, permission bypasses, run-time package fetches, installs outside pnpm, `C:\flutter`, a bare `dart` or `flutter` in PowerShell, `fvm install` in a worktree, removing a worktree before its `.fvm/flutter_sdk` link, and the common forms of what cannot be undone: `git reset --hard`, `git clean` (but in the generated `packages/core_api`), a checkout or restore of the whole tree, `git stash drop`, `git worktree remove --force`, deleting `.git`, `gh pr merge --admin`, a `gh` delete, a write to branch protection, rulesets or environments, deleting Docker volumes and `docker system prune`. The owner runs one of these by hand when it is wanted. It also refuses `ssh` and its kin by a path, behind a wrapper (`timeout`, `env`) or inside another shell, where the question above would not appear;
  - `guard-edits.mjs`: refuses edits to generated files, the read-only archives, merged migrations and the slice's locked tests, and asks the owner before an edit outside the project folder;
  - `format.mjs`: formats each edited file (Prettier, the pinned `dart.exe format`, no shell) and records the edit for the Stop hook;
  - `stop-check.mjs`: the light check of the files the session edited (§5), unless in the red phase; one line of result, timeout 60 s;
  - `session-end.mjs`: warns about uncommitted work.
- **Agents:** `reviewer`, `security-reviewer`, `critic` (§6); the built-in agents for the rest.
- **Skills:** `/spec`, `/slice-plan`, `/build-slice`, `/audit-phase`, `/db-migration`, `/deploy`, `/verify`.

## 11. Cadence

- **Per phase:** `/audit-phase` with parallel read-only reviewers and an owner walkthrough on staging before the next phase.
- **Every 20 merged pull requests:** prune `REVIEW.md` (an item a test now catches goes) and the backlog.
- **After a model or Claude Code release:** remove scaffolding the new model no longer needs.
