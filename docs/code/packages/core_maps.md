# packages/core_maps

The rules and the layout are in `packages/core_maps/CLAUDE.md`.

## The still map (`still_map.dart`, slice D.22b)

- **How:** MapLibre has no picture without a live map. A map without gestures reads the tiles under a plain ground; at its first idle `takeSnapshot` gives the picture, which takes its place. The platform's view is released then. The last six pictures are kept in memory by their `MapFrame`, so the same place comes at once.
- **Another place is another map** (`ValueKey(frame)`): the picture of the one before never shows.
- **The logo and the credit** that MapLibre writes at the foot are cut off: 40 more are asked for at both ends. The caller must show «© OpenStreetMap» itself.
- **Without a connection** the ground stays and MapLibre tries again by itself; the picture comes when the network does. When no picture can be taken, the live map stays.
- **Measured on an emulator only** (2026-12-30): 1.9 s for the first picture, about 0.9 s for the next ones.
