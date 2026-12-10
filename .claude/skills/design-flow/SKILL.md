---
name: design-flow
description: Design one screen of a FOX DROP app in Figma (phase 7), from its states gathered from the code and the spec to the owner's approval of the draft, the components and blocks it needs, the final screen built from instances, the registry and the docs pull request, with the component ladder and the Figma lint. Use when asked to design, start or continue a screen (or a flow, now done screen by screen), to add or change a component, a block or a token in the Figma libraries, or to run the Figma lint or regenerate the registry.
argument-hint: '<app and screen, or "lint", or "registry">'
---

# Design one screen

The method and its reasons: `docs/design/README.md` ("Method", "Each screen of phase 7"). The decided rules: `docs/design/rules.md`. The traps of the Plugin API: `.claude/rules/design.md`. Read the three before the first call. Effort: high for the states and new components, medium for assembling the screen.

The files: «Fox Drop · Tokens» and «Fox Drop · Components»; their keys are in `scripts/figma/prelude.js` and every component, variable and style key is in `docs/design/registry.json`. Each app has a Figma file in its project folder, one page per screen, and a working file for drafts.

## The loop

One screen, to the end, before the next. The visual direction and the rules are settled: there is no idea study.

1. **States.** Gather every state of the screen from the code as it is (its routes, their answers and error codes; grep the server module and `docs/code/` for the feature) and from the spec sections that cover it (`docs/product/v1/<party>/`), plus the phone's states (offline, location, permission). Never from `docs/design/03-*.md` or the grey wireframes. Each state gets a name, its cause and source, and where it leads: these become its note card. The list is complete before drawing.
2. **Draft** every state, light and dark, in the app's working file: instances of existing components wherever one fits, only what is new drawn freely, every rule of `rules.md` applied.
3. **Corrections, then the owner's approval** of the draft: the screen's one approval. Every correction goes into `rules.md` in the same session, becomes a lint check when a machine can check it, and is applied to everything already drawn.
4. **Inventory** of the approved draft on the ladder against `registry.json`: new components, extensions, blocks. For each block, list its parts and whether each exists; a missing part is built before the block. List missing tokens and icons (a missing icon follows `docs/design/06-icons.md`).
5. **Build**, in this order, and lint after each batch:
   1. tokens: add them in «Tokens», publish it in the browser, accept the update in «Components»;
   2. new components, each with every state, a description that says its meaning, and its place on a light and a dark board;
   3. extensions of existing components (never a change of how an approved one looks without the owner's word);
   4. blocks, made of instances only, on the block page of their role.
6. **The screen**, every state, on its page of the app's file, from instances of the published libraries, layout frames and styled text only: nothing new is drawn there. Run the lint, then the `design-auditor` agent; show the owner the draft and the build side by side to confirm they match.
7. **Close.** Run `fox.usage()` on the screen's page, regenerate the registry, set `status` to `approved` for what the owner approved, publish «Tokens» then «Components», update the design docs, and open one docs pull request. The screen's code slice follows: the new and extended components, then the screen.

## The ladder

Reuse → configure → extend (same anatomy and behaviour) → compose a block from instances → new. Split instead of extending when the anatomy or the role differs, when a property would apply only under one value of another, or when a set would pass about 30 variants. If a part exists in the library it is an instance; the exceptions are a leaf shape of an atom, a part unique to one component, and a slot. There are no one-offs: a part is a component or a block from its first appearance.

## The lint

One `use_figma` call per page, with `skillNames: resource:figma-use`: the text of `scripts/figma/prelude.js`, then of `scripts/figma/lint.js`, then

```js
return await fox.lint('<page id>');
```

The result has `total` (must be 0), `found` (each check with its count and node ids), `allowed` (what the allowlist covered, with the reason) and `usedVars`. For «Tokens», also run `return await fox.lintVariables([<the usedVars of every Components page>]);`, which checks modes, aliases, scopes, code names, styles and orphans.

A finding is fixed in Figma, or, when the drawing is right and the rule is not, the allowlist at the top of `lint.js` gains a line with its reason. Never fix a finding by changing what is seen without the owner's word.

## The registry

In «Components», one call per page with `prelude.js` and `registry.js`: `return await fox.registry('<page id>');`. In «Tokens»: `return await fox.registryTokens();`. In each app's file, one call per screen page: `return await fox.usage('<page id>', '<app>');` (the app as `customer`, `merchant`, `captain`, `admin`, `portal`). Save each result as it came back in one JSON file of a folder outside the repository, then:

```
node scripts/figma/build-registry.mjs <folder>
```

It checks every file's checksum, so a result is never retyped, and gives each component its `usedIn` from the usage results: pass the usage of every screen page drawn so far, or the list shrinks. It keeps `status` and `code` from the registry on disk; those two are set by hand: `approved` when the owner approves, `coded` with the Dart or React name and path when the component is in code.

## Publishing

Standing permission (owner, 2026-12-09): publish any of the libraries («Tokens», «Components», «Brand») whenever the work needs it, and create Figma folders, files and pages, through the connector or the Figma site in the browser, without asking. Report what was published or created. In the browser: «Tokens» first, then accept the updates in «Components», then «Components». Confirm with `getPublishStatusAsync` and report what was published.
