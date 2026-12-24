# The brand's font files

CoFo Sans Pro Arabic is licensed and this repository is public, so its files must not be committed: Git ignores them here. They live in the owner's private `fox-drop-fonts`, with the small font that draws «₺», which CoFo lacks.

- `node scripts/fetch-fonts.mjs` copies them here, for someone with access to that repository. Run it again when the pinned commit changes.
- Without them everything works in the system's font, except a release build, which stops at its start and says what to run (`lib/src/fonts.dart`).
- CI fetches them only in the jobs that ship an app from `main`, and checks each build for them.
