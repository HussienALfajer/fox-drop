---
paths:
  - 'docs/design/**'
  - 'scripts/figma/**'
---

# Design work and the Figma scripts

The method is in `docs/design/README.md` ("Method"); the rules already decided are in `docs/design/rules.md`. Read both before drawing. The skill `/design-flow` runs one screen, to Figma and then to code, before the next (owner, 2026-12-11).

## Before drawing

- Search `docs/design/registry.json` for the element first and climb the ladder: reuse, configure, extend, compose, new. Never use the connector's `search_design_system` (denied in the settings): it also returns the archived files.
- Never open the `99 Archive` folder, Figma's version history, or `docs/design/` in git history (root `CLAUDE.md`).
- A correction of the owner goes into `rules.md` in the same session, becomes a check of `lint.js` when a machine can check it, and is applied to everything already drawn.

## The scripts

- `scripts/figma/*.js` are not run by Node: one `use_figma` call is the text of `prelude.js`, then one script, then one `return await fox.…` line. They only read Figma; a script that writes does not belong in that folder.
- After a batch of changes in Figma: `fox.lint('<page id>')` on every page touched. Zero outside the allowlist, or the finding is fixed. An allowlist entry is a written decision: add one only with its reason, and with the owner's word when it changes what is seen.
- A fix that changes nothing visible (a binding, a name, a description, a wiring) is made at once. A fix that changes how something looks is listed for the owner first.
- `docs/design/registry.json` is never edited by hand but for `status` and `code`: save the results of `fox.registry` and `fox.registryTokens` as they came back and run `node scripts/figma/build-registry.mjs <folder>`.

## Plugin API traps

- One page per call: `await figma.setCurrentPageAsync(page)`; never `figma.currentPage = …` or `loadAllPagesAsync`. The result of `return` is the only output: return the ids of every node created or changed.
- The sandbox has no `fetch` and no `clientStorage`: a script is passed whole in every call, and nothing is kept between calls.
- Set `figma.skipInvisibleInstanceChildren = false` before a scan, or hidden layers are skipped.
- Load every font of a text node before changing its text (`loadFontAsync`); the connector cannot load CoFo Sans Pro Arabic, so the family is changed in the desktop app.
- Bind a colour with `figma.variables.setBoundVariableForPaint`, which returns a new paint: assign the returned paint, and set its fallback colour to the variable's value in the mode of the board.
- Never bind `width` or `height` on the root of a component whose instances are resized (an icon): the binding overrides the size of every instance. Bind the instance instead, and check the instances' sizes after any binding on a root.
- Set a new variable's scopes and its three code names when it is created; the default scope is every picker.
- Never guess a key or a node id: take it from `registry.json` or from a call's result. A new variable's key cannot be imported until its library is published.
- Publishing a library («Tokens», «Components», «Brand») and creating a Figma folder, file or page need no question: the owner gave a standing permission on 2026-12-09, through the connector or the Figma site in the browser. Report each in the reply.
- A change of «Fox Drop · Tokens» reaches «Fox Drop · Components» only after Tokens is published in the browser and the update is accepted in Components; then Components is published. `getPublishStatusAsync` confirms it.
- An opacity set on a bound paint is lost in instances: use a role with the wanted colour instead.
- Writing a property-bound text in one variant rewrites it in every variant: give a tone its own words on its board, by an instance.
- Instance children have ids of the form `I<instance>;<node>`; change the main component, not the instance, unless the override is the point.
