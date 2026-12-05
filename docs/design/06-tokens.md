# Phase 6: Foundations and tokens

The owner's decisions are from 2026-12-05. The values come from phase 5 ([`05-visual-direction.md`](05-visual-direction.md)). The right-to-left designer's review is still pending ([`05-designer-review.md`](05-designer-review.md)). When it lands, only values change: the names, the files and the tests stay.

## Structure

One set of tokens is the source of truth: [`packages/design-tokens/tokens/`](../../packages/design-tokens/tokens/), in the [DTCG 2025.10](https://www.designtokens.org/TR/2025.10/) format. It has three tiers:

| Tier      | File                                               | What                                                                                                                                                                    |
| --------- | -------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Primitive | `primitive.tokens.json`                            | The raw palette, the font (family, four weights, eight sizes), the 4 px spacing scale, radii (4 / 8 / 12 / 16 / 24 / full) and control sizes. Screens never read these. |
| Semantic  | `semantic/shared.tokens.json`                      | Tokens the same everywhere: the eleven type styles, the gaps (tight 4, related 8, group 12, section 24) and the 48 touch target.                                        |
| Semantic  | `semantic/<surface>.<light\|dark>.tokens.json` (8) | Colours, card, control and chip radii, the main button's height, the screen padding and two shadows. Every file has the same names; only the values change.             |
| Component | `component.tokens.json`                            | Only what phase 7 needs first: the main button, the card, the stage header and the customer's bead nav. They are aliases that resolve in the surface and mode in use.   |

- **Surfaces:** customer, restaurant, captain and admin. The owner portal uses the admin values.
- **Modes:** each surface has light and dark. Light is the default and the phone's setting is never followed. The dark modes differ:
  - **Customer:** black `#0D0D0D` with ivory accents.
  - **Restaurant, captain and admin:** OLED black, with one shared set of text colours.

## Naming

Names are dotted paths, from general to specific: `color.text.primary`, `color.bg.surface-subtle`, `radius.card`, `button.main.background`. The same name appears in every place:

| Where | Form                                         | Example                     |
| ----- | -------------------------------------------- | --------------------------- |
| JSON  | path                                         | `color.text.on-accent`      |
| CSS   | `--fd-` and the path joined by hyphens       | `--fd-color-text-on-accent` |
| Dart  | camelCase, without `color.` or `typography.` | `textOnAccent`              |
| Figma | the path joined by slashes                   | `color/text/on-accent`      |

Colour roles:

- `bg.*`: grounds.
- `text.*`: text and icons. `on-*` means text on that ground.
- `border.*`: borders.
- `stage.*`: an order's stage, always shown with its name.
- `severity.*`: severity, always shown with its word.

## Files and use

- **Edit** only the JSON. Then run `pnpm generate:tokens` and commit what it changes.
- **Flutter:** [`packages/core_theme`](../../packages/core_theme/CLAUDE.md).
  - `foxTheme(surface, brightness)` returns the `ThemeData`.
  - Material's own slots get the tokens: `ColorScheme`, `TextTheme` and the CoFo font.
  - Material paints focus rings, the cursor, selection controls, text buttons and field errors with `primary` and `error`. So `primary` is the brand text colour (navy in light, light blue in dark) and `error` the danger text colour, both AA on every ground. The brand orange is never a Material role: the main button takes it from its own tokens, as the owner's exception allows.
  - `FoxColors` and `FoxMetrics` (both `ThemeExtension`s) carry the rest.
  - `FoxType` holds the type styles and `FoxSpace` the gaps.
  - The Dart file is generated.
- **Web:** `@fox-drop/design-tokens/tokens.css` holds the admin surface. Light is on `:root`; dark is under `:root[data-theme='dark']`, set from the «المظهر» setting.
- **Figma:** the library file [Fox Drop · Tokens](https://www.figma.com/design/LCy5hh5ij5U7tRqkfbOXRz), in the team's `00 Design System` project and published as a library, has the same names:
  - three collections: Primitives, Semantic (eight modes, one per surface and mode) and Component;
  - scopes, and the CSS name as each variable's code syntax;
  - eleven text styles in CoFo Sans Pro Arabic and two shadow styles;
  - a **Guide** page: the token flow, every primitive, the semantic and component tokens in all eight modes side by side, sizes and spacing, shadows, the type scale and the rules. Its swatches are bound to the variables, so they follow a change;
  - a specimen of every mode.

  The variables were written from the JSON once, by a script. There is no automatic sync, because the REST Variables API needs an Enterprise plan. A change goes into the JSON first, then by hand into Figma.

## Checks (tests)

`packages/design-tokens` runs 382 tests, and `packages/core_theme` runs 18. They check:

- every file is valid 2025.10 (types, sRGB colours, px dimensions);
- every semantic file has the same names;
- every alias resolves, to a token of its own type;
- light and dark differ only in colour and shadow;
- type is at least 12, in a bundled weight;
- text on orange is at least 15 Bold, in every component whose text colour is in the exception;
- the generated CSS and Dart match the JSON;
- **Contrast** (WCAG 2.2): every text and ground pair in `contrast-pairs.ts`, in all eight themes:
  - 4.5:1 for text and 3:1 for control edges;
  - a new text colour fails until its pairs are listed;
  - the owner's orange exception is a closed list of six pairs, with a floor of 2.6:1; a seventh pair fails;
  - an exception that no theme still needs fails;
- the Flutter theme's `primary` and `error` meet 4.5:1 on the canvas and the surface in all six app themes, their `on` colours meet 4.5:1 on them, and no Material role is the orange.

## Decisions (owner, 2026-12-05)

1. **Generation now:** the tokens are generated into the Dart theme and the CSS in this phase, so phase 7 starts with them. The apps are not wired to the theme yet; phase 7 does that with the first components. The generator is about 300 lines of our own. Style Dictionary was not used because its DTCG 2025.10 support is still partial ([status](https://styledictionary.com/info/dtcg/)) and it has no `ThemeData` output.
2. **One set of semantic names**, with values per surface and mode, as in Carbon and Atlassian. Eight modes fit within the 10 that the Professional plan allows per collection.
3. **Typeface:** CoFo Sans Pro Arabic is committed in [`packages/core_theme/fonts/`](../../packages/core_theme/fonts/README.md). The owner confirmed that the licence allows public redistribution.
   - Four weights are bundled: Regular 400, Medium 500, Bold 700 and Black 900.
   - The family has no SemiBold or ExtraBold, so the display and section styles use Black and the labels use Medium.
   - The `₺` sign is not in the font. It falls back to Noto Sans in Figma and to the platform font in the apps.
4. **The ops dark modes** take the admin panel's colours: ivory text, `#BDB6A6` secondary text, red `#F97066`, green `#47CD89`, amber `#F5A524` and blue `#7FB0FF`. The captain's frames differed.
5. **Figma:** a new library file holds the tokens. The phase 5 file stays as the record of the exploration.

## Found in this phase

- **Status text:** green and amber text reach only 4.44:1 on the recessed ground `#F5F1E6`. Status text therefore sits on the canvas, a surface or its own tint, never on a recessed ground.
- **Stage headers:** the new stage's header is white on orange, so its label is 15 Bold, not the 13 Bold of the other labels.
- **Text below 12:** the ops frames in phase 5 have text at 9 to 11. The tokens hold 12 as the minimum. The final screens (phase 8) use 12.
- **Scales:** about twenty corner values and four shadows in the phase 5 frames were reduced to the scales above.
  - Card radius: customer 24, restaurant 12, captain and admin 16.
  - Main button height: customer 48, restaurant 56, captain 64 (the specs' step button), admin 40.
- **The orange exception's six pairs:** white on orange (the main button, the selected bead, the new stage's header) and orange text on ivory and on the white card. Orange on white is the same 2.79:1 as white on orange, and the decided home frames use it for «اطلب الآن» (15 Bold on a white card). The tests enforce 15 Bold only for component styles. `color.text.action` is a semantic colour, so phase 7 gives orange text a component (a link or text action) with a 15 Bold style, and nothing smaller uses it.
- **Secondary text:** `#4F5F78` in the customer and captain apps (the decided captain frame 59:2 uses it), `#5B6576` in the restaurant app and the admin panel.
- **The bead chain:** the ivory beads sit on a blue chain `#03428E` in both modes, `nav.chain-background`.
- **Phase 7 adds, with the first component that needs it:**
  - a danger border for «تجاوز الحد» (late), `red.700` in light and `red.400` in dark, with a 3:1 pair; the stage red fails on dark cards;
  - icon colours: the decided frames draw orange icons (favourite, rating star, search) on white at 2.79:1, below the 3:1 for graphics;
  - padding steps beyond the four gaps (16, 20, 32);
  - the admin sidebar's selected item;
  - the web font: `tokens.css` names CoFo, but the web apps need the font files as woff2 and an `@font-face`, else they fall back to Noto Sans.
- **For phase 8:** the restaurant board's stage tabs draw the count as 12 Bold orange on blue (about 3.6:1). The final screens keep orange counts at 15 Bold or move them onto white.
- **Values not yet drawn:** the restaurant dark mode was never drawn; it takes the admin dark values. The dark tint for info, `#0D1A2E`, is derived. Phase 8 checks both.
- **CoFo in Figma:** the Figma connector runs in the cloud. It cannot load a font installed on the owner's computer, nor apply a text style that uses one; shared custom fonts need an Organization plan.
  - The script wrote the text styles in Noto Sans Arabic. On 2026-12-05 the owner switched all eleven to CoFo Sans Pro Arabic in the desktop app, each in its token weight.
  - The computer also has the family's Hairline, Light and Book weights. Styles never use them, since the apps do not bundle them.
  - Text a script writes is therefore set in Noto Sans Arabic at the right size and weight, and the owner applies its CoFo style in the desktop app (one click per text). The Guide page's eleven type samples are written that way.

## Sources

- **Format and tiers:** [DTCG 2025.10](https://www.designtokens.org/TR/2025.10/) and its [Resolver module](https://www.designtokens.org/TR/2025.10/resolver/).
- **How other design systems do it:** [Material 3 tokens](https://material-web.dev/theming/material-theming), [Carbon themes](https://carbondesignsystem.com/elements/themes/overview/), [Atlassian tokens](https://atlassian.design/foundations/tokens/design-tokens/), [Polaris colour tokens](https://polaris-react.shopify.com/design/colors/color-tokens).
- **Figma:** [variables and collections](https://help.figma.com/hc/en-us/articles/15145852043927-Create-and-manage-variables-and-collections), [modes and DTCG import](https://help.figma.com/hc/en-us/articles/15343816063383-Modes-for-variables), [mode limits per plan](https://forum.figma.com/suggest-a-feature-11/launched-all-plans-should-offer-more-than-4-variable-modes-13979/index41.html), [REST Variables API (Enterprise)](https://developers.figma.com/docs/rest-api/variables/).
- **Flutter:** [ThemeExtension](https://api.flutter.dev/flutter/material/ThemeExtension-class.html), [ColorScheme](https://api.flutter.dev/flutter/material/ColorScheme-class.html), [fonts in a package](https://docs.flutter.dev/cookbook/design/package-fonts).
- **Contrast:** [WCAG 2.2 contrast](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html), [failing the build on a token pair](https://www.designsystemscollective.com/fail-the-build-when-a-design-token-breaks-wcag-aa-a9b703c04e8e).
