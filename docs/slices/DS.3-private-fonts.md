# DS.3 Private font for goldens

Status: Done · Tier: T0 (CI and a secret) · Branch: `chore/private-fonts`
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

Done: pull request opened with auto-merge.

## Evidence

- `node scripts/fonts.mjs`: fetched and checked the three files into `.fonts/` (HTTPS, the owner's sign-in); with a wrong key and with `CI=true` and no key, one message and exit 1. `node --test scripts/fonts.test.mjs scripts/classify-changes.test.mjs`: 33 passed.
- `node scripts/goldens.mjs packages/core_ui`: the image built (Debian by digest, Flutter 3.47.9 by hash), 5,050 files (105 MB) copied, `dart pub get` and `flutter test --tags golden` ran; "No tests ran" (exit 79) until DS.4 adds the goldens.
- `node scripts/verify.mjs --changed`: "the checks of the change passed".
- Full check (`pnpm verify`, the slice touches CI): every step passed but two on `core_api`: the contract generator left 9 generated model files unformatted (`committed files current` and `Dart format`); the slice changes no contract, the files were restored from git. CI is the gate.
- Review: `reviewer` at high and `security-reviewer`: no blocking finding. Fixed: the key kept out of git's environment, a clear message for an empty key in CI, the golden copy limited to the files git tracks or does not ignore (from about 1.5 GB), the fetch script and hashes made to run the Dart jobs (`classify-changes.mjs`), failure images ignored, the roadmap line, rotation in Git Bash. Round 2: nothing left. Accepted by design: a pull request from a fork fails the `flutter` job (no secrets). The T0 plan critique by a second session did not run; the owner accepts or refuses it on the pull request.

## Before deploying

The secret `FONTS_DEPLOY_KEY` exists in the repository's Actions secrets (set 2026-12-08).

## To check on staging

Nothing new.

## Notes for the next session

- The release builds of the apps will need the same font; how they fetch it is decided with the release build, not here.
