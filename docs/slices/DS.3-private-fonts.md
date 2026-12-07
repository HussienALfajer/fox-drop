# DS.3 Private font for goldens

Status: In progress · Tier: T0 (CI and a secret) · Branch: `chore/private-fonts`
Spec: owner decision 2026-12-08 (CoFo Sans Pro Arabic is licensed and stays private; goldens are updated by a local Docker script), root `CLAUDE.md` "Public repository" · Definition of done: CI's Flutter jobs and the local golden script have the CoFo files, and no font file is in git.

Rollout step 2, part 3 of 4. Can run beside DS.2 (no shared file: it does not touch `scripts/verify.mjs`); merges before DS.4. A T0 plan: a second fresh session critiques it before the build, and its findings go here. No separate critique session ran: the build session reviewed the plan itself, and the `reviewer` and `security-reviewer` read the result.

## Goal

The goldens of `core_ui` render with the real font on Linux, in CI and on the owner's machine, while the licensed font files never enter this public repository.

## Before the build (owner)

Done by Claude with the owner's authorisation, 2026-12-08:

1. The private repository `HussienALfajer/fox-drop-fonts` holds the CoFo Sans Pro Arabic files the type scale uses (Medium, Bold, Black). An older repository of that name and its secret, made before the design restart, were deleted first (owner's choice).
2. Access is a read-only deploy key of that repository, not a fine-grained token (owner's choice): it is generated and stored by `gh` without anyone reading it, never expires and reads one repository only. Its private half is the Actions secret `FONTS_DEPLOY_KEY`; locally the script uses git's own GitHub sign-in, so `.env` holds nothing.

## Plan

1. `scripts/fonts.mjs`: fetches the font files from the private repository into `.fonts/` (git-ignored) and checks each against `scripts/fonts.sha256` (hashes only, no font data). A failed fetch, a missing file or a hash mismatch stops it with one clear message. The key is never printed or put on a command line or in a URL; it sits in a private temporary file only while git runs.
2. `.github/workflows/ci.yml`: in the `flutter` jobs, one step runs it with `FONTS_DEPLOY_KEY`; the secret is passed to that step only.
3. `scripts/goldens.mjs <package> [--update]`: runs the Flutter pinned in `.fvmrc` in a Linux Docker image pinned by digest, with the repository and `.fonts/` mounted, `flutter test --tags golden` (with `--update-goldens` on `--update`) in that package.
4. `.gitignore`: `.fonts/`.
5. Docs: where the font lives, how to rotate the key, how to update goldens.

Files (hand-written count, about 10, one layer: tooling and CI): `scripts/fonts.mjs`, `scripts/fonts.test.mjs`, `scripts/fonts.sha256`, `scripts/goldens.mjs`, `.gitignore`, `.github/workflows/ci.yml`, `docs/code/infra.md`, `docs/process/development-workflow.md` (§5, one line), `docs/roadmap.md`, this file. `fonts.test.mjs` joins `SCRIPT_TESTS` in DS.4, which owns the next change of `verify.mjs`.

Tests written first (locked in the red phase):

- `scripts/fonts.test.mjs`: a hash mismatch is refused; a failed fetch gives the message, not a stack; the key never appears in the output or the error.

## Stopped at

All files written; `fonts.test.mjs` passes (6 tests) and a real fetch passes; the golden script and the full check are running.

## Evidence

- `node scripts/verify.mjs --changed`: <summary line>
- Full check (the slice touches CI): <summary line>
- Review: `reviewer` at high and `security-reviewer`: <findings fixed; deferred to the backlog>

## Before deploying

The secret `FONTS_DEPLOY_KEY` exists in the repository's Actions secrets (set 2026-12-08).

## To check on staging

Nothing new.

## Notes for the next session

- The release builds of the apps will need the same font; how they fetch it is decided with the release build, not here.
