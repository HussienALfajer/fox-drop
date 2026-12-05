# Phase 7: Components

The owner's decisions are from 2026-12-05. The components are built in waves, each led by one real flow, so phases 7 and 8 interleave per flow. Status per component: [`07-registry.md`](07-registry.md). The right-to-left designer's review is still pending ([`05-designer-review.md`](05-designer-review.md)); when it lands, only token values change.

## Decisions (owner, 2026-12-05)

1. **Inventory now, build in waves led by flows.** The whole inventory of the approved wireframes is done in this phase (below). Wave 1 builds the core components almost every screen needs, with every state, together with the first real flow that uses them: sign-in. Each later wave builds only the components of its flow, then that flow's final screens right away.
2. **Wave order follows the cash order's journey** (below), so after wave 4 one whole order is drawn in its final form, and each wave reuses what came before.
3. **One session per wave, with two pull requests:** Flutter (components, app wiring and the flow's screens) and web. Figma is built in the same session.
4. **Three layers:**
   - **Tokens:** done in phase 6 ([`06-tokens.md`](06-tokens.md)).
   - **Core components:** built once and shared. Flutter: `packages/core_ui`, used by the customer, restaurant and captain apps. Web: `@fox-drop/ui` in `packages/ui`, used by the admin panel and the owner portal. The two keep parity: the same names, anatomy, states, property names and tokens.
   - **Surface components:** stay inside their own app (the list below). One moves into a core package only when a second app needs it.
5. **One component, not one per app.** A component takes the surface's look and its light or dark mode from the tokens. Size and density are a property of the same component (`size`, `density`), never a separate component: gloved captains get larger targets, the desktop admin is denser.
6. **Names:** the same in Figma, Dart and React; Dart adds the `Fox` prefix so it never clashes with Material (`Button` in Figma and React, `FoxButton` in Dart). Property names and values match too (`variant=primary`, `size=large`).
7. **Figma:** one components library, a new published file in the `00 Design System` project, its components bound to the «Fox Drop · Tokens» variables so switching the mode previews all eight themes. Code Connect is tried on the button in wave 1 (Flutter templates); if it fails on the Professional plan, the matching names are the link.
8. **Flutter tooling:** widget tests over the eight themes, both directions and text at 1.0 and 2.0 (semantics, tap targets, labels, contrast), CoFo loaded in the tests; Alchemist goldens in its CI mode, whose blocked text renders the same on Windows and Linux; a Widgetbook 3 catalogue, self-hosted.
9. **Web tooling:** `@fox-drop/ui` wraps [UI SDK](https://ui-sdk.dev/docs) (`@ui-sdk/react`, beta) behind our own component API, styled with our own CSS on the `--fd-*` properties, no Tailwind. The version is pinned exactly and upgraded on purpose, guarded by its `checkPattern` and `checkDirection` tests; if it breaks, the base is swapped under our API without touching screens. Tests: Vitest, Testing Library and axe. Catalogue: Storybook with the themes, the direction and the accessibility checks.
10. **Theme wiring:** wave 1 wires the theme into all three apps and the two web apps. `core_ui` also gives Material's own widgets themes from the tokens, so the screens not yet redrawn look consistent until their wave.

## Inventory

The four wireframe files hold no Figma components: the helper library drew named frames (`button/pri`, `field`, `chip`), so the count is by frame name, over about 480 reference screens. Pressed, focus and hover were drawn nowhere; phase 7 designs them. Near-duplicates are merged into one component each:

| Core component                                                                     | Merges (wireframe names)                                         | Used in        |
| ---------------------------------------------------------------------------------- | ---------------------------------------------------------------- | -------------- |
| Left-to-right run (amount, phone, code, time, order number)                        | money (LTR), pay, amount due, phone (LTR), code (LTR), time      | all, ~1,000    |
| Button: primary, secondary, ghost; size; disabled with its reason; sending         | button/pri, sec, ghost, dis, why disabled                        | all, ~900      |
| Icon and icon button, each icon with a mirror flag                                 | icon/\*, icon button/\*                                          | all, ~50 icons |
| Row: plain, key and value, money, item, check                                      | row, compact row, key value, money line, summary line, item line | all            |
| Chip (36 visual, 48 touch)                                                         | chip, prep chip, reason chips, country chip                      | all            |
| Badge, status pill, stage tag, severity tag (always with the word)                 | badge, pill, status pill, severity, stage pills                  | all            |
| Card                                                                               | card, tile, state card, state box                                | all            |
| Text field: text, phone, code boxes, password; error                               | field, phone, code                                               | all            |
| Top bar                                                                            | app bar, CA top bar, RA-00a, OP-03 top bar, top bar              | all            |
| Overlays: bottom sheet (three heights), dialog with actions and reason, side panel | sheet, scrim, dialog, dialog actions, OP-08 side panel           | all            |
| Banner by tone; snackbar with undo                                                 | banner B1 to B9, OP-04 banner, status strip, live bar; undo      | all            |
| State views: empty, error, offline, gate; skeleton                                 | message, E0 to E2, gates, skeleton card                          | all            |
| Checkbox, radio, switch                                                            | check row, radio, switch on and off                              | apps           |
| Tabs; labelled bottom nav; quantity stepper; countdown and time bar; step progress | board tabs, tab, RA-00b, CA tabs, stepper, countdown, time bar   | most           |
| Web only: table, sidebar and rail, popover menu                                    | table, cell, sidebar, icon rail, OP-05 popover                   | panel, portal  |

**Surface components:**

- **Customer:** the bead nav, the restaurant card, item option groups, the review sheet, the live map tracker.
- **Restaurant:** the order card in two densities, the board, the ring takeover, the tablet panels.
- **Captain:** slide-to-confirm, the held «طوارئ», the step sheet, the order top card, the offer card.
- **Admin:** the alert card, queue and tray, the order panel, the money preview, the board columns, the command palette.

## Waves

| Wave | Flow                                                                        | Adds                                                                                                                                                             |
| ---- | --------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1    | Sign-in on all five surfaces                                                | The core set: button, field (phone, code, password), card, row, top bar, sheet, dialog, banner, snackbar, state views, skeleton, badge, left-to-right run, icons |
| 2    | Customer: browse, menu, cart, checkout                                      | Chip, stepper, checkbox, radio, tabs; the bead nav, restaurant card, option groups, review sheet                                                                 |
| 3    | Restaurant: ring, accept, board, ready, handover                            | Countdown and time bar, stage tag; the order card, board, takeover                                                                                               |
| 4    | Captain: offer, steps, door and cash                                        | Switch, step progress; slide-to-confirm, step sheet, «طوارئ», money rows                                                                                         |
| 5    | Customer: live order and finished                                           | The map tracker, rating                                                                                                                                          |
| 6    | Admin: operations room and order panel                                      | Table, sidebar and rail, popover; alert card, queue, order panel                                                                                                 |
| 7    | Money: captain money, restaurant and portal statements, the admin cash desk | Money preview                                                                                                                                                    |
| 8    | Exceptions, gates, account and settings («المظهر»)                          | What is left                                                                                                                                                     |

Each wave: tests first; the Figma components; the Flutter and React components; the flow's final screens; a review by fresh agents who did not build them (consistency, accessibility, right to left); the owner's approval; then the pull requests.

## Carried in from phase 6

Added with the first component that needs each ([`06-tokens.md`](06-tokens.md) «Phase 7 adds»):

- the late danger border (`red.700` light, `red.400` dark, with a 3:1 pair): wave 3;
- icon colours below 3:1 (orange favourite, star and search on white): wave 2;
- padding steps 16, 20 and 32: wave 1;
- the admin sidebar's selected item: wave 6;
- the web font as woff2 with an `@font-face`, served by the apps themselves under the CSP (`.gitignore` blocks `*.woff2` today): wave 1;
- the orange text action at 15 Bold (a component for `color.text.action`): wave 1;
- the compact cart, active-order bar and tab bar at 360 × 640: wave 2.

## Sources

- **How other systems are built and documented:** [Carbon button](https://carbondesignsystem.com/components/button/usage/), [Atlassian release phases](https://atlassian.design/get-started/release-phases), [Polaris lifecycle](https://polaris.shopify.com/getting-started/components-lifecycle).
- **Building with real flows:** [Brad Frost, Atomic Design ch. 4](https://atomicdesign.bradfrost.com/chapter-4/), [Dan Mall, pilots and scorecards](https://danmall.com/posts/design-systems-pilots-scorecards), [Nathan Curtis, a product serving products](https://medium.com/@nathanacurtis/a-design-system-isn-t-a-project-it-s-a-product-serving-products-74dcfffef935).
- **Accessibility and right to left:** [WCAG 2.5.8 target size](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html), [WCAG 2.4.11 focus not obscured](https://www.w3.org/WAI/WCAG22/Understanding/focus-not-obscured-minimum.html), [Mozilla RTL guidelines](https://firefox-source-docs.mozilla.org/code-quality/coding-style/rtl_guidelines.html), [Flutter accessibility testing](https://docs.flutter.dev/ui/accessibility/accessibility-testing).
- **Figma:** [Code Connect](https://developers.figma.com/docs/code-connect), [Code Connect templates](https://developers.figma.com/docs/code-connect/template-files/), [mode limits per plan](https://help.figma.com/hc/en-us/articles/360040328273).
- **Flutter tooling:** [Alchemist](https://pub.dev/packages/alchemist), [Widgetbook](https://pub.dev/packages/widgetbook), [golden_toolkit, discontinued](https://pub.dev/packages/golden_toolkit).
- **Web tooling:** [UI SDK docs](https://ui-sdk.dev/docs), [UI SDK repository](https://github.com/vercel-labs/ui), [Storybook releases](https://github.com/storybookjs/storybook/releases).
