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
   - **What comes next:** the values are tried on one screen each of the captain app, the restaurant app and the panel, and may still change there, before they are settled. Until then no component is built, and the values stay in the prototype's own `tokens.json`, outside Git.
2. **Foundation: the values alone** (owner, 2026-12-24). One tokens file (colours, type, spacing, radii, lines, shadows, sizes, motion), named by role and generated into the Flutter theme and the web's CSS variables. A component is built later, with the first screen that needs it and in the shape the owner approves on that screen (§3); the first one brings Widgetbook and the check of §5. The apps move from the framework's Material library (deprecated in Flutter 3.50) to the `material_ui` package before the first component is built.
3. **The customer's order path, screen by screen** (§3), in the customer app.
4. **In parallel:** the rest of the customer app, the captain app, the restaurant app and the panel with the portal. One session at a time changes `core_ui` and the tokens. The web apps share the tokens and the rules, not the Flutter widgets.

## 3. One screen

One screen is finished, on a phone, before the next starts.

1. **Draw** the main state and the states that change the layout. Every other state the spec names (empty, loading, error, offline) is built in code from the shared patterns. Every screen of the customer app is drawn, one at a time (owner, 2026-12-23); in the other apps a simple screen made only of existing components is not drawn: it is built directly. Each drawing shows the screen by day and by night (CU U20). The layouts and colour names in the specs are a starting point: the approved drawing decides, and the screen's pull request updates the spec. What a screen does, its order of banners, its touch sizes and its readability rules stay as the spec says.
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
- Text contrast is at least 4.5:1, a control's outline or icon at least 3:1, and a touch target at least 48 dp. One exception (owner, 2026-12-23): white on the brand orange, 2.79:1, is allowed on a main action only, for a short bold text of at least 19 px and for its icon. Anything else on orange follows the rule.
- It is right by day and by night.
- A component of `core_ui` has its Widgetbook page and one golden test per state. Only components have golden tests; screens have none.
- It is used in a real screen that the owner has approved on a phone.

The first component adds a check to `pnpm verify` that refuses raw colours, sizes and text styles in `core_ui` and in the screens already designed.

## 6. Changing the look

After the direction is settled, the design is changed, never deleted and restarted. A design the owner likes later is noted and weighed when the order path is finished; it is then applied by changing tokens and components, so every screen follows. The reason: a restart throws away the approved screens along with the look, and none reaches the users.
