# D.23a The map, and the captain who rides on it

Status: Planned · Tier: T1 (tricky logic: effort high) · Branch: `feat/order-map`
Spec: CU U12, U59, U60, §11.3; [architecture](../architecture/07-maps-routing-and-location.md) §7.1, §7.2; [brand](../brand/README.md) «How the fox moves» · Definition of done: CU §19 item 17 (the map)

## Goal

From the pickup on, the customer follows the fox on his scooter through the streets of Azaz in the app's own colours, by day and by night, opens the map over the screen, and is never shown an old position as a new one.

## Plan

The approved drawing is `.claude/state/order/` (owner, 2026-12-30), on the owner's machine only, so this slice is built **locally**. Its rules are in the README there («The map», «The captain is the fox on his scooter») and in `src/map.js` and `src/screen.js` (`view`, `look`, `steer`, `ride`, `lost`, `names`). Its states: `picked`, `half`, `near`, `tour`, `wide`, `wideAway`, `car`, `noLine`, `oldPoint`.

The map takes the place of today's on today's order screen, under the captain; D.23b puts the same widget into the head.

**The server's part** is a commit of its own: `restaurant: mapPoint` in `CustomerOrderRouteDto`, through `restaurantPoint` of `ordering/order-routes.ts`, also after a handover; then `pnpm generate:api`. No migration.

1. **First, the unknown** (about 20 minutes, thrown away if it fails): a widget over MapLibre that takes its place from the camera's own events (`trackCameraPosition`, `MapFrame.place`), on the owner's phone in a profile build, dragged and pinched. He must not slide against the street.
   - If he does: while a finger is on the map he is drawn by the map itself, as an image of a symbol layer, and by the widget when it is still. If that is not enough either, stop and ask the owner.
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
10. **Pictures** (`local-run.mjs pictures order-map`): the map is a stand-in there, since tests draw no platform view: a picture of the real style by day and by night, so he, the pin and the buttons are judged over it. On the phone, one walk with the real map: a captain who rides the way of `tour`, sent by `local-run.mjs` in real time.
11. **Measured on the owner's phone** (`scripts/smoothness/flows.mjs`, a flow `ride`): two minutes of riding, the drag, the opening; the target is that of `docs/performance/customer-app.md`.
12. **Docs:** the brand's README (the rider joins «The one exception», with its stops; the table of drawings), `docs/runbooks/maps.md`, architecture §7.2, `packages/core_maps/CLAUDE.md`, `docs/code`, CU-17.

Size (workflow §3.1): 140 to 180 minutes and three compactions, measured against D.21 (90 minutes, two: one moving scene) with the style, the sprite and the nine drawings added. Apart from D.23b for reasons 3 and 4: its unknown must not stop the screen. At a third compaction with building still left it stops at its green checkpoint, and point 3's two other maps are what can wait.

Files:

- `apps/server/src/modules/ordering`: `order-routes.ts`, `order-routes.controller.ts`, `order-routes.test.ts`, `order-routes-handover.test.ts`.
- `infra/maps`: `style.mjs`, `style-day.json`, `style-night.json`, `signs.mjs` (three new), `build.sh`, `Dockerfile`; `infra/infra.test.mjs`; `apps/server/src/storage/maps-publish.ts` and its test.
- `packages/core_maps`: `lib/src/ride.dart` (new), `lib/src/route_map.dart`, `lib/src/route_view.dart`, `lib/src/map_style.dart`, `lib/src/still_map.dart`, `lib/core_maps.dart`; `test/ride_test.dart` (new) and the tests of the changed files.
- `packages/core_ui`: `lib/src/icons.dart` and its test.
- `apps/customer/lib/src`: `orders/rider.dart` (new), `orders/captain_map.dart`, `location/still_map.dart`, `location/pin.dart`, `pubspec.yaml`; `app_ar.arb`.
- `apps/customer/test`: `captain_map_test.dart`, `rider_test.dart`, `order_map_layout_test.dart` (three new), `orders_test.dart`, `checkout_address_layout_test.dart`.
- `scripts`: `raw-values.mjs`, `smoothness/flows.mjs`, `local-run.mjs` (a captain who rides).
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

Checkpoints: the unknown; the server's part; the styles and the sprite; where he is; the nine drawings (**the owner looks at them beside their pictures**); the fox; the map; pictures; the phone; docs and evidence.

## Stopped at

Not started.

## Evidence

## Before deploying

The map is built and published again on each environment (`foxdrop-maps-build`) before the new customer app: without it the app asks for a style that is not there. In development: `docker compose run --rm maps-build`, then `maps:publish`.

## To check on staging

On a phone, by day and by night: an order after its pickup, with a captain who really rides; the map opened, dragged and closed; the captain's phone in airplane mode for three minutes; a captain with a car.

## Notes for the next session

- The first of the four. D.23b comes after it: both change the API contract, `app_ar.arb` and `orders_test.dart`. The map's shape for it is `CaptainMap(orderId, height, wide, onWide, covered)`.
- The numbers of point 4 and 6 (30 s, 40 m, 12 m, 80 m) are proposed here and are tried on a real ride; the drawing gives none.
