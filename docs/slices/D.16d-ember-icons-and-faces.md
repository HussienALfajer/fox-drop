# D.16d The ember icons and two worried faces

Status: Done · Tier: T2 · Branch: `feat/ember-icons`
Spec: none; the owner's decisions of 2026-12-25 after trying D.16b's workshop · Definition of done: the five decisions below

## Goal

The sign-in's pieces look the way the owner asked before the screen is built from them.

## Plan

1. **Icons:** the ember («الجمرة») returns, the icon system only, with a line of 1.5 at every size, on things only, and in one colour at 18 ([the rules](../brand/icons.md)). Eighteen icons from the first set, and `refresh` drawn here.
2. **Faces:** the fox no longer smiles in `code-wrong` and `offline`. The owner approved both (2026-12-25).
3. **`offline` means no answer.** Our server's own failure shows `code-not-sent`; D.16c does it.
4. **Waves:** `offline`'s are light blue at night, unchanged by day.
5. **Closed code cells** have a thin outline.

With them, the owner's standing rule on the deleted design system now reads "until the owner asks" (`CLAUDE.md`, workflow §10): they asked for its icons, and for nothing else of it.

Files (hand-written): `icons.dart`, `code_field.dart`, `phone_field.dart`, `round_button.dart`, their tests and the workshop's icon page; `tokens.json`, `ar.json`; `fox.dart`, `fox_parts.dart`, `fox_scene.dart`, `fox_test.dart`; `scripts/fox-layers.mjs`; the documents. Generated files, drawings and goldens apart.

## Stopped at

Done; the pull request follows D.16b's (497).

## Evidence

- `node scripts/verify.mjs --changed`: passed, 3 min 41 s (Flutter and Dart tests, analysis and format of all packages; the server's tests skipped, nothing they read changed).
- Workshop: the icons, the round button, the code cells and the fox's scenes seen in a browser by day and by night.
- Review: critic, one round: the third wave recoloured, the gaps of `alert`, `phone` and `bag` made equal; the closed cells' likeness to empty open ones goes to D.16c's text. Reviewer (T2), one round, nothing blocking: findings fixed, one question passed to D.16c.

## Before deploying

Nothing.

## To check on staging

Nothing new: no screen uses these yet. The owner opens the workshop.

## Notes for the next session

- The faces are edits of the approved vector drawings, not new generations: a brow and a mouth from `app-not-verified`, a mouth from `code-expired`. The eyes-shut patch carries the new brow too, since it covers part of it.
- The first icon set also had icons for the order's stages and two filled ones. They are made by the rules when a screen needs them.
