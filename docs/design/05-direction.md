# Phase 5: Direction on a pilot flow

**Status:** done; the owner closed the phase on 2026-12-07. The pilot flow and its direction, «الجمر» (Ember), were approved by the owner on 2026-12-06. One key screen of each other surface in the same direction, and the fox character, were approved on 2026-12-07. His nine small-size heads were approved the same day. Placing the fox in the screens is deferred to the flows and components (owner, 2026-12-07): each flow of phase 7 places him where it needs him. The items under «Not decided or not drawn yet» pass to phases 6 and 7.

Where this page differs from [`03-flows-customer.md`](03-flows-customer.md) or [`04-wireframes.md`](04-wireframes.md) on the layout of the four pilot screens, this page wins. The phase 4 decisions on behaviour, money and texts stand.

## Figma

File [«05 Pilot flow — customer order»](https://www.figma.com/design/nktBpal6gpnfyC1gYZ7A1l) in the folder «05 Wireframes».

| Page                               | Holds                                                                                               |
| ---------------------------------- | --------------------------------------------------------------------------------------------------- |
| «01 Grey layout ideas»             | Four layout ideas for each of the four screens, and the placeholder photos and fox mark             |
| «02 Chosen flow and free concepts» | The owner's first combination («أ») and two free concepts                                           |
| «03 A2 revised flow»               | The revised grey flow («أ2») at 360 × 640                                                           |
| «04 Colour directions»             | The approved direction only: home, restaurant page and item page, and the cart, each light and dark |
| «05 Other surfaces»                | One key screen of the restaurant app, the captain app and the admin panel, light only               |
| «06 Fox character»                 | The character sheet and the three test poses as vectors, their images, and the nine head components |

Five colour directions were drawn on the «أ2» flow; the owner picked «الجمر», changed it, and had the other four removed.

## The owner's brief (2026-12-06)

- The removed direction looked like every other app, was conventional in its layout and had no personality.
- Very bold. Food photos and Arabic type are both the hero. The fox is a present character.

## The pilot flow

| Screen          | Layout                                                                                                                                                                                                                                                                                               |
| --------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Home            | An ivory header with the address, the fox and the search field; the active-order card; restaurants as storefront posters (a wide photo, the name under it, never on it, with room for two lines), the time and the delivery fee as large numerals, and three of the restaurant's dishes below        |
| Restaurant page | The cover photo first, the name, a strip of three number cards (time, delivery fee, minimum order), «نفس أسعار المحل» and «أوقات العمل», the category chips, then the menu as photo tiles two across. An item without a photo is a coloured tile with its name in large type                         |
| Item            | A full page, not a sheet: the photo on top, option groups as cards with the price in large numerals, the note field, and the quantity and «أضف — {المبلغ}» pinned at the bottom                                                                                                                      |
| Cart            | The cart and the checkout as one scrolling page of five numbered cards: 1 «ماذا ستأكل؟» (lines, free-delivery meter with the fox), 2 «إلى أين؟», 3 «بماذا ستدفع؟», 4 «هل معك كود؟», 5 «الحساب» (money lines and the total in very large numerals). «إرسال الطلب — {المجموع}» is pinned at the bottom |

Shared devices: large numerals for time, fees, prices and totals; a drop-derived card shape (three round corners and one nearly square, the bottom end corner, which is the bottom left in Arabic; owner, 2026-12-07); white cards with a thin outline.

## The direction «الجمر»

The values below are the drawn ones. Phase 6 extracts the tokens from the approved screens and may adjust a value, never a role.

| Role                                    | Light                                    | Dark                                |
| --------------------------------------- | ---------------------------------------- | ----------------------------------- |
| Background                              | Ivory `#FFFAED`                          | Black `#0E0E0E`                     |
| Cards, chips, fields                    | White `#FFFFFF`, outline `#E0D2B4`       | `#1C1C1C`, outline `#363636`        |
| Text and numerals                       | Royal blue `#03428E`                     | Ivory `#FFFAED`                     |
| Secondary text                          | `#5B6B8C`                                | `#B8B2A6`                           |
| Primary action                          | Brand orange `#FF6E31`, white text       | Brand orange `#FF6E31`, white text  |
| Selected, secondary action, step number | Royal blue `#03428E`, white text         | Ivory `#FFFAED`, black text         |
| Active-order card                       | Royal blue, white text, an orange button | Ivory, black text, an orange button |
| Fox, progress bar, map pin              | Brand orange                             | Brand orange                        |
| Links («تغيير») and the cart's total    | Royal blue                               | Brand orange                        |

Rules (owner, 2026-12-06, unless marked as Claude's):

- **Primary is the brand orange, secondary the royal blue.** The orange is always the brand's own `#FF6E31`, never a tint or a shade of it.
- **Orange marks actions.** The primary button, «+», the progress bar and the fox; the orange is not a header or a background block. Since 2026-12-08 it may also be one brand surface per screen, under the limits of [`rules.md`](rules.md) ("Contrast").
- **Exception: white on orange.** White text on the brand orange is allowed although it measures about 2.9 : 1, below WCAG AA. It is kept to button labels in bold at 16 or larger, never small text (Claude's proposal, approved by the owner on 2026-12-07; measured at 2.79 : 1 in [`06-tokens.md`](06-tokens.md)).
- **No blue in the dark theme.** The royal blue on black is about 2 : 1, so ivory takes its role there. The dark theme is black, orange and ivory.
- **Orange is never text in the light theme** (Claude's): it fails on ivory and on white.

## The other surfaces (owner approval 2026-12-07)

One key screen of each, drawn in the light theme only, to check that the direction holds outside the customer app. They show the look; the layout of each flow is studied in phase 7.

| Surface                | Screen                                                                                                                                                                                                                                         |
| ---------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Restaurant app, tablet | The orders board, 1280 × 800: four columns («جديدة», «قيد التحضير», «جاهزة», «مع الكابتن»). A card has the order number, the items with a quantity box, the captain line, a timer in large numerals with a shrinking bar, and one large button |
| Captain app            | Payment at the door, 360 × 800: the amount due in very large numerals, «قبضت {المبلغ} كاملاً», one field per currency, the change for the customer as a blue card, and the slide to confirm in orange                                          |
| Admin panel, web       | The operations room, 1440 × 900: the sidebar, the top bar, the queue «يحتاجك الآن» with the captains' counts, and a five-column board of compact order cards. The sidebar's module names in the drawing are placeholders, not the spec's       |

What these screens add to the direction:

- **Status colours**, drawn values: red `#C4281C` on `#FDECEA` (late, critical), amber `#9A5B00` on `#FFF1D0` (warning), green `#1E7B3C` on `#E5F4EA` (open, connected, on time). They are not brand colours. A status always carries a word («متأخر», «تجاوز الحد»), never the colour alone.
- **Orange on a dense screen** (Claude's, approved with the screens): only the most urgent action is orange («قبول», the confirm slide, «استلمته» on a critical alert); every other button is royal blue.
- **Large numerals** carry the timers and the amounts, as they carry prices in the customer app.

Known weaknesses: the compact admin cards lose the drop shape and the large numerals, so the operations room needs its own idea study in phase 7; the red sits close to the orange where a late card has an orange button, which needs a check on a real screen; contrast was not measured with a tool.

## The fox character (owner approval 2026-12-07)

The owner rejected four flat styles and chose a drawn mascot with a full outfit. The character sheet is the reference for every later drawing.

**Where he lives (2026-12-08):** the Figma library «Fox Drop · Brand» (named «Fox Drop · Character» until 2026-12-09, same file), its own published file in the design-system folder, so a flow file takes him as instances and a new drawing reaches every screen with one publish. Its pages: «01 Character sheet» (the traced sheet, private, and the generated image), «02 Heads», «03 Poses and scenes», «04 Not approved yet», «05 Stickers» (the full-colour stickers as image components, `Sticker / <group> / <name>`; owner, 2026-12-09). Every drawing is a component named `Fox / head / <name>` (happy, smile, wink, sorry, asleep, celebrate, cooking, riding, delivering), `Fox / pose / <name>` (cooking, riding, at-door) or `Fox / scene / <name>` (morning, noon, evening, night, asleep, maintenance: the scene slot of the customer home), each with a description of its meaning and use. Scenes are traced from their images with Figma's Vectorize, never redrawn; a scene still holding its image until it is traced says so in its layer name. The page «06 Fox character» of the earlier Brand file holds the originals only; the meter in «Fox Drop · Components» takes its heads from the library, with no local copy (2026-12-09).

- **Who he is:** the clever, helpful local who knows every restaurant and brings the order: quick, warm, confident and trustworthy, never sly. Playful in small moments (an order sent, free delivery, the welcome); calm when something goes wrong, where he apologises and offers the fix. He has no name yet (owner).
- **Look:** a young fox with a large head and a compact body, large upright ears with ivory inside, round navy eyes, a tuft of fur and a fluffy tail with an ivory tip. A clean outline and flat colours with soft shading.
- **Outfit:** an open orange jacket over an ivory hoodie, royal blue cargo trousers and gloves, ivory trainers with orange and blue details, and an orange insulated delivery backpack with an ivory stripe. Props change with the role and take the brand colours: a chef's hat and a pan, a helmet and a scooter, a paper food bag.
- **Colours:** the brand's three only (orange `#FF6E31`, ivory `#FFFAED`, royal blue `#03428E`); no black, grey or brown. The drawing shades the orange, so its fur is not one flat value.

Where he appears, and where not (Claude's proposal, discussed with the owner; each flow confirms its own uses in phase 7):

- **Appears:** the order's stages (waiting at the restaurant, cooking, carrying, riding, at the door, celebrating), empty screens and errors, the free-delivery meter, loading and success moments, the welcome and the permission requests, and marketing.
- **Does not appear:** next to money (the cart's total, the captain's payment, settlements), on the restaurant board while it has orders, and in the admin panel outside empty screens. At most one fox on a screen, and he never moves while the user reads or types. The slides of the customer home's top block are the one exception (owner, 2026-12-08): the block changes slide by itself, the drawing inside a slide stays still, and the motion stops at the user's first touch or scroll. The second exception is the active-order card (owner, 2026-12-08): its fox is a full-body pose per order stage and the whole figure moves in a short, simple loop; the loop stops when the card leaves the screen and when the phone asks for reduced motion.

How he is made:

- **Two tiers.** The drawn character for large placements; a set of simplified head icons for small sizes (status icons, notifications), where the drawn detail is lost.
- **The nine heads (owner approval 2026-12-07):** happy, smile, wink, sorry, asleep, celebrate, cooking (chef's hat), riding (helmet) and delivering (a paper food bag in his gloved hand), in [`../brand/character/heads/`](../brand/character/heads/) as SVG files, 512 × 512 on a transparent ground. They were generated from the character sheet in flat colours with a royal blue outline; a head drawn by hand as vectors was tried first and rejected as too far from the character. They read at 48 and their expression still reads at 32, where the bag and the sweat drop get very small; on black the outline fades and the head still reads.
- **The heads are vectors (owner, 2026-12-07).** Each generated image was traced with Figma's Vectorize, never redrawn, and the generated images were removed. After the trace, every fill is set to the nearest of the three brand colours and the near-transparent specks the trace leaves are deleted: 17 to 26 paths and 13 to 19 KB a head. On the Figma page «06 Fox character» they are the components «Fox head / {name}». Left as traced: the line is slightly thicker on the sorry, asleep and delivering heads, and those three fill less of their square than the other six.
- **The poses are vectors too (owner, 2026-12-07).** The three test poses and the character sheet were traced the same way and stand as vectors on the Figma page, with the generated images kept in a row below them. A pose is 420 to 460 paths in 41 to 53 colours, the sheet 1,769 paths in 81: faithful to the image, with the soft shading turned into flat bands, so their colours are not snapped to the brand's three. A new pose is still generated as an image from the sheet and then traced. Whether a pose ships as SVG or as an image exported from the vector is decided when a flow first uses one (phase 7).
- **Drawn images** are generated with ChatGPT's image generation through the owner's subscription, one pose per request, with the character sheet attached as the reference and a fixed description of the face, the outfit and the three colours in every prompt. Each image is compared with the sheet before it is used.
- **Consistency test:** three new poses from three separate requests (cooking, on the scooter, at the door) kept the face, the outfit, the colours and the line. The white of the eyes and one jacket pocket differed slightly; the prompt now fixes both in words.
- **In the repository:** the character sheet is [`../brand/character/fox-character-sheet.png`](../brand/character/fox-character-sheet.png) (owner, 2026-12-07), with the nine heads beside it. It stays an image there because it is the reference attached to every generation request. The traced sheet, poses and scenes stay in «Fox Drop · Brand»; how scenes ship in the apps (proposed: WebP at three densities, heads as SVG) is decided when the first screen using them is built.

## Changes this makes to the specs

They apply when the styled flow is built (phase 9); the built app keeps its current screens until then.

- **CU §10.1, §10.3:** the cart and the checkout are one screen. «متابعة» is removed; its minimum-order rule moves to «إرسال الطلب» (noted in [CU §10](../product/v1/customer-app/10-cart-and-checkout.md)).
- **CU §9.4:** the item opens as a full page, not a sheet.
- **CU §10.3 order:** the estimate moves to the top of the page, and «سأدفع بـ» comes before the code as before.

## Not decided or not drawn yet

- **The right-to-left designer's review** of this phase ([`README.md`](README.md)) has not taken place: there is no designer yet. The owner closed the phase without it.
- **Dish photos:** whether they come from the restaurants or are shot by FOX DROP (open, owner). The photos in the drawings are generated placeholders and never ship.
- **The fox in the drawings:** the screens on pages «04» and «05» still show the brand mark where the character will stand. His name, his dark-theme use and his motion are not decided.
- **Typeface:** the drawings use Noto Sans Arabic because the Figma connector cannot load CoFo Sans Pro Arabic.
- **Icons:** the bottom bar and the back buttons are empty shapes.
- **Review sheet:** «راجع طلبك قبل الإرسال» (phase 4) stays, and is not drawn in this direction yet.
- **Dark theme of the other surfaces:** not drawn. The status colours got their dark values in phase 6 ([`06-tokens.md`](06-tokens.md)).
- **Cart length:** about two and a half screens at 360 × 640 for a first order; the total is always on the pinned button.
