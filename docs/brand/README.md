# FOX DROP brand files

The logo, the app icon and the logo's rules, from the owner's identity pack (V1.1, 2026-11-21), and the fox character, from the owner (2026-12-23) and, since then, drawn for the screen that needs it. Every drawing is an SVG source: a PNG at any size is made from it where it is needed and is not kept here. Only the character sheet is a PNG: tracing it to vectors spoils an eye, the forehead, an ear and the shoes. The pack's boards and PNG files left the repository on 2026-12-23; Git history holds them.

## The logo and the app icon

| File                                                   | What                                                                                                                                                         |
| ------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `logo/lockups/lockup-<layout>-<script>.svg`            | The four lockups: horizontal and vertical, Arabic and Latin, for a light ground                                                                              |
| `logo/mark/mark-orange.svg`, `-blue`, `-ivory`         | The fox mark in one colour. The fox itself is transparent and shows what is behind it                                                                        |
| `logo/mark/mark-<pin>-on-<fox>-drop.svg`               | The mark with a solid fox, for a photo or a map: `orange-on-ivory`, `blue-on-ivory` and `ivory-on-blue`. The first colour is the pin's, the second the fox's |
| `app-icon/svg/app-icon-white-fox-on-orange-square.svg` | The app icon. Each system cuts its own corners; the single-colour version is the same fox, recoloured                                                        |

The six mark files share one frame that touches the drawing, so one replaces another in place, and a width set on the file is the mark's own width.

## The fox character

| File                                          | What                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| --------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `character/fox-character-sheet.png`           | The reference for every new drawing of the fox: the main pose, four views and four poses, 1672 × 941, on its own ivory ground                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| `character/heads/fox-head-<name>.svg`         | Nine heads in the logo's three colours: `happy`, `smile`, `wink`, `sorry`, `asleep`, `celebrate`, `cooking`, `riding`, `delivering`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| `character/poses/fox-pose-<name>.svg`         | Three full-body poses: `cooking`, `riding`, `at-door`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `character/scenes/fox-scene-<name>.svg`       | Thirty-four scenes. The time of day: `morning`, `noon`, `evening`, `night`. A state: `asleep`, `maintenance`, `outside-zone`, `emergency-stop`, `update`, `offline`, `sign-in`, `empty-cart`, `locate`, `location-off`, `zone-voted`, `no-restaurants`. Nothing here: `no-results`, `no-notifications`, `no-orders`, `gone`, `expired` (a cart whose day has passed). Signing in: `number-ask`, `number-short`, `number-not-on-whatsapp`, `code-sent`, `code-not-arrived`, `code-wrong`, `code-expired`, `code-attempts-spent`, `code-not-sent`, `app-not-verified`, `number-verified`. The details of a new account: `details-ask`, `details-missing` |
| `character/ride/fox-ride-<direction>.svg`     | The captain on the map: the fox on his scooter in nine directions, `n` to `s` by the west; the app mirrors seven of them for the east                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `character/order-stages/fox-order-<name>.svg` | Eight order stages: `waiting`, `cooking`, `ready`, `riding`, `at-door`, `delivered`, `late`, `rating`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |

- The names say what a drawing shows. Which screen uses which drawing is decided with the screens ([design method](../process/design-method.md)), by the [rule below](#which-drawing-a-screen-uses).
- Each drawing sits in a square frame on a transparent ground; only the sheet has a ground of its own.
- Every scene but `empty-cart` is cut at the waist or the legs, so it is made to stand on the edge of a card or a screen. The cut ends up to 20 units above the frame's bottom (of 1024).
- The order stages carry a cream outline that shows on a dark ground. The heads, poses and scenes have none, so their thin blue lines (the speed lines of `riding`, the signal of `offline`, the dotted path of `outside-zone`) fade on a dark ground. The customer app draws the signal of `offline` in the drawings' light blue at night (owner, 2026-12-25).
- The customer app shows a head alone beside a short line: the running order's thin bar, and the cart on a restaurant's page (`smile` below the minimum order, `happy` toward free delivery, `wink` near it, `celebrate` when it is reached; `cooking` while the restaurant is busy, `asleep` when it is closed, `sorry` when it is paused or does not deliver there). In the cart itself he stands beside what is left, with the same faces, and beside what stops the order: at the top, and over the button once that one is scrolled away. So he does in checkout: `sorry` beside what stops the order, `smile` beside what the customer can finish, `cooking` while the restaurant is busy or an order of theirs runs, `asleep` when it is closed or the app is under maintenance, one head for several reasons.
- The SVG files keep three decimals. With two, the edges that neighbouring shapes share no longer meet.
- These files are the only copy of the drawings: the design files they came from are deleted (owner, 2026-12-25). Corrected here: the heads (`wink` has its tongue out, `celebrate` a party hat, and stray specks are gone), `outside-zone` (worried, not glad), `emergency-stop` (three fingers and a thumb, as on every open hand), `fox-pose-riding` (the orange scooter of the order stage), `fox-order-riding` (rides to the left, the way an Arabic screen reads) and `fox-order-cooking` (a kebab skewer and an onion).
- `fox-scene-<name>-eyes-shut.svg`, beside each scene of signing in, of the details and `offline`, and beside no other, is a patch, not a whole drawing: the area of the eyes, shut, drawn over the open scene in the same frame for a blink. Its edge is a mask: a clip path softens the edge of every shape apart and lets a dark hairline through.
- `code-wrong` and `offline` are worried since 2026-12-25: a second face each, made by moving a mouth and a brow of two other scenes into the vector file. Nothing else in them changed.
- `details-ask` and `details-missing` (owner, 2026-12-26) hold an empty board in the same place, so one takes the place of the other; the app writes the name on it. Their shut eyes are made of other scenes: the patch of `number-ask`, and the lashes of `code-not-sent` over the face of `details-missing` itself.
- The other scenes, the home's among them, have no shut eyes: the approved home has no blink (owner, 2026-12-27).
- `waiting`, `cooking`, `ready`, `riding` and `at-door` of the order stages are cut by `scripts/fox-layers.mjs` into the parts that move, by the place of their shapes in the file: a drawing made again is refused until its cut is looked at.
- There is no picture for a missing photo yet: it is drawn once the visual direction is chosen.

### Which drawing a screen uses

Owner, 2026-12-24. It holds wherever the fox appears, in every app and on every screen.

1. **A drawing that fits is used.** It fits when its action, its object and its face all say what is happening in that state. One that only looks close does not: `riding` means the order is on its way, so it never stands for a code being sent, and a smiling fox never stands beside an error. `riding` may also open the app, where no order is shown beside it (owner, 2026-12-29).
2. **When none fits, a new one is made for that state,** with an expression that suits it, through ChatGPT's image generation (Codex). A gap is never filled with the nearest drawing, and never with a drawing in another style.
3. **How it is made:** `fox-character-sheet.png` and the closest existing drawing go in as references, so it stays the same fox: face, colours, clothes and outline. It has flat colours, one plain ground that is removed afterwards, and no text. A second expression in the same pose is an edit of the finished drawing that changes the face alone.
4. **It is judged as a picture and kept as a vector** (owner, 2026-12-25). The generated PNG is enough to approve it on the screen that needs it. Only then is it turned into an SVG with Figma's Vectorize, the way the sign-in scenes were, added to `character/` and named in the table above. A PNG is never the file an app is built from. Measured on six scenes: an SVG is about 29 KB compressed and sharp at every size; a WebP of one size is 46 to 115 KB.

### Every empty screen has the fox

Owner, 2026-12-27. It holds in every app, for a screen, a tab or a list with nothing in it: no orders yet, no notifications, no search or filter results, an empty cart.

1. **He is there, and his face says why it is empty:** a drawing made for that state, chosen or made by the rule above. An empty list never shows a line of text alone, and one drawing never stands for two different reasons.
2. **With him:** a short title that says what is empty, one line that says what will come here or what to do, and the one button that leads on («تصفّح المطاعم», «إزالة التصفية»).
3. **He need not move.** If he does, it is by the rules below.

### How the fox moves

Owner, 2026-12-25: simple, living and polished, and light on a weak phone. It holds in every app.

1. **He is one whole drawing.** He is never cut into parts, bent or stretched: cut parts look split off, and bending stretches what is near the part that moves. He rises, nods, tilts, shakes, or grows evenly, all of him at once.
2. **Between movements he only blinks:** the same drawing with the eyes shut, which is a second drawing and is vectorized with the first.
3. **What answers the customer is on the thing he holds:** a typed key lights up on his phone, a dot of the message takes colour, the arrow turns once.
4. **One short movement for each thing that happens,** under two seconds, then he rests. Nothing loops while the customer waits, and typing and buttons never wait for him.
5. **When the phone asks for reduced motion he stands still,** and what he holds still shows the right state.
6. **A head alone** goes whole from the restaurant's bar to its place in the cart and back, one of him all the way, and a new face comes with one small settle (owner, 2026-12-29).
7. **What is handed to him lands in his hand:** a sent order leaves the button as a receipt, turns on its way and settles over his palm, and only then does his waiting movement begin (owner, 2026-12-30). When the screen is opened any other way he holds it already.
8. No animation tool or package is added for this. Rive was studied and set aside: it is for a character that acts on many screens.

**The one exception, the running order** (owner, 2026-12-27). On the customer's order card, and on the head of an order that waits for its restaurant, the fox goes on doing what the stage is, for as long as the stage lasts: his paper floats while the restaurant answers, he tosses the food in the pan, he bounces with the ready bag, he rides, he rings the bell.

- What he holds or stands beside moves apart from him (the pan, the food, the wheels, the door); he himself stays one drawing and only leans, bounces or nods. The parts are cut out of the approved drawing, and when he stands still they make that drawing again. While he moves each part has a cream edge of its own; the lines behind the scooter have none, and are ivory at night.
- One loop is two to three seconds, with a calm part in it or slow all through; only the ride is quicker. It ends where it began, so no jump shows.
- It stops when the card is off the screen, when another screen covers it and when the app is in the background. With reduced motion he stands still.

**He is the captain on the order's map** (owner, 2026-12-30): one whole drawing of nine, by the way he goes, and never turned to another angle than their own but for a small lean into a corner. He rides for as long as the captain does, with small puffs behind him. He stops when a sheet or another screen covers the map, when it is scrolled away, in the background and when his position is old, where he is grey. With reduced motion he only changes place and direction with each position. A captain in another vehicle is the head `delivering` in a circle.

## The loading indicator

Owner, 2026-12-27. One indicator for the whole project, in place of the three dots: **the fox mark**, faint, fills with its colour from below, fades and fills again.

- It stands wherever something is awaited: in a button under its own text's place, over the first block of a loading page, and when a list is pulled to refresh, where the mark fills with the pull and then goes on by itself.
- It never lies on a picture. When a list under a scene is pulled, the whole scene comes down and the mark stands above it, on a round ground of the surface colour.
- Orange on a light or a dark ground, white on an orange button. At least 24 px wide, as the mark always is.
- It is the logo, not the character: «nothing loops while the customer waits» is about the fox himself.
- With reduced motion the mark stays whole and only its strength changes, slowly.
- A screen reader hears what is awaited, never the picture.
- It is `FoxLoader` in `core_ui`; `FoxButton` shows it while it works, white on the orange and orange on every other ground.

## The food categories

`food/food-<code>.svg`, one for each code the panel offers: `shawarma`, `burger`, `kebab`, `pizza`, `falafel`, `knafeh`, `chicken`, `juice`, in a frame of 120. What moves is a group with a name in the file (`pop`, `lift`, `skewer-1`), and the app's movement for it is in the customer app's `food_art.dart`.

Owner, 2026-12-27. Each category has a drawing in the one style of the sign-in's foods (flat shapes, two or three tones, small white sparks), on a tint of the brand.

- **A new category gets its drawing in the same style, and one movement of its own** that comes from what it is: the burger's top lifts, the skewers hop in turn, the cheese stretches.
- It plays once when the category is pressed, under a second, and never holds up the list. With reduced motion it does not play.
- The panel can add a category with a picture (AP §9.13) before the app knows its parts: until its own movement ships, the whole picture takes one small hop.

## The icons

[Their own page](icons.md): the ember («الجمرة»), the line, and how one is added.

## The logo's rules

- The lockups are used unchanged: never rotated, stretched or given a shadow or an effect.
- The mark is at least 24 px wide and the horizontal lockup at least 120 px wide.
- The space kept free on every side is about half the mark's width, as the pack draws it.
- No lockup works on a coloured ground yet: the mark disappears on the orange, and the name on the blue.

## What is settled

- **The logo's colours:** orange `#FF6E31` and blue `#03428E`, with ivory `#FFFAED` for the light mark. They are the logo's: the interface's colours and their roles are chosen with the visual direction ([design method](../process/design-method.md)).
- **The typeface:** CoFo Sans Pro Arabic, which holds the Latin letters and the digits too. The owner holds its licence. The font files must not enter this public repository: they are in the private `fox-drop-fonts` ([how they are fetched](../../packages/core_ui/fonts/README.md)).
- **«₺»:** CoFo has none, so DM Sans draws it (owner, 2026-12-24), in the three weights, at the thickness and the height of CoFo's digits. It is a font of that one sign, under the SIL Open Font License.
