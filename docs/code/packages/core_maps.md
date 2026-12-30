# packages/core_maps

The rules and the layout are in `packages/core_maps/CLAUDE.md`.

## The still map (`still_map.dart`, slice D.22b)

- **How:** MapLibre has no picture without a live map. A map without gestures reads the tiles under a plain ground; at its first idle `takeSnapshot` gives the picture, which takes its place. The platform's view is released then. The last six pictures are kept in memory by their `MapFrame` and their look, so the same place comes at once.
- **Another place is another map** (`ValueKey(frame)`): the picture of the one before never shows.
- **The logo and the credit** that MapLibre writes at the foot are cut off: 40 more are asked for at both ends. The caller must show «© OpenStreetMap» itself.
- **Without a connection** the ground stays, and the map is made anew until its picture comes: 5 s after it came to rest with nothing on it, then twice as long each time up to 40, and after 40 s when it never comes to rest, since it may only be slow. With its tiles cut, the phone's map never came to rest, so there the 40 s decide. On a phone MapLibre asked for nothing more in 32 s after its tiles had failed (2026-12-30). A map at rest with nothing drawn on it is never taken as a picture. A picture reads its tiles by itself, so one that fails shows the live map and is taken again from it after the same waits.
- **Measured** (2026-12-30): on the owner's phone, with its tiles already read once, under a second; on an emulator 1.9 s for the first picture.

## The ride (`ride.dart`, `ride_map.dart`, slice D.23a)

- **One interval behind.** A new position begins a leg from where he is seen to where he was, in the time the captain needed, so he is never ahead of the last position. After more than 30 s between two he appears at the new place. Within 40 m of the way he is held to it and never goes back along it; two positions in a row over 80 m from it, or three over 40, make him `away`, and the caller reads the way again. From the second one off the way there is no `ahead` and no `left`: a street beside the way must not draw a line back to it. Under 12 m he stands. These numbers are proposals, tried on a real ride in D.23d.
- **`sight(now, landed:)`** is the whole answer for a moment of the server's clock. `landed` puts him at the end of his leg at once, for reduced motion.
- **One GeoJSON source** holds the way ahead, the way behind, the dotted line and the `rooms`; the layers lie under the names. A room is a symbol without a picture that takes a place, so the map's names give way to what Flutter draws there.
- **The names of the streets are hidden** on this map, as in the approved drawing: they would lie along his line. Those of places stay.
- **The style may change** under an open map (day to night): the source and the layers are laid again when the new one has loaded, and nothing is written in between.
- The fox, the pin and the sign are the caller's, drawn over the map at `MapFrame.place` of the camera that `onCamera` reports.
