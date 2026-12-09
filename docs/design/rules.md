# Design rules: the decision log

One sentence per rule, with its reason and its date. Every correction the owner makes lands here in the same session, gets a check in `scripts/figma/lint.js` when a machine can check it, and is applied to everything already drawn. The pages of each phase explain a rule at length; this log is what a session reads before it draws. A rule is the owner's unless it says otherwise, and the owner changes it when a flow needs it.

## Method

- Design work made before 2026-12-01, and the phase 5 to 7 work removed on 2026-12-06, is never read, restored or reused: the design starts from nothing (2026-12-01, 2026-12-06).
- Values and components are extracted from approved screens, never predicted: a pilot flow first, then one flow at a time, each starting with a study of its ideas (2026-12-06).
- Each wave is approved in Figma before any of it is coded: a correction costs minutes in Figma and hours in code (2026-12-07).
- The grey wireframes are a checklist of states and texts, read after the direction is chosen, never a layout to follow (2026-12-06).
- If a part exists in the library it is an instance; the three exceptions are a leaf shape of an atom, a part unique to one component and a free content area (a slot): a copy drawn by hand drifts from its source (2026-12-07).
- Icons, buttons, links, badges and fields are never an exception to the rule above (2026-12-07).
- A part becomes a component at its second appearance, or at its first when it is interactive and has states: earlier is a guess, later is a copy (2026-12-07).
- The registry is generated from Figma and the same component, property and option names are used in Figma, Dart and React: one name removes the mapping (2026-12-07).
- Figma's Code Connect is not used: the registry already maps each component, property and option to its code name and path, and Code Connect has no official Flutter support (owner, 2026-12-09).
- Nothing is generated ahead of need: an icon, a token or a component is made when a flow first asks for it (2026-12-07).
- The layout of the phase 5 pilot screens does not bind phase 7: the pilot was there to extract the colours and the tokens. The customer order flow studies its layout again with the whole kit (tokens, rules, components, the fox), as new directions beside the pilot's layout rebuilt from the library as a baseline; the pilot's two structural choices (the cart and the checkout as one screen, the item as a full page) are open in that study. The kit itself stays (2026-12-08). Of the four new directions and the baseline drawn that day, the owner chose the baseline, to be developed and improved in the flow; the other four were deleted.

## Tokens

- A design uses a role (`color/*`), never a raw colour (`palette/*`): the roles are what changes between light and dark (2026-12-07).
- Every role is an alias of a palette colour in both modes, never a copied value: one edit of the palette reaches every role (2026-12-07).
- Every paint, stroke weight, corner radius, padding, gap and fixed size is bound to a variable; only the text carets and the fox heads' colours stay raw, as drawing details (2026-12-07).
- One family variable, `font/family/base`, feeds every text style: the switch to CoFo Sans Pro Arabic is one value (2026-12-07).
- The type has three weights only, Medium, Bold and Black: CoFo Sans Pro Arabic has no SemiBold (2026-12-07).
- Every text node carries a text style, with no local override: the styles are the type scale (2026-12-07).
- Elevation and motion have no tokens: no approved screen uses a shadow or an opacity (2026-12-07).
- One opacity is allowed: `bg/scrim`, black with transparency in both modes, the dim behind an open sheet and nowhere else (owner, 2026-12-09).
- The dark theme stays black, ivory and orange; blue is not brought into it as a general rule (2026-12-07).
- Every variable carries explicit scopes and its code name for the web, Android and iOS: the pickers stay clean and the export needs no mapping (2026-12-07).

## Shape

- A box has `radius/sm` on three corners and a square bottom end corner (`radius/none`; the bottom left in Arabic): the square corner is the system's one signature (2026-12-07).
- A pressed box tightens its round corners to `radius/xs` with no colour change; a kind without a fill shows a `bg/track` fill instead (2026-12-07).
- The focus ring is 2 px of `border/selected`, 4 px outside the shape, with `radius/md` on its round corners; a link's ring hugs its label (2026-12-07).
- A pill and a circle are `radius/full` on four corners: what is read or chosen is round, what acts or says «you are here» carries the square corner (2026-12-07).
- A field keeps one shape and one size in every state; its state shows in the outline and the fill only: a shape that changes while the user types reads as a fault (2026-12-07).
- A component keeps its size in every state: outlines are drawn inside the layout box, and a loading button hides its label by opacity (2026-12-07).
- Every card carries the square corner and nothing sits in it. The orange ember that filled it (2026-12-07) is removed: on a card full of content it distracts (owner, 2026-12-08). The ember stays in the icons.
- A thing is a box with the square corner and a person is a circle, so a dish and a captain never look alike (2026-12-07).
- The minus and the bin of the quantity stepper are round on four corners and its plus is drawn in place, not nested: the stepper is the add button, opened (2026-12-07). The plus sits at the end (the left in Arabic), where the add button it opens from sits, so a second press lands on it without moving; the minus or the bin sits at the start (owner, 2026-12-08).

## Icons

- Every icon in the interface is an instance of `Icon/<name>`: Solar Linear on a 24 grid with the ember, one short segment of its outline in a second colour (2026-12-07).
- An icon is two stroked layers, `glyph` and `ember`, with no fills, both bound to `stroke/medium`: the shape scales, the stroke does not (2026-12-07).
- The colours of the two layers come as a pair chosen by the place, from the table of [`06-icons.md`](06-icons.md); the component's default is the quiet pair (2026-12-07).
- The ember never takes a status colour, an icon on an orange surface is white only, and a disabled icon is one colour: the ember is decoration and the glyph alone must read (2026-12-07).
- The ember sits nearest the top right of the grid in both reading directions; it is not mirrored (2026-12-07).
- A missing icon is named to the owner first, then redrawn by hand as strokes; a generated image never stands beside the line icons (2026-12-07).

## Components

- Variant options are listed in one order: sizes from small to large, then `default`, `pressed`, `focused`, `disabled`, then the set's own states (2026-12-07).
- An interactive component has the four states `default`, `pressed`, `focused` and `disabled`; a field has no pressed state, because a press focuses it (2026-12-07).
- Disabled is one look for every kind: a `bg/track` fill, a `text/secondary` label and no outline (2026-12-07).
- A control smaller than 48 px gets a 48 px touch area in code, not in the drawing (2026-12-07). Two exceptions keep the size of what holds them: a link inside a sentence, where a 48 box would open the line, keeps the height of its text (owner, 2026-12-08); and a button inside a field, such as the search field's clear button, is 48 wide and as high as the field (44), since the field's approved height stays (owner, 2026-12-08).
- A link always goes somewhere; an action done in place is a button (2026-12-07).
- A chip chooses and never runs an action; a badge is read and never pressed (2026-12-07).
- A destructive action takes two steps, `danger` then `danger-solid`, and a red fill never stands beside the orange one (2026-12-07).
- A status always says its state in words, and an error state always shows its message: the colour never stands alone (2026-12-07).
- A bar never stands alone: the meter has its sentence, the timer its digits, the step bar its step names (2026-12-07).
- The fox rides the meter only for the customer and only where the goal is good news; the fox never turns angry or red (2026-12-07).
- A selected card takes an outline and a check, never a fill; a choice of one or two words is a chip (2026-12-07).
- A selected checkbox is an orange fill with a white check, the same mark as the selected Option chip's check: one sign of «chosen» inside a choice, beside the blue of a selected surface (owner, 2026-12-09).
- A description says what a component means and when it is used, never a pixel, a hex, a token value, a date or a note to self: the drawing holds the values (2026-12-07).
- Every hidden layer is wired to a boolean property and no layer keeps a default name: a dead layer is deleted (2026-12-07).
- Every board shows every variant, with a dark copy (2026-12-07).

## Contrast

Measured (WCAG 2) from the bound roles in both modes. A pair under its floor (4.5 for text, 3 for large text, icons and outlines) fails unless it is listed here.

- White on orange (2.79) is accepted for a bold label of 16 px or larger, for a white icon on an orange fill, and for a number of one or two digits in a count or a step badge; an amount sits in its own light capsule (2026-12-07).
- The orange never stands alone as the only cue: it always carries a label or an icon (2026-12-07).
- Orange stays the colour of actions and may also be a brand surface: one per screen at most, in a brand moment, each use approved by the owner in its flow. The first is the top block of the customer home. On it: only white bold text of 16 px or larger, smaller text in a capsule of the mode's surface (light in light mode, dark in dark mode, as the search field; owner left the choice to Claude, 2026-12-08), the drop logo white, and no orange button. It is never a status, never the ground of a list or a form, and never a tint (owner, 2026-12-08; replaces "the orange is not a header or a background block" of 2026-12-06).
- The second approved brand surface is the offer coupon of the customer restaurant page, shown only while a visible code covers the restaurant: white bold text of 16 px, the code in a light capsule (owner, 2026-12-09).
- The third approved brand surface is the total block of the customer cart's money card, joined to the card's bottom and taking its square corner: «المجموع» in white bold, the amount in a capsule of the mode's surface; it is read, never pressed, and the owner accepted it above the orange send button (owner, 2026-12-09).
- On the brand surface of the customer home (owner, 2026-12-08): the address capsule hugs its text up to the room left before the bell, and a long neighbourhood ends in an ellipsis; a status capsule (outside the zone, far from the phone) colours its icon's glyph with the status and its ember `text/primary`; the dots of several ads are a white pill for the shown ad and white rings for the others, never dimmed by opacity. Maintenance is the blocking screen CU-36 with the maintenance scene, never a strip on the home.
- One section of the customer home, what suits the time of day, carries a soft colour of its time that fades down into the canvas: the only gradient and the only tint in the system, an exception to "never a tint" and to the flat surfaces, approved in its flow (owner, 2026-12-08). Text on it keeps its roles and its contrast is measured on the tint's strongest point.
- The chosen tab of the customer app's bottom bar carries a thin full orange ring around its raised circle, with its name under it: the one place where orange marks «chosen», beside the blue (ivory in dark) bar, which stays the selected surface (owner, 2026-12-08).
- Card and field outlines (1.4 to 1.6) are decorative: the fill separates the surface, and selection and focus use `border/selected` at 2 px (2026-12-07).
- The meter's fill is `bg/selected` and the orange is only its marker, because orange on the track is 2.11 (2026-12-07).

## Code

Checked by `scripts/raw-values.mjs` in `verify` (DS.5; how it works: [`docs/code/packages/design-tokens.md`](../code/packages/design-tokens.md)).

- No raw design value in the apps' and shared packages' code: a colour, a size or spacing number, or a hand-made text style is read from a token (`core_theme`, the Tailwind theme), so a change in Figma reaches every screen (2026-12-08).
- The Material defaults that bypass the tokens count as raw values too: `Icons.*`, a `colorScheme` or `textTheme` read (`Theme.of(…).colorScheme`, or through a variable) and `ThemeData(`. No new Material icon or theme read is added (owner, 2026-12-08).
- The values already in the code are counted per file in `scripts/raw-values.allowlist.json`, which only shrinks: never above `origin/main`'s, no new entry, no inline escape, and none for a design package (`core_ui`). Each flow's code slice of phase 7 lowers it for the screens it rebuilds. A genuine new exception becomes a scope rule here, by the owner's decision (owner, 2026-12-08).
- Out of scope by rule: tests, generated files, the packages that define the values (`core_theme`, `design-tokens`), and print units (`mm`, `cm`, `pt`; `receipt-print.css`): paper, not design (2026-12-08).

## Figma craft

Found by Claude while building; each is a check of the lint or a line of `.claude/rules/design.md`.

- A size variable is never bound on the root of a component whose instances are resized (an icon): the binding overrides the size of every instance. The instance is bound instead (2026-12-07).
- The fallback colour stored in a bound paint equals the variable's value in the mode of its board: a stale fallback shows a wrong colour wherever the variable fails to load (2026-12-07).
- The specimen page of «Fox Drop · Tokens» is documentation: its captions and frames have a neutral style of their own, outside the rules above (2026-12-07).

## Fixed by the first full lint

Two findings changed what is seen; the owner left the choice to Claude (2026-12-07).

- On a `bg/track` ground a label is `text/primary`, never `text/accent`: orange on the dark track is 4.33, under 4.5. So a pressed `text` button and the price of a pressed option chip turn ivory in dark; in light both roles are the same blue and nothing changes.
- The amount capsule of the price button hugs its amount: a fixed width of 80 was not a step of the size scale and would clip a long amount.
