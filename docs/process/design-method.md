# Design method

Status: Accepted (owner, 2026-12-23) · Owner: product owner

How the look of the three Flutter apps, the admin panel and the owner portal is chosen, built and kept. A screen's build, review and pull request follow [`development-workflow.md`](development-workflow.md); this page adds only what is particular to design. It holds no list or order of screens: the owner names the next one.

## 1. Where the design lives

| Tool              | Role                                                                                                                                                                                         |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Claude Design** | Draws directions and new screens as live prototypes the owner can tap. A prototype is a proposal: once its screen is built, the code is the reference and the prototype is no longer updated |
| **The code**      | The only home of values, components and approved screens. Widgetbook shows every shared Flutter component in its states                                                                      |
| **Figma**         | Only when the owner asks for it (workflow §10). It never holds a second copy of the components                                                                                               |

**Where the effort goes** (owner, 2026-12-23): the customer app gets the rich look and motion. The captain app, the restaurant app and the panel with the portal put speed and ease of use first, with little motion.

## 2. The steps

1. **Direction, once.** From the designs the owner likes and the [identity](../brand/README.md), draw three directions on the same three customer screens: home, the restaurant page and the order status. The owner picks one (done on 2026-12-23: an orange, blue and ivory palette with every colour named by role, by day and by night).
   - **What is approved** (owner, 2026-12-24): the values of the final drawing only, which are its colours, type, spaces, corners, lines and motion, with the shadow, the sizes and the usage rules that go with them. Its components and screens are examples of the values at work, not approved shapes, and no prototype code enters the repository.
   - **The trial** (owner, 2026-12-24): the values were drawn on the captain's current order, the restaurant's incoming orders and the panel's operations room. The owner approved the twelve changes it asked for ([Where the apps differ](#where-the-apps-differ)), so the values are settled. The layouts of the three screens are examples too.
   - **Where they are:** `packages/tokens/tokens.json`, the only place a value is written (step 2). The owner sees them all in `packages/tokens/generated/values.html`.
2. **Foundation: the values alone** (owner, 2026-12-24). One tokens file (colours, type, spacing, radii, lines, shadows, sizes, motion), named by role and generated into the Flutter theme and the web's CSS variables. The same step generates one page from that file, where the owner sees every value and its role by day and by night, in Arabic; no value is typed in the page by hand, and it shows no component. A component is built later, with the first screen that needs it and in the shape the owner approves on that screen (§3); the first one brings Widgetbook and the check of §5. The apps draw with the `material_ui` package instead of the framework's Material library, which Flutter 3.50 deprecates (slice D.13).
3. **The customer's order path, screen by screen** (§3), in the customer app.
4. **In parallel:** the rest of the customer app, the captain app, the restaurant app and the panel with the portal. One session at a time changes `core_ui` and the tokens. The web apps share the tokens and the rules, not the Flutter widgets.

### Where the apps differ

The customer app's values hold everywhere except here (owner, 2026-12-24). The names are the tokens' own; their numbers are in `packages/tokens/tokens.json`, under `apps` and in the groups it names.

|                        | Customer app              | Captain app                                       | Restaurant app                                                                                                              | Panel                                    |
| ---------------------- | ------------------------- | ------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------- |
| **Main action**        | Orange (`action`)         | `pick`: blue by day, ivory by night; never orange | Orange only for what happens by itself when nobody answers: «قبول» and «تأكيد الاستلام». «الطلب جاهز» is outlined in `pick` | `pick`; never orange                     |
| **Main button height** | `main`                    | `step`, full width                                | `main`                                                                                                                      | `desk`                                   |
| **Other buttons**      | `touch`, edge `line`      | `touch`, edge `outline`                           | `touch`, edge `line`                                                                                                        | `desk`, edge `line`; fields and menu too |
| **Smallest text**      | `caption`                 | `body`                                            | `caption`, but `body` for a new order's options and notes                                                                   | `caption`                                |
| **Card**               | Corner `lg`, padding `lg` | Corner `lg`, padding `lg`                         | Corner `lg`, padding `lg`                                                                                                   | Corner `md`, padding `md`                |
| **Badge height**       | `chip`                    | `chip`                                            | `chip`                                                                                                                      | `tag`                                    |

In every app:

- **Corners:** buttons, fields and badges are pills. A card, a tablet's navigation tile and a tick box keep their own corner even when they are pressed; a tick box is a square with the `sm` corner, since a circle means "choose one".
- **A state is never its colour alone:** it has a shape or a word too. The warning and error colours are almost the same for a person who does not tell red from green.
- **A message about a result stands on its state's ground** (owner, 2026-12-27): what failed on the error ground, what went well on the success ground, by day and by night, never as bare coloured words.
- **Solid red (`alarm`)**, with white text by day and by night, is for what cannot wait: the «طوارئ» button, the time strip and the edge of a late card, a late time in the panel. The edge alone is too weak at night (2.97:1), so the strip and its word carry the meaning.
- **Information (`info`)**, blue on light blue, is for the announcement banner and for alerts of that level.

Not judged yet, for the first screen of each app on a real device: reading in the sun and on a low-cost phone, and reading the countdown and the white on orange from across a kitchen. The owner portal was not part of the trial; its first screen decides whether it follows the panel.

## 3. One screen

One screen is finished, on a phone, before the next starts.

1. **Draw** the main state and the states that change the layout. Every other state the spec names (empty, loading, error, offline) is built in code from the shared patterns. Every screen of the customer app is drawn, one at a time (owner, 2026-12-23); in the other apps a simple screen made only of existing components is not drawn: it is built directly. Each drawing shows the screen by day and by night (CU U20). The layouts and colour names in the specs are a starting point: the approved drawing decides, and the screen's pull request updates the spec. What a screen does, its order of banners, its touch sizes and its readability rules stay as the spec says. Wherever the fox appears, its drawing is chosen or made by the [fox's rule](../brand/README.md#which-drawing-a-screen-uses). Every empty state has the fox and its button ([rule](../brand/README.md#every-empty-screen-has-the-fox)), and everything awaited shows the [mark that fills](../brand/README.md#the-loading-indicator).
2. **Approve.** The owner approves the whole screen, never each component alone.
3. **Split** it into parts and place each one (§4).
4. **Build** the missing parts, then the screen, over the logic that exists.
5. **See it.** The `critic` agent reviews the render (workflow §6), then the owner tries the screen on a phone. Corrections are made in the code.

## 4. Where a part lives

| Part                                                       | Home                                                       |
| ---------------------------------------------------------- | ---------------------------------------------------------- |
| A value: a colour, a space, a radius, a text style         | The tokens file                                            |
| A basic element: a button, a field, a badge, a sheet       | `packages/core_ui`, from its first use                     |
| Anything two apps use                                      | `packages/core_ui`                                         |
| Used by several screens of one app, like a restaurant card | A shared folder inside that app                            |
| Used by one screen                                         | Next to that screen; it moves up when a second one uses it |

Before a new component, in this order: use an existing one, set its properties, add a variant to it, compose it from existing ones. A new component is the last choice. A component of `core_ui` takes plain values and callbacks, never an API model or a provider, and its text arrives from the caller.

## 5. When a component is done

- Every value comes from the tokens.
- It has the states its screens need: default, pressed, disabled, loading, error.
- It works right to left, with long Arabic text and with the system font at 130%.
- Text contrast is at least 4.5:1, a control's outline or icon at least 3:1, and a touch target at least 48 dp (the panel is used with a mouse: 36 px). One exception (owner, 2026-12-23): white on the brand orange, 2.79:1, is allowed on a main action only, for a short bold text of at least 19 px and for its icon, in the customer and restaurant apps (§2). The same white also stands on three small marks there (owner, 2026-12-28): the chosen radio's dot, the ticked box's check and a counter (its number and its signs, on the menu's rows and in the cart); the shape or the words beside it say the same without the colour. Anything else on orange follows the rule.
- Its icons follow [their rules](../brand/icons.md): the ember and a line of 1.5.
- It is right by day and by night.
- A component of `core_ui` has its Widgetbook page and one golden test per state. Only components have golden tests; screens have none.
- It is used in a real screen that the owner has approved on a phone.

The first component adds a check to `pnpm verify` that refuses raw colours, sizes and text styles in `core_ui` and in the screens already designed.

## 6. Changing the look

After the direction is settled, the design is changed, never deleted and restarted. A design the owner likes later is noted and weighed when the order path is finished; it is then applied by changing tokens and components, so every screen follows. The reason: a restart throws away the approved screens along with the look, and none reaches the users.
