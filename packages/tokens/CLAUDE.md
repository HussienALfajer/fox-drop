# packages/tokens

Every design value of the apps and the web, named by role (`docs/process/design-method.md`).

## Rules

- **Change a value in `tokens.json` only**, then run `pnpm generate:tokens` and commit what it writes: `generated/tokens.css` (the web), `generated/values.html` (the owner's page) and `packages/core_ui/lib/src/generated/tokens.dart` (Flutter). The tests fail when a committed output is stale. The values are the owner's decisions: a new or changed one needs their yes.
- **A role names a `base` colour** by day and by night; a component uses the role, never the base colour. `apps` names tokens, never numbers. The portal has no entry until its first screen decides.
- **Contrast:** every text or mark laid on a ground is a line in `pairs`, with `need` `text` (4.5) or `mark` (3). `decor` is a mark that is never the only sign; `exception` is white on the orange, once. `src/tokens.mjs` refuses the rest, and the generator writes nothing.
- **Arabic:** `ar.json` is the page's translation file: every token has its entry, and none is left over. A number in a text is a placeholder, `{{type.name.size}}`; only `samples` holds typed digits.
- **The page** loads nothing from the network, shows no component and draws every value from the generated CSS. Its text is in `ar.json`, its frame in `src/page.html`.
- **On the web**, `[data-theme='night']` is the night and `[data-app='panel']` the panel's differences, read through the `--app-*` variables. The web apps do not use the package yet: the first designed screen adds the dependency and its `COPY` lines in `infra/web/Dockerfile`.
- **«₺»** is drawn by `font.sign`, a font of that one sign, since CoFo lacks it. Only the Flutter output names it until D.15 gives the web its fonts.
- **A new group of tokens** goes in `GROUPS` (`src/tokens.mjs`), the outputs and the page.
