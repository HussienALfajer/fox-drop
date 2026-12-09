---
name: design-flow
description: Design one flow of FOX DROP in Figma (phase 7) from its idea study to the owner's two approvals, the registry and the docs pull request, with the component ladder and the Figma lint. Use when asked to design, start or continue a flow or a wave of screens, to add or change a component or a token in the Figma libraries, or to run the Figma lint or regenerate the registry.
argument-hint: '<flow name, or "lint", or "registry">'
---

# Design one flow

The method and its reasons: `docs/design/README.md` ("Method"). The decided rules: `docs/design/rules.md`. The traps of the Plugin API: `.claude/rules/design.md`. Read the three before the first call. Effort: high for the idea study and new components, medium for assembling screens.

The files: «Fox Drop · Tokens» and «Fox Drop · Components»; their keys are in `scripts/figma/prelude.js` and every component, variable and style key is in `docs/design/registry.json`. Each flow's screens live in their own Figma file, which uses the two libraries.

## The loop

1. **Idea study.** Study the flow's ideas without opening the grey wireframes; present the directions in chat; the owner picks one. Then read the flow's wireframes and state table (`docs/design/03-*.md`, `04-wireframes.md`) as a checklist of states, texts and behaviour.
2. **Inventory.** Before drawing, list every element of every screen and place it on the ladder against `registry.json`: reuse, configure, extend, compose, new. List the missing tokens and icons (a missing icon follows `docs/design/06-icons.md`).
3. **Approval 1.** Show the owner only the rows marked extend or new and any new token, with a small drawing of each. Wait for the answer.
4. **Build**, in this order, and lint after each batch:
   1. tokens: add them in «Tokens», publish it in the browser, accept the update in «Components»;
   2. extensions of existing components;
   3. new components, each with every state, a description that says its meaning, and its place on a light and a dark board;
   4. blocks, made of instances only;
   5. screens, made of instances, layout frames and styled text only.
5. **Audit.** Run the `design-auditor` agent on the pages and screens touched. Fix what it finds; list for the owner any fix that changes what is seen.
6. **Approval 2.** Show the screens together with the new and extended components, in light and dark. Every correction goes into `rules.md` in the same session, becomes a lint check when a machine can check it, and is applied to everything already drawn.
7. **Close.** Regenerate the registry, set `status` to `approved` for what the owner approved, publish «Tokens» then «Components», update the flow's design page, and open one docs pull request. The flow's code slice follows in its own session.

## The ladder

Reuse → configure → extend (same anatomy and behaviour) → compose a block from instances → new. Split instead of extending when the anatomy or the role differs, when a property would apply only under one value of another, or when a set would pass about 30 variants. If a part exists in the library it is an instance; the exceptions are a leaf shape of an atom, a part unique to one component, and a slot. A one-off in a screen is drawn from variables only and promoted at its second appearance.

## The lint

One `use_figma` call per page, with `skillNames: resource:figma-use`: the text of `scripts/figma/prelude.js`, then of `scripts/figma/lint.js`, then

```js
return await fox.lint('<page id>');
```

The result has `total` (must be 0), `found` (each check with its count and node ids), `allowed` (what the allowlist covered, with the reason) and `usedVars`. For «Tokens», also run `return await fox.lintVariables([<the usedVars of every Components page>]);`, which checks modes, aliases, scopes, code names, styles and orphans.

A finding is fixed in Figma, or, when the drawing is right and the rule is not, the allowlist at the top of `lint.js` gains a line with its reason. Never fix a finding by changing what is seen without the owner's word.

## The registry

In «Components», one call per page with `prelude.js` and `registry.js`: `return await fox.registry('<page id>');`. In «Tokens»: `return await fox.registryTokens();`. Save each result as it came back in one JSON file of a folder outside the repository, then:

```
node scripts/figma/build-registry.mjs <folder>
```

It checks every file's checksum, so a result is never retyped. It keeps `status` and `code` from the registry on disk; those two are set by hand: `approved` when the owner approves, `coded` with the Dart or React name and path when the component is in code.

## Publishing

Standing permission (owner, 2026-12-09): publish any of the libraries («Tokens», «Components», «Character») whenever the work needs it, and create Figma folders, files and pages, through the connector or the Figma site in the browser, without asking. Report what was published or created. In the browser: «Tokens» first, then accept the updates in «Components», then «Components». Confirm with `getPublishStatusAsync` and report what was published.
