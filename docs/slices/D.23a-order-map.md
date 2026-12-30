# D.23a The map, and the captain who rides on it

Status: Done · Tier: T1 (tricky logic: effort high) · Branch: `feat/order-map`
Spec: CU U12, U59, U60, §11.3; [architecture](../architecture/07-maps-routing-and-location.md) §7.1, §7.2; [brand](../brand/README.md) «How the fox moves» · Definition of done: CU §19 item 17 (the map)

## Goal

From the pickup on, the customer follows the fox on his scooter through the streets of Azaz in the app's own colours, by day and by night, opens the map over the screen, and is never shown an old position as a new one.

## Plan

The approved drawing is `.claude/state/order/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its rules are in the README there («The map», «The captain is the fox on his scooter») and in `src/map.js` and `src/screen.js` (`view`, `look`, `steer`, `ride`, `lost`, `names`). Its states: `picked`, `half`, `near`, `tour`, `wide`, `wideAway`, `car`, `noLine`, `oldPoint`.

The map takes the place of today's on today's order screen, under the captain; D.23b puts the same widget into the head.

**The server's part** is a commit of its own: `restaurant: mapPoint` in `CustomerOrderRouteDto`, through `restaurantPoint` of `ordering/order-routes.ts`, also after a handover; then `pnpm generate:api`. No migration.

1. **How he stands on the map:** a widget over MapLibre that takes its place from the camera's own events (`trackCameraPosition`, `MapFrame.place`). Whether he slides against the street under a finger is seen on a phone only, so it is tried first in [D.23d](D.23d-order-movements.md) (workflow §5; owner, 2026-12-30).
   - So that another way costs little there, only `route_map.dart`, `captain_map.dart` and `rider.dart` know how he is placed. D.23b and D.23c ask for `CaptainMap` and nothing under it.
2. **The style** (`infra/maps/style.mjs`): `style-day.json` and `style-night.json` beside today's `style.json`, which the panel, the portal and the captain app keep.
   - The colours come from `packages/tokens`, no value by hand; the layers are the drawing's: ground, built-up, green, school, care, rock, water, houses, paths, small and large streets with their edges.
   - Signs of known places (castle, mosque, tree, shop, care, school, roundabout) from `SIGN` of `map.js`, as a sprite of our own that `infra/maps/signs.mjs` writes, light and dark, at 1x and 2x.
   - The names are written in Noto Sans, not in the brand's typeface: glyph files lie in a public bucket, and the licensed font never goes there.
   - `build.sh` copies the sprite and fills both styles; `maps-publish.ts` uploads them; `infra.test.mjs` keeps them fresh and on our own host.
3. **Which style** (`map_style.dart`): `mapStyleUrl(…, look:)`. The customer app takes day or night by the theme, on the pin's map and the still map too, so `PlaceMap` loses its colour filter for the night.
4. **Where he is** (`packages/core_maps/lib/src/ride.dart`, new, pure Dart, no widget): from the positions, the line and the clock, one answer: the point, the direction, how fast, what is left of the way and what is behind.
   - He moves between two received positions, one interval behind (10 s), never ahead of the captain. A gap longer than 30 s is not ridden through: he appears at the new place.
   - Within 40 m of the line he is held to it, and never goes back along it because of a shaking position. Further away he stands where the position says, and his direction comes from the last two.
   - Under 12 m from one position to the next he stands and keeps his direction.
   - What is left is the length of the line before him, as the server's `metres` measures it; «على بُعد …» is rounded as the drawing rounds it. Without a line there is no distance.
5. **Old** (U59): a position older than 2 minutes, the panel's own limit (AP §8.3, `captain.gps_stale_alert_min`), or a feed that has been down as long: he turns grey and stands, with «آخر موقع قبل {د} د» by the server's clock, and the dotted straight line. The next position gives him his colour back.
6. **Away from the way:** two positions in a row over 80 m from the line: the dotted line until the route is read again, once, and at most once a minute. Never an invented way.
7. **The fox** (`apps/customer/lib/src/orders/rider.dart`, new): nine drawings and their mirror, sixteen directions, 98 px and 82 on a small phone, his wheels on the point; the lean, the 14° before he changes, the puffs, the 74% near the door. One widget in its own repaint boundary; the strip is decoded once, at the phone's density.
   - The nine drawings of `ride/` become SVG and join `docs/brand/character/ride/`. That needs Figma's Vectorize, in the browser: the owner allowed it on 2026-12-30 for these drawings only.
   - Another vehicle: the head in a circle, as today's drawing has it.
   - He stops when a sheet covers the map, when it is scrolled away, in the background and with reduced motion, where he only changes place and direction with each position.
8. **The map itself** (`route_map.dart`, `captain_map.dart`): the line, the pale way behind (from where the customer began to follow), the brand's pin, the restaurant's sign, whole or not at all. The line is cut four times a second, not each frame. It is fitted once, then closes in only when what is left has become small or he would leave what is seen.
   - Closed, a drag scrolls the page and a press opens the map; open, it is dragged and pinched, a button returns to the captain, and the phone's back closes it first. «© OpenStreetMap» stays on it.
   - The names give way to him, to the pin and to the buttons.
   - The captain app goes on with `maplibreRouteMap` as it is.
9. **Two icons,** to open and to close the map.
10. **Pictures** (`local-run.mjs pictures order-map`): the map is a stand-in there, since tests draw no platform view: a picture of the real style by day and by night, so he, the pin and the buttons are judged over it.
11. **No phone and no emulator here** (workflow §5). What this slice leaves to be tried is in "The phone's list" of [D.23d](D.23d-order-movements.md); add to it what the building shows.
12. **Docs:** the brand's README (the rider joins «The one exception», with its stops; the table of drawings), `docs/runbooks/maps.md`, architecture §7.2, `packages/core_maps/CLAUDE.md`, `docs/code`, CU-17.

Size (workflow §3.1): 100 to 140 minutes and two or three compactions, measured against D.21 (90 minutes, two: one moving scene) with the style, the sprite and the nine drawings added; about 40 minutes for the phone, the trial of point 1 among them, went to D.23d. Apart from D.23b for reason 4. At a third compaction with building still left it stops at its green checkpoint, and point 3's two other maps are what can wait.

Files:

- `apps/server/src/modules/ordering`: `order-routes.ts`, `order-routes.controller.ts`, `order-routes.test.ts`, `order-routes-handover.test.ts`.
- `infra/maps`: `style.mjs`, `style-day.json`, `style-night.json`, `signs.mjs` (three new), `build.sh`, `Dockerfile`; `infra/infra.test.mjs`; `apps/server/src/storage/maps-publish.ts` and its test.
- `packages/core_maps`: `lib/src/ride.dart` (new), `lib/src/route_map.dart`, `lib/src/route_view.dart`, `lib/src/map_style.dart`, `lib/src/still_map.dart`, `lib/core_maps.dart`; `test/ride_test.dart` (new) and the tests of the changed files.
- `packages/core_ui`: `lib/src/icons.dart` and its test.
- `apps/customer/lib/src`: `orders/rider.dart` (new), `orders/captain_map.dart`, `location/still_map.dart`, `location/pin.dart`, `pubspec.yaml`; `app_ar.arb`.
- `apps/customer/test`: `captain_map_test.dart`, `rider_test.dart`, `order_map_layout_test.dart` (three new), `orders_test.dart`, `checkout_address_layout_test.dart`.
- `scripts/raw-values.mjs`; the phone's list in `docs/slices/D.23d-order-movements.md`.
- `docs/brand/character/ride/` (nine drawings); docs: those of point 12.

Tests written first:

- **The route's answer:** the restaurant's point with a route, without one, without a position, after a handover; another account's order is still 404.
- **Where he is** (examples, and random ways and positions): never ahead of the last position but one; never off the line inside its 40 m; never backwards on it; a red light; a shaking position; a gap; positions out of order; a corner, a U-turn, a way that crosses itself; the last metres; the line read again while he rides; a new captain.
- **The direction:** each of the sixteen, the mirror, straight up and down, the 14°.
- **What is left:** the rounding at 49, 50, 149, 150, 151, 974 and 975 m; no line, no distance.
- **Old:** at 119 and 120 s by the server's clock with a wrong clock on the phone; the feed down; the colour that comes back.
- **Away from the way:** one position alone asks nothing; two ask once; the next only after a minute; a refusal; an answer after the order arrived.
- **The map:** closed, a drag scrolls; the phone's back closes the map, then the page; the button back to the captain; day to night while it is open.
- **Still:** a sheet over it, scrolled away, the background, reduced motion: no frame is asked for.
- **The style:** fresh, on our own host, only fonts and signs that the build has; both contrast with the line and the names.
- Everything `orders_test.dart` holds about the map today.

Checkpoints: the server's part; the styles and the sprite; where he is; the nine drawings (**the owner looks at them beside their pictures**); the fox; the map; pictures; docs, evidence and the phone's list.

## Stopped at

Done.

**Built otherwise than planned:**

- The customer's map is a file of its own, `packages/core_maps/lib/src/ride_map.dart`: `route_map.dart` and `route_view.dart` stay the captain app's, unchanged. What it reads of the captain is `orders/following.dart`.
- Point 6 also holds nearer to the way: from two positions in a row over 40 m from it he is on another street, so there is only the dotted line, and a third asks for the route again (the review: a street 60 m beside the way drew a line back to it, and a growing distance).
- The way behind him is drawn only while there is a way ahead: without a route it would be a straight line across the houses.
- **A visible difference from the drawing, by point 8:** the pale way begins where the customer began to follow, so it does not reach back to the restaurant. The route's answer holds nothing behind him.
- `scripts/map-pictures.mjs` writes the picture of the real map that the layout tests draw under him.

## Evidence

2026-12-31, on the final code:

- `node scripts/verify.mjs --changed`: every step passed, the server's tests, the Dart and Flutter tests of the 10 changed or dependent packages (2,266 in the customer app, 70 in `core_maps`) and the web apps' smoke tests among them.
- `docker compose run --rm --build maps-build`: both new styles and the signs' sprite are in the build. Without `--build` an older image leaves them out without a word, so the development command has it now.
- `node scripts/local-run.mjs pictures order_map`: 30 pictures, ten states by day, by night and on a small phone at 130%, looked at beside the approved drawing. The critic's round: the pale way without a route, the age beside the fox and not under him, and the age touching the head were fixed; the pale way that does not reach the restaurant stays, by point 8.
- The review (T1), two rounds: a captain on a street 60 m beside the way got a line back to it and a growing distance (blocking, fixed with tests), and one who waits there; one refused write stopped the lines (fixed).
- Not tried on a phone, by plan: [D.23d](D.23d-order-movements.md), "The phone's list".
- Time: about 75 minutes and two compactions.

## Before deploying

The map is built and published again on each environment (`foxdrop-maps-build`) before the new customer app: without it the app asks for a style that is not there. In development: `docker compose run --rm --build maps-build`, then `maps:publish`.

## To check on staging

That the published map has both new styles. What is tried on a phone comes with [D.23d](D.23d-order-movements.md), "The phone's list".

## Notes for the next session

- It starts once checkout's walk on the phone is closed (workflow §5; `docs/backlog.md`, "Left by D.22d").
- The first of the four. D.23b comes after it: both change the API contract, `app_ar.arb` and `orders_test.dart`. The map's shape for it is `CaptainMap(orderId, height, wide, onWide, covered)`.
- The numbers of point 4 and 6 (30 s, 40 m, 12 m, 80 m) are proposed here and are tried on a real ride in D.23d; the drawing gives none.
