# packages/core_maps

The rules and the layout are in `packages/core_maps/CLAUDE.md`.

## The still map (`still_map.dart`, slice D.22b)

- **How:** MapLibre has no picture without a live map. A map without gestures reads the tiles under a plain ground; at its first idle `takeSnapshot` gives the picture, which takes its place. The platform's view is released then. The last six pictures are kept in memory by their `MapFrame`, so the same place comes at once.
- **Another place is another map** (`ValueKey(frame)`): the picture of the one before never shows.
- **The logo and the credit** that MapLibre writes at the foot are cut off: 40 more are asked for at both ends. The caller must show «© OpenStreetMap» itself.
- **Without a connection** the ground stays, and the map is made anew until its picture comes: 5 s after it came to rest with nothing on it, then twice as long each time up to 40, and after 40 s when it never comes to rest, since it may only be slow. With its tiles cut, the phone's map never came to rest, so there the 40 s decide. On a phone MapLibre asked for nothing more in 32 s after its tiles had failed (2026-12-30). A map at rest with nothing drawn on it is never taken as a picture. A picture reads its tiles by itself, so one that fails shows the live map and is taken again from it after the same waits.
- **Measured** (2026-12-30): on the owner's phone, with its tiles already read once, under a second; on an emulator 1.9 s for the first picture.
