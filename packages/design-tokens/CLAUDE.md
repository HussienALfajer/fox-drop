# packages/design-tokens

The design tokens of every surface, in DTCG 2025.10 JSON: the single source of truth for colour, type, spacing, shape and shadow (`docs/design/06-tokens.md`).

## Contents

- `tokens/`: the source.
  - `primitive.tokens.json`: the raw values.
  - `semantic/shared.tokens.json`: type and gaps.
  - `semantic/<surface>.<mode>.tokens.json`: eight files, one per surface and mode, all with the same names.
  - `component.tokens.json`: aliases for the phase 7 components.
- `src/tokens.ts`: `loadTokenFiles`, `flatten` and `resolveTheme(surface, mode)`, which stacks the four tiers and resolves every alias.
- `src/contrast-pairs.ts`: every text and ground pair, and the owner's orange exception.
- `src/color.ts`: the WCAG contrast ratio.
- `src/generate.ts` and `generate-cli.ts`: the generator behind `pnpm generate:tokens`. It writes:
  - `generated/tokens.css`, the admin surface for the two web apps;
  - `../core_theme/lib/src/generated/tokens.g.dart`, the three Flutter surfaces.

## Rules

- Edit only `tokens/`. Never edit the generated files.
- After a change, run `pnpm generate:tokens` from the repository root and commit what it changes. A test fails when an output's source hash is stale.
- A new semantic name goes into all eight semantic files. A new text colour also needs its pairs in `contrast-pairs.ts`; the tests fail until both are done.
- Never extend the orange exception without the owner's decision (`docs/design/00-framing.md`); a test keeps it to six pairs.
- Orange text (`color.text.action`) is only ever 15 Bold or larger. The tests check component styles only, so give orange text a component token with a 15 Bold style before using it.
- Figma's «Fox Drop · Tokens» library mirrors these names. Change the JSON first, then the same variable in Figma (and its row on the Guide page), then publish the library.
