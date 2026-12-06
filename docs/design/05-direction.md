# Phase 5: Direction on a pilot flow

**Status:** in progress. The pilot flow and its direction, «الجمر» (Ember), were approved by the owner on 2026-12-06. Still to do in this phase: one key screen of each other surface in the same direction (the restaurant board, a captain step, the admin operations room), and the fox character, which the owner and Claude build together.

Where this page differs from [`03-flows-customer.md`](03-flows-customer.md) or [`04-wireframes.md`](04-wireframes.md) on the layout of the four pilot screens, this page wins. The phase 4 decisions on behaviour, money and texts stand.

## Figma

File [«05 Pilot flow — customer order»](https://www.figma.com/design/nktBpal6gpnfyC1gYZ7A1l) in the folder «05 Wireframes».

| Page                               | Holds                                                                                               |
| ---------------------------------- | --------------------------------------------------------------------------------------------------- |
| «01 Grey layout ideas»             | Four layout ideas for each of the four screens, and the placeholder photos and fox mark             |
| «02 Chosen flow and free concepts» | The owner's first combination («أ») and two free concepts                                           |
| «03 A2 revised flow»               | The revised grey flow («أ2») at 360 × 640                                                           |
| «04 Colour directions»             | The approved direction only: home, restaurant page and item page, and the cart, each light and dark |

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

Shared devices: large numerals for time, fees, prices and totals; a drop-derived card shape (three round corners and one nearly square, the bottom start corner in the drawings); white cards with a thin outline.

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
- **Orange marks actions.** The primary button, «+», the progress bar and the fox; the orange is not a header or a background block.
- **Exception: white on orange.** White text on the brand orange is allowed although it measures about 2.9 : 1, below WCAG AA. Claude's proposal, not yet confirmed by the owner: keep it to button labels in bold at 15 or larger, never small text.
- **No blue in the dark theme.** The royal blue on black is about 2 : 1, so ivory takes its role there. The dark theme is black, orange and ivory.
- **Orange is never text in the light theme** (Claude's): it fails on ivory and on white.

## Changes this makes to the specs

They apply when the styled flow is built (phase 9); the built app keeps its current screens until then.

- **CU §10.1, §10.3:** the cart and the checkout are one screen. «متابعة» is removed; its minimum-order rule moves to «إرسال الطلب» (noted in [CU §10](../product/v1/customer-app/10-cart-and-checkout.md)).
- **CU §9.4:** the item opens as a full page, not a sheet.
- **CU §10.3 order:** the estimate moves to the top of the page, and «سأدفع بـ» comes before the code as before.

## Not decided or not drawn yet

- **Dish photos:** whether they come from the restaurants or are shot by FOX DROP (open, owner). The photos in the drawings are generated placeholders and never ship.
- **The fox:** the brand mark stands in for the character.
- **Typeface:** the drawings use Noto Sans Arabic because the Figma connector cannot load CoFo Sans Pro Arabic.
- **Icons:** the bottom bar and the back buttons are empty shapes.
- **Review sheet:** «راجع طلبك قبل الإرسال» (phase 4) stays, and is not drawn in this direction yet.
- **Cart length:** about two and a half screens at 360 × 640 for a first order; the total is always on the pinned button.
