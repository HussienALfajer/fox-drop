# Design rules: the decision log

One sentence per rule, with its reason and its date. Every correction the owner makes lands here in the same session, gets a check in `scripts/figma/lint.js` when a machine can check it, and is applied to everything already drawn. The pages of each phase explain a rule at length; this log is what a session reads before it draws. A rule is the owner's unless it says otherwise, and the owner changes it when a flow needs it.

## Method

- Design work made before 2026-12-01, and the phase 5 to 7 work removed on 2026-12-06, is never read, restored or reused: the design starts from nothing (2026-12-01, 2026-12-06).
- Values and components are extracted from approved screens, never predicted: a pilot flow first, then one flow at a time, each starting with a study of its ideas (2026-12-06); one screen at a time from 2026-12-11, below.
- Each wave is approved in Figma before any of it is coded: a correction costs minutes in Figma and hours in code (2026-12-07).
- The grey wireframes are never a layout to follow (2026-12-06). From 2026-12-11 they and the phase 3 flows are not the source of a screen's states either: the code as it is and the spec are (owner, 2026-12-11).
- Phase 7 works one screen at a time, finished in Figma and in code before the next: a flow of several screens let states and components slip (owner, 2026-12-11).
- A screen's final page in the app's file holds instances of the published libraries only; every new component or block is built in «Components» first (owner, 2026-12-11).
- Blocks are grouped on their pages by role, never by screen, and where each is used is generated (`usedIn` in the registry), never written by hand (owner, 2026-12-11).
- If a part exists in the library it is an instance: a copy drawn by hand drifts from its source (2026-12-07). A core component may draw the final shape of a small part in place (a track, a mark); a block draws nothing of its own (below).
- Icons, buttons, links, badges and fields are never an exception to the rule above (2026-12-07).
- A block has no exception to the instance rule: every layer it shows is an instance of a library component. A part unique to one block becomes a private library component named with `_`, and a free content area the slot component `_Slot`. A drawing inside a block cannot be reused, checked or coded once; the lint's `block-drawn` check fails on any shape, text or painted frame a block draws itself (owner, 2026-12-13).
- A block's root draws nothing either: it only lays its parts out, and its surface is an instance of `Card` or `Pressable card`. The lint's `block-drawn` check counts a painted root as a drawing (owner, 2026-12-12).
- Text in a block is an instance of a text component of the page «Text» (`Heading`, `Title`, `Label`, `Body`, `Numeral`), one per family of text styles, with its size and its colour role as two properties and the words as a text property; a block never sets a style or a colour on a text of its own (owner, 2026-12-12).
- A part becomes a component or a block at its first appearance: the screen goes to code next and the code needs it either way. Replaces "at its second appearance" of 2026-12-07 (owner, 2026-12-11).
- An approved component is never redrawn, only extended; changing how an approved one looks is the owner's decision, as it reaches every screen already drawn (owner, 2026-12-11).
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
- Elevation and motion have no tokens: no approved screen uses a shadow, and the opacities below are drawing details (2026-12-07).
- One opacity is allowed: `bg/scrim`, black with transparency in both modes, the dim behind an open sheet and nowhere else (owner, 2026-12-09). The scrim is the `Scrim` component, laid by the screen behind its sheet and resized to it (owner, 2026-12-10).
- Three layer opacities are drawing details, not tokens, each approved in the customer order flow: the faded drop that is the track of the loading indicator, the faint stages to come on the order card's stage bar, and the faded photo of an unavailable dish (owner, 2026-12-09).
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
- The minus and the bin of the quantity stepper are round on four corners and its plus is drawn in place, not nested: the stepper is the add button, opened (2026-12-07). The plus sits at the end (the left in Arabic), where the add button it opens from sits, so a second press lands on it without moving; the minus or the bin sits at the start (owner, 2026-12-08). Drawing the plus and the minus in place is the one approved exception to the instance rule for buttons: the `Icon button` comes in 32 and 40, and the stepper's inner buttons are 28 and 36 so that they fit inside its frame, so an instance would not fit (owner, 2026-12-12). A pressed minus takes `bg/track` with its tightened corners, since its `bg/inset` is too close to the surface to show a press; the plus keeps its orange and the bin its pink (owner, 2026-12-12).
- The add control of a dish card floats 8 px from the bottom and end edges of the card or its photo (owner, 2026-12-09).
- A ribbon takes the corner of its photo: square on the edges it meets, round on its one free corner (owner, 2026-12-09). Any badge on a photo sits flush in that corner, whatever its kind or word (owner, 2026-12-12).
- A sheet rises from the bottom edge of the screen: round top corners, square bottom ones; the cart layer's `Dock` has the same shape (owner, 2026-12-09).
- A checkbox is a small box with the system's corner: three round corners and a square bottom end one (2026-12-09).

## Icons

- Every icon in the interface is an instance of `Icon/<name>`: Solar Linear on a 24 grid with the ember, one short segment of its outline in a second colour (2026-12-07).
- An icon is two stroked layers, `glyph` and `ember`, with no fills, both bound to `stroke/medium`: the shape scales, the stroke does not (2026-12-07).
- The colours of the two layers come as a pair chosen by the place, from the table of [`06-icons.md`](06-icons.md); the component's default is the quiet pair (2026-12-07).
- In a screen, an icon on the canvas, a card or a field is blue with the orange ember (`text/primary` and `icon/brand`), the small icon beside a fact (a time, a count, a code) too. An icon swapped into an instance keeps its component's quiet pair, so the pair is set again on every swap (owner, 2026-12-10).
- A count of dishes takes `Icon/cutlery`; `Icon/bag` stays for the cart and an order (owner, 2026-12-10).
- The ember never takes a status colour, an icon on an orange or a solid danger surface is white only, and a disabled icon is one colour: the ember is decoration and the glyph alone must read (2026-12-07; the danger surface added 2026-12-12).
- The ember sits nearest the top right of the grid in both reading directions; it is not mirrored (2026-12-07).
- A missing icon is named to the owner first, then redrawn by hand as strokes; a generated image never stands beside the line icons (2026-12-07).
- Every icon layer has round caps and joins, checked by the lint: square ends broke the family and hid a dot drawn as a short stroke (owner, 2026-12-11).
- An icon says what it means, not a neighbour of it: «report» is a flag, «cash» a banknote, «distance» a route, the expected time a stopwatch beside the clock (owner's review of the icons, 2026-12-11).

## Components

- Variant options are listed in one order: sizes from small to large, then `default`, `pressed`, `focused`, `disabled`, then the set's own states (2026-12-07).
- An interactive component has the four states `default`, `pressed`, `focused` and `disabled`; a field has no pressed state, because a press focuses it (2026-12-07).
- Disabled is one look for every kind: a `bg/track` fill, a `text/secondary` label and no outline (2026-12-07); a kind without a fill of its own (the `text` tone, the `ghost` icon button, a link) stays unfilled with a `text/secondary` label (owner, 2026-12-12).
- The loading drop takes the colour of the label it replaces, and an icon's glyph in a button takes the label's colour, in every tone, the `light` one included (owner, 2026-12-12).
- The button tones are drawn in three sets by family, `Button` (filled), `Outline button` and `Text button` (the `text` and `light` tones), since one set had passed 30 variants; each set has a board that shows its icon in every size and state (owner, 2026-12-12).
- A control smaller than 48 px gets a 48 px touch area in code, not in the drawing (2026-12-07). Two exceptions keep the size of what holds them: a link inside a sentence, where a 48 box would open the line, keeps the height of its text (owner, 2026-12-08); and a button inside a field, such as the search field's clear button, is 48 wide and as high as the field (44), since the field's approved height stays (owner, 2026-12-08).
- A link always goes somewhere; an action done in place is a button (2026-12-07).
- A chip chooses and never runs an action; a badge is read and never pressed (2026-12-07).
- A destructive action takes two steps, `danger` then `danger-solid`, and a red fill never stands beside the orange one (2026-12-07).
- A status always says its state in words, and an error state always shows its message: the colour never stands alone (2026-12-07).
- A bar never stands alone: the meter has its sentence, the timer its digits, the stage bar the order card's stage name (2026-12-07).
- The fox rides the meter only for the customer and only where the goal is good news; the fox never turns angry or red (2026-12-07).
- A card pressed as a whole is a `Pressable card`, the card surface with the four states and its content in a slot; a disabled pressable card keeps its look, and its content says that it cannot be pressed, with the photo faded and the text in `text/secondary` (owner, 2026-12-12).
- The focus ring is one component, `Focus ring`, in two shapes: `box` for cards and buttons and `pill` for chips and capsules; a component or a block that takes focus places it over itself, 4 px outside, in its focused state (owner, 2026-12-12).
- A selected card takes an outline and a check, never a fill; a choice of one or two words is a chip (2026-12-07).
- A card's title wraps onto more lines with the step badge beside its start, and the header of a selected card keeps room at its end for the check, which no title or action ever runs under (owner, 2026-12-12).
- A selected checkbox is an orange fill with a white check, the same mark as the selected Option chip's check: one sign of «chosen» inside a choice, beside the blue of a selected surface (owner, 2026-12-09).
- A description says what a component means and when it is used, never a pixel, a hex, a token value, a date or a note to self: the drawing holds the values (2026-12-07).
- Every hidden layer is wired to a boolean property and no layer keeps a default name: a dead layer is deleted (2026-12-07).
- Every board shows every variant, with a dark copy (2026-12-07).
- The order's stages are their own component, `Stage bar` (the current stage fills over time). The `Step bar` is removed: the stage bar took its place (owner, 2026-12-09). Its variants are the order's states only: `Step` 1 to 4 and `done`; `Step=5` matched no state and is removed (owner, 2026-12-12).
- The timer's time keeps one width, wide enough for «+00:00», so its bar never jumps when it turns late (owner, 2026-12-12).
- The meter's only mark is the fox's head, an instance of `Fox / head / …` from «Fox Drop · Brand»; the meter with an orange marker is removed, and no fox artwork is copied locally into «Components» (owner, 2026-12-09).
- Every drawing of the identity lives in «Fox Drop · Brand» (the former «Fox Drop · Character», same file): the fox, the stickers, the logo's marks and lockups, the app icon, the missing-photo placeholders and, as a private reference, the brand pack's guideline boards. «Tokens» holds only values and «Components» only interface parts; a screen or a component takes an identity drawing as an instance from «Brand», never a local copy (owner, 2026-12-09).
- A missing photo shows the brand's placeholder (`Placeholder / light`, and `Placeholder / dark` over it, shown by the boolean `color/is-dark`), never an icon on a flat fill (owner, 2026-12-09).
- The quantity stepper shows 2 by default; its `min` and `min-locked` states show a fixed 1, since the quantity is always 1 there (2026-12-09).
- The stepper's quantity stays on one line and widens from its minimum width, so a long number widens the stepper rather than wrapping (owner, 2026-12-12).
- Every set on a component page is shown with the name of each state above it, on the canvas ground, in light and on the page's one dark board; a sample that needs another ground (an orange surface, a photo) sits on its own canvas board beside its set (owner, 2026-12-09).
- An unavailable dish says «غير متوفر حالياً» in place of its description, fades its photo and disables its add control (owner, 2026-12-09).
- The middle thumb is 56, the size of the photo on an approved cart line; the thumb's three sizes are 48, 56 and 96 (owner, 2026-12-12). The Basics board «Basics · in use» shows an unavailable dish's faded photo on a thumb, the one faded thumb the lint lets through outside the item tile and row.
- A cart line is never disabled: an item that cannot be sent is its unavailable problem, with its fix in the line (2026-12-09).
- The filled star and heart are signature icons: two filled layers in the drop style, not strokes ([`06-icons.md`](06-icons.md)) (2026-12-09). Their orange is a large part cut from the body by a curve, never a straight chord: the star's whole right arm, the heart's whole right lobe (owner, 2026-12-09).
- In an option group, a choice of several is a list of `Checkbox row`, a choice of one is `Option chip`; there is no radio row (owner, 2026-12-09).
- A choice component carries `Selected` as its own property beside `State`, so every state is drawn free and selected: a selected chip tightens its round corners when pressed, takes the ring in its own box shape when focused, and when disabled keeps its box shape with a quiet `text/secondary` mark, never an orange one (owner, 2026-12-12).
- A button over a photo is the `light` tone, pinned to the light mode so that it reads over any picture in both modes; «اطلب الآن» alone stays orange (owner, 2026-12-09).
- The countdown button carries an orange outline around its label while it counts: the label says the action, so the orange is not alone (owner, 2026-12-09).
- The logo is a `Logo / …` component of «Fox Drop · Brand» (`Logo / mark / ivory` on the orange surface); a screen places it and never draws the drop and its fox again (owner, 2026-12-09; it left «Components» the same day).
- An unavailable dish says «غير متوفر حالياً» in its second line (the description of a row, the price of a tile, which has no description), fades its photo and shows its add control disabled (owner, 2026-12-09).
- The active-order card shows the fox of its stage, `Fox / order / <stage>` from «Brand» (on the way: `Fox / order / riding`, the orange scooter); the `Fox / pose / …` drawings are not used there (owner, 2026-12-10).
- A block is built exactly as its approved study in the flow's working file (07 flow): no shape is simplified on the way. The bottom bar keeps its wave around each tab and the time-of-day title its hand-drawn underline (owner, 2026-12-10); each is a private component (`_`) placed in the block, not a shape drawn in it (owner, 2026-12-13). A later owner decision is the only change.
- **A section header is one block for every Home section** (owner, 2026-12-13): `Section header` takes its title from `Heading` (small, primary) and its line from `Body` (small, secondary), shows «عرض الكل» by the `Show link` toggle and the line by `Show subtitle`. Its `time-of-day` kind adds the meal sticker at the start, the hand-drawn orange line under the title (the private `_Title underline`, which takes the title's width) and the sky sticker beside it, so the time-of-day section places it and draws no header of its own. The title and the line stay on one line each, and a long one ends with an ellipsis rather than pushing the link.
- **A message strip is the library `Status strip`, in the page or at the top of the screen** (owner, 2026-12-13): no block draws its own strip. `Placement` `inline` sits in the page with the buttons' shape; `top` runs the full width from under the phone status bar, square, on its own tone, and stays pinned above the top block while a state of the app holds: no connection is `neutral` with «إعادة المحاولة» and the age of what is shown, its message in `text/primary`; new terms are `warning` with «مراجعة»; a suspended account is `danger` with «التفاصيل». A Home section that fails to load keeps its `Section header`, without «عرض الكل», and shows the `neutral` inline strip with «إعادة المحاولة» in place of its content; the rest of the screen stays. The link's `retrying` state shows the drop in place of the word while the same request runs again, and a second failure returns it to `default` with no toast. A failed load is never red, because it is not the person's mistake. The former blocks `Section error` and `Top status strip` were removed.
- **A category tile names its category with library parts** (owner, 2026-12-13): `Category tile` is the sticker at 72 and, under it, the name on one row of `size/32`. The unchosen name is `Label` (medium, primary); the chosen one is the small `Chip`, selected, which gives the `bg/selected` box shape that the sticker rule asks for. The whole tile is the press: while pressed, an unchosen name shows as the small `Chip` pressed and a chosen `Chip` takes its pressed corners; keyboard focus puts the box `Focus ring` round the whole tile. Every state has the same height, so the row never moves when a category is chosen. The name stays on one line, up to the tile's width, and a long one ends with an ellipsis. While the row loads, a `Skeleton` circle stands for each sticker and a line for each name. A category is never disabled.
- **The address capsule is the library `Capsule` with its own content** (owner, 2026-12-13): `Address capsule` is `Capsule` with the private `_Address capsule content` swapped in, in four kinds by three states. `chosen` says «التوصيل إلى» in `Body` small primary, then the area in `Title` small primary, then the chevron; `none` asks «حدّد عنوان التوصيل» with the pin; `outside` says «خارج منطقة التوصيل» with the alert icon, its glyph `text/danger`; `far` says «بعيد عن موقعك الحالي» with the pin, its glyph `text/warning`. The lead is primary, not secondary, because secondary text on the pressed `bg/track` falls under 4.5. The area name keeps to one line and ends with an ellipsis before the bell. A press opens the address picker; keyboard focus puts the pill `Focus ring` round it; it is never disabled.
- **The cart layer is the library `Dock` with its own content** (owner, 2026-12-14): `Cart layer` is `Dock` with the private `_Cart layer content` swapped in. The sentence is `Label` medium in its tone: primary on the way to the minimum order or free delivery, success when delivery is free, danger above the maximum order, warning when the restaurant is closed. Under it the `Meter` follows the open goal, and the `Price button` opens the cart with the count and the total; above the maximum there is no meter and the button is disabled; when closed the button still opens the cart. `updating` keeps the last sentence and meter while the `Price button` shows `loading`, until the changed cart's new total arrives.
- **A sheet is the library `Sheet`, with its content in the slot** (owner, 2026-12-13): no block draws its own sheet. `Sheet` is the canvas ground with round top corners, square bottom ones and the handle; `dragging` darkens the handle while the finger holds it. It hugs its content up to nine tenths of the screen, then the content scrolls; code adds the phone's bottom safe area under the padding. A tap on the `Scrim` or a drag down closes every sheet, the sign-in, account-status and far-pin sheets alike, so a sheet never traps the person; what must stay in view after it closes stays on the screen itself, as a suspended account keeps its `danger` top strip, whose «التفاصيل» opens the sheet again. A sheet's title is `Heading` `md` and its text `Body` `md` `secondary`; a sheet with a picture or an icon (the fox scene of sign-in, the pin of far-pin) centres its text, a sheet without one starts it. The account-status title says the same as its strip, «حسابك موقوف مؤقتاً», and the text explains the review.
- A Home screen holds only instances, layout frames and text: its loading placeholders are `Skeleton`, a failed section and the no-connection and account strips are `Status strip`, and its sheets are `Bottom sheet` over a `Scrim` (owner, 2026-12-10).
- **A loading screen stays still** (owner, 2026-12-13): a `Skeleton` has no shimmer and no pulse. The orange top of the home screen never waits: it shows at once with the logo and the greeting, and skeletons stand only for the parts below it, each in the shape and size of the part it stands for.
- The time-of-day section's gradient is bound, never raw: its top stop is the meal's `color/bg/meal-*` role and its bottom stop `color/bg/canvas`, so in dark mode it fades from a warm dark tint into the dark canvas (owner, 2026-12-10).
- Restaurant cards are one height: the first line of the info keeps the height of its tallest content (the «جديد» tag), so a new restaurant beside a rated one does not stand taller (owner, 2026-12-10).
- Wherever the stage bar is shown, it sits on its `bg/selected` ground with the stage named above it, as on the order card (owner, 2026-12-09).
- The order card follows the study's stages: waiting is stage 1, cooking 2, on the way and late 3, at the door 4; delivered and the two ratings show every stage done (`Stage bar` `Step=done`). The card keeps one height in every stage: its footer is 40 high, with or without a button (owner, 2026-12-10).
- A component whose look depends on its ground is shown on that ground beside its set: the filled `Tag` on a card, the `light` button tone in all its states over a photo (owner, 2026-12-09).
- A sample price in the libraries and the screens is in «ل.س», with a no-break space (owner, 2026-12-09).
- A place that cannot take an order now still shows what it sells: the menu stays, every add control is disabled, and a status strip at the top says why in words (2026-12-09).
- While an order is being sent the cart is locked: its steppers and links are disabled and the send button is in its loading state (2026-12-09).
- A total is never shown when it cannot be trusted: offline or after a failed quote the money card and the equivalents are hidden and the send button is disabled; while a new quote is on its way the old numbers turn `text/secondary` (2026-12-09).
- A question that stops a step (another restaurant's cart, the notification permission, the far pin) rises as a sheet over the screen and its scrim, with the spec's sentence and its two answers; the far pin is the `far-pin` kind of the `Bottom sheet` block (2026-12-09; a kind of that block, not a block of its own, since the Blocks review, owner, 2026-12-13). Closing it by the scrim or a drag down stays on checkout and sends nothing; the next «تأكيد الطلب» asks again.
- A price never wraps away from «ل.س»: a no-break space joins the amount and the currency (lint `price-wrap`, 2026-12-09).

## Contrast

Measured (WCAG 2) from the bound roles in both modes. A pair under its floor (4.5 for text, 3 for large text, icons and outlines) fails unless it is listed here.

- White on orange (2.79) is accepted for a bold label of 16 px or larger, for a white icon on an orange fill, and for a number of one or two digits in a count or a step badge, and «99+» in a count badge (owner, 2026-12-12); an amount sits in its own light capsule (2026-12-07).
- So the text components offer `on-brand` from 16 px up only: `Heading` from `sm` and `Title` from `md`, and `Numeral` in every size; a smaller white text on orange sits in a capsule (owner, 2026-12-12). Their `on-selected` and `on-brand` tones are drawn for the dark card and the orange ground that a block gives them, so the lint measures them only there; the page shows them on their own tiles.
- The orange never stands alone as the only cue: it always carries a label or an icon (2026-12-07).
- Orange stays the colour of actions and may also be a brand surface: one per screen at most, in a brand moment, each use approved by the owner in its flow. The first is the top block of the customer home. On it: only white bold text of 16 px or larger, smaller text in a capsule of the mode's surface (light in light mode, dark in dark mode, as the search field; owner left the choice to Claude, 2026-12-08), the drop logo white, and no orange button. It is never a status, never the ground of a list or a form, and never a tint (owner, 2026-12-08; replaces "the orange is not a header or a background block" of 2026-12-06).
- The second approved brand surface is the offer coupon of the customer restaurant page, shown only while a visible code covers the restaurant: white bold text of 16 px, the code in a light capsule (owner, 2026-12-09).
- The third approved brand surface is the total block of the customer cart's money card, joined to the card's bottom and taking its square corner: «المجموع» in white bold, the amount in a capsule of the mode's surface; it is read, never pressed, and the owner accepted it above the orange send button (owner, 2026-12-09).
- On the brand surface of the customer home (owner, 2026-12-08): the address capsule hugs its text up to the room left before the bell, and a long neighbourhood ends in an ellipsis; a status capsule (outside the zone, far from the phone) keeps the surface ground and colours only its icon's glyph with the status (red outside the zone, amber far from the phone), its ember `text/primary` (owner, 2026-12-13); the dots of the slides are a white pill for the shown slide and white rings for the others, never dimmed by opacity: the `on-brand` tone of `Carousel dots`, the same in light and dark (owner, 2026-12-13). Maintenance is the blocking screen CU-36 with the maintenance scene, never a strip on the home.
- **A carousel holds six slides at most** (owner, 2026-12-13): on the home top block, the greeting and up to five ads. `Carousel dots` has a dot per slide, two to six, the current one long and the first on the start (right) side; under the banners the dots are the `default` tone, on the orange top the `on-brand` tone.
- One section of the customer home, what suits the time of day, carries a soft colour of its time that fades down into the canvas: the only gradient and the only tint in the system, an exception to "never a tint" and to the flat surfaces, approved in its flow (owner, 2026-12-08). Text on it keeps its roles and its contrast is measured on the tint's strongest point.
- The chosen tab of the customer app's bottom bar carries a thin full orange ring around its raised circle, with its name under it: the one place where orange marks «chosen», beside the blue (ivory in dark) bar, which stays the selected surface (owner, 2026-12-08).
- Card and field outlines (1.4 to 1.6) are decorative: the fill separates the surface, and selection and focus use `border/selected` at 2 px (2026-12-07).
- The meter's fill is `bg/selected` (7.31 on its track, 11.59 in dark), because orange on the track is 2.11 (2026-12-07). Its only mark is the fox's head, so no orange sits on the track (2026-12-09).
- The orange loading drop on the ivory canvas measures 2.68: an accepted brand exception, since the drop is the mark of a wait and the screen or control around it says what is loading (owner, 2026-12-12).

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
- A state's note card sits above its screen, never touching it: at least 40 px between them, room for the screen's name, which Figma draws above the frame. A section code is joined to its number with a no-break space («CU §8.1»), so a line never splits it (owner, 2026-12-10).
- The specimen page of «Fox Drop · Tokens» is documentation: its captions and frames have a neutral style of their own, outside the rules above (2026-12-07).

## Fixed by the first full lint

Two findings changed what is seen; the owner left the choice to Claude (2026-12-07).

- On a `bg/track` ground a label is `text/primary`, never `text/accent`: orange on the dark track is 4.33, under 4.5. So a pressed `text` button and the price of a pressed option chip turn ivory in dark; in light both roles are the same blue and nothing changes.
- The amount capsule of the price button hugs its amount: a fixed width of 80 was not a step of the size scale and would clip a long amount.
