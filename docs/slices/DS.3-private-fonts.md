# DS.3 Private font for goldens

Status: Planned · Tier: T0 (CI and a secret) · Branch: `chore/private-fonts`
Spec: owner decision 2026-12-08 (CoFo Sans Pro Arabic is licensed and stays private; goldens are updated by a local Docker script), root `CLAUDE.md` "Public repository" · Definition of done: CI's Flutter jobs and the local golden script have the CoFo files, and no font file is in git.

Rollout step 2, part 3 of 4. Can run beside DS.2 (no shared file: it does not touch `scripts/verify.mjs`); merges before DS.4. A T0 plan: a second fresh session critiques it before the build, and its findings go here.

## Goal

The goldens of `core_ui` render with the real font on Linux, in CI and on the owner's machine, while the licensed font files never enter this public repository.

## Before the build (owner)

1. Create a private GitHub repository holding the CoFo Sans Pro Arabic files the type scale uses (Medium, Bold, Black).
2. Create a fine-grained token, read-only on that repository's contents and nothing else, and store it as the Actions secret `FONTS_TOKEN`; locally in `.env` (never committed).

## Plan

1. `scripts/fonts.mjs`: fetches the font files from the private repository into `.fonts/` (git-ignored) and checks each against `scripts/fonts.sha256` (hashes only, no font data). A missing token or file, or a hash mismatch, stops it with one clear message. The token is never printed, written to disk or put in a URL that is logged.
2. `.github/workflows/ci.yml`: in the `flutter` jobs, one step runs it with `FONTS_TOKEN`; the secret is passed to that step only.
3. `scripts/goldens.mjs <package> [--update]`: runs the Flutter pinned in `.fvmrc` in a Linux Docker image pinned by digest, with the repository and `.fonts/` mounted, `flutter test --tags golden` (with `--update-goldens` on `--update`) in that package.
4. `.gitignore`: `.fonts/`.
5. Docs: where the font lives, how to rotate the token, how to update goldens.

Files (hand-written count, about 10, one layer: tooling and CI): `scripts/fonts.mjs`, `scripts/fonts.test.mjs`, `scripts/fonts.sha256`, `scripts/goldens.mjs`, `.gitignore`, `.github/workflows/ci.yml`, `docs/code/infra.md`, `docs/process/development-workflow.md` (§5, one line), `docs/roadmap.md`, this file. `fonts.test.mjs` joins `SCRIPT_TESTS` in DS.4, which owns the next change of `verify.mjs`.

Tests written first (locked in the red phase):

- `scripts/fonts.test.mjs`: a hash mismatch is refused; a missing token gives the message, not a stack; the token never appears in the output or the error.

## Stopped at

Not started.

## Evidence

- `node scripts/verify.mjs --changed`: <summary line>
- Full check (the slice touches CI): <summary line>
- Review: `reviewer` at high and `security-reviewer`: <findings fixed; deferred to the backlog>

## Before deploying

The secret `FONTS_TOKEN` exists in the repository's Actions secrets (owner).

## To check on staging

Nothing new.

## Notes for the next session

- The release builds of the apps will need the same font; how they fetch it is decided with the release build, not here.
