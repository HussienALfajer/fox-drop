# Phase 5: Visual direction

Approved by the owner on 2026-12-05, point by point. The freelance right-to-left designer's review is still pending ([`05-designer-review.md`](05-designer-review.md)). This page fixes the look of each surface on one key screen. Tokens are phase 6 and components phase 7.

## How we got here

- **Directions:** six were drawn on the customer home, each in light, dark and 360 × 640:
  - A, B and C, from the brand pack.
  - D, from the owner's own Figma concept.
  - E, «Azaz evening».
  - F, from market research (global leaders: neutral canvas, one brand colour for actions; regional apps: louder and promo-heavy).
- **Chosen:** D, then refined point by point: headings, canvas, cards, corners, nav, promo, icons, type, dark.
- **Restaurant, captain and admin:** each got its own rounds of directions on its key screen.
- **Figma:** [Figma file](https://www.figma.com/design/zfpBNAR7SHJ0TYM9VAMhab). The customer app is on page «Direction D», the restaurant, captain and admin on page «Direction D · ops apps». Rejected options stay on the canvas beside the decided frames, which are named «DECIDED».

## Shared across the surfaces

- **Colours:** the brand pack's three: ivory `#FFFAED` canvas, royal blue `#03428E` and coral orange `#FF6E31`. Surfaces are white.
  - **Blue:** headings, text, navigation and icons.
  - **Orange:** actions and offers, and what must not be missed.
  - Secondary text is `#5B6576` (`#4F5F78` in the customer and captain apps, as their decided frames draw it).
- **Orange exception (owner):** white on orange (2.79:1) and orange on ivory (2.68:1) stay, with text at least 15 Bold and never the only sign of a state. [`00-framing.md`](00-framing.md) records it.
- **Type:** CoFo Sans Pro Arabic. These frames use Noto Sans Arabic in its place; since phase 6 the library's text styles use CoFo. The `₺` sign falls back to Noto Sans. Western digits.
- **Type scale (customer, "A balanced"):**

  | Role                 | Size and weight |
  | -------------------- | --------------- |
  | Display              | 26 ExtraBold    |
  | Section              | 18 ExtraBold    |
  | Title                | 16 Bold         |
  | Body                 | 14 Regular      |
  | Main button          | 15 Bold         |
  | Labels and meta text | 12–13 SemiBold  |
  | Minimum anywhere     | 12              |

- **Icons:** Material Symbols Rounded, in outline. Filled only to show a state (favourite on, the rating star).
- **Dark mode (owner):** every app and the admin panel open in light. The setting «المظهر» offers «فاتح» (the default) and «داكن», and never follows the phone. The specs record where each app keeps it.
- **States never by colour alone:**
  - Every stage colour carries its name.
  - Late is a red border plus «تجاوز الحد».
  - Severity is a word: «حرج» or «تحذير».

## Per surface

| Surface               | Decided                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   | Frames                    |
| --------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------- |
| Customer home         | **Layout:** ivory canvas, white cards (radius 24) with a soft blue shadow and no border; pill buttons; circles for categories and icon buttons. **Categories:** food photos. **Promo:** an orange promo card with a white tab, cut on the owner's S-curve (y = H(1 − cos πt)/2, span 1.22 H); one per screen, on home only. **Nav:** a floating bead chain of four icon-only tabs (home at the start side), each with its accessibility label. Selected tab: an orange circle with a white icon, also larger. Beads: pitch 56, at least the 48 dp target. | 43:2, 45:2, 46:2, 39:11   |
| Customer dark         | **Colours:** black `#0D0D0D`, surfaces `#1B1A18`, lines `#2C2A26`, text `#FFFAED`, secondary text `#BDB6A6`. **Ivory accents:** the promo tab, the main button and the nav beads. Orange stays for offers and actions.                                                                                                                                                                                                                                                                                                                                    | 48:78                     |
| Restaurant board      | **Header and tabs:** a blue header, then blue stage tabs with counts; the selected tab is white with an orange count. **Tickets:** ivory canvas, white tickets with a header band in the stage colour: new `#FF6E31`, preparing `#1D5FD1`, ready `#15803D`, with the captain `#5B6576`. **On each ticket:** a time-left bar with text, large ×N quantities, 56 px main buttons and an outlined «رفض». A labelled bottom bar. **New order:** takes over the full screen in orange.                                                                         | 53:169, takeover 52:337   |
| Captain «إلى الزبون»  | **Light:** a floating white top card. The sheet header is orange and holds the step, the deadline and «408 ₺ تقبض». The call button is blue; the slide control is orange. **Dark:** OLED black (map `#000000`, blocks `#121212`, sheet `#0A0A0A`, borders `#262626`), with the same orange header and orange slide.                                                                                                                                                                                                                                       | light 59:2, dark 58:2     |
| Admin operations room | **Shell:** a white top bar and a blue sidebar at the start side; the selected item is an ivory pill. **Queue:** «يحتاجك الآن» at the start side; each card has a header band in its severity colour with the severity word. **Board:** five columns, each with a header pill in its stage colour; «الكابتن وصل» is `#0E7490`. **Dark:** OLED black (`#000000` / `#121212`), a black sidebar whose selected pill is blue. Coloured text gets lighter on dark: red `#F97066`, green `#47CD89`, amber `#F5A524`, blue `#7FB0FF`, brand-blue text `#8DB8F0`.  | light 60:239, dark 63:446 |

## Checks

- **Contrast** (WCAG, computed from the hex values):

  | Pair                                                       | Ratio                             |
  | ---------------------------------------------------------- | --------------------------------- |
  | Blue on ivory / on white                                   | 9.27 / 9.66                       |
  | Navy `#0F1B2D` on ivory                                    | 16.58                             |
  | `#5B6576` on white                                         | 5.89                              |
  | White on preparing / ready / with captain / arrived / late | 5.82 / 5.02 / 5.89 / 5.36 / 6.57  |
  | Light dark-mode text on `#121212` (lowest: red)            | 6.72 to 17.97                     |
  | Customer dark text / secondary text                        | 18.65 / 8.62                      |
  | White on orange; orange on ivory                           | 2.79; 2.68 (owner exception only) |

- **Sizes:** checked at 360 × 640 for the customer home and the nav. There the live-order card, the cart and the nav take about a quarter of the screen. The phase 4 rule stands: they become compact together, designed in phase 7.
- **Right to left:** every frame is laid out by hand from the right edge. The sidebar, the queue and the nav's first tab sit at the start side. Back arrows point right.
- **Not yet checked:** frames at 200 % text, and a screen reader on the icon-only nav. Both are phase 8.

## Open

- **Designer review:** the freelance right-to-left designer's review is pending ([`05-designer-review.md`](05-designer-review.md)).
- **Typeface:** settled in phase 6 ([`06-tokens.md`](06-tokens.md)). The licensed files are bundled. CoFo has no SemiBold or ExtraBold, so the scale uses Medium and Black in their place.
- **Owner portal:** it follows the admin panel's direction. No frame was drawn for it in this phase.

## Sources

- **Owner's concept:** the owner's Figma concept «Fox Drop» (colours, type, components and the bead-chain nav), read as a reference.
- **Market:** [Uber Eats redesign](https://www.uber.com/newsroom/arriving-now-the-new-uber-eats), [Wolt press](https://press.wolt.com/en-WW/259591), [Wolt icon system](https://careers.wolt.com/blog/tech/wolt-icon-system-redesign), [Talabat brand](https://medium.com/delivery-hero-brand/turning-talabat-into-the-middle-easts-home-of-takeaway-7871da62eaf3), [Keeta in the GCC](https://communicateonline.me/news/keetas-uae-launch-sparks-a-gcc-delivery-shakeup).
- **Restaurant screens:**
  - [Uber Eats Orders](https://merchants.ubereats.com/gb/en/resources/learning-center/uber-eats-orders-app/)
  - [DoorDash tablet](https://help.doordash.com/en-us/merchants/article/tablet-order-manager-overview)
  - [Toast KDS](https://support.toasttab.com/en/article/Basic-Kitchen-Configuration)
  - [GoTab ticket timer](https://docs.gotab.io/operator/kds-printers-additional-display-setup/kds-ticket-timer/)
- **Standards:** [WCAG 2.2](https://www.w3.org/TR/WCAG22/), [NN/g dark mode](https://www.nngroup.com/articles/dark-mode/).
