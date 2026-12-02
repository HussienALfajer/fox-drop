# FOX DROP design

The design system and the UI/UX of the five surfaces: the customer, restaurant and captain apps (Flutter) and the admin panel and owner portal (web).

## Clean start (owner, 2026-12-01)

The design work starts again from nothing on 2026-12-01, as if none had existed before. Everything made earlier is archived and is **never read, restored or reused**: the Figma files moved to the `99 Archive` folder, this folder's earlier files in git history, old branches, pull requests and their reviews on GitHub, earlier sessions' transcripts, artifacts and reports, and any memory of them. If a task seems to need any of it, ask the owner instead.

What stays as input: the specs (`docs/product/`), the identity pack ([`../brand/`](../brand/README.md)) and the translation files.

## Order of work (owner, 2026-12-01)

Each phase ends with the owner's approval before the next starts. No one can do field research in Azaz and there is no designer yet (owner, 2026-12-01): research is desk research and the pilot launch is the field test, Claude leads phases 1 to 4, and a freelance designer with right-to-left experience reviews phases 5 and 8. Documentation stays short: a page or two per phase.

| #   | Phase                  | Output                                                                                                                                                                                                                                                                                       |
| --- | ---------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0   | Framing                | Done: [`00-framing.md`](00-framing.md), goals, constraints, success measures and principles (owner approval 2026-12-01)                                                                                                                                                                      |
| 1   | Research               | Done: [`01-research.md`](01-research.md), desk research, the hypothesis log with its decision bands, five sign-up questions and the pilot's measurement plan (owner approval 2026-12-01)                                                                                                     |
| 2   | Definition             | Done: [`02-definition.md`](02-definition.md), six proto-personas with traced traits, one journey per party and the blueprint of one cash order with 17 fail points (owner approval 2026-12-02)                                                                                               |
| 3   | Flows and architecture | Done: [`03-flows.md`](03-flows.md) and one file per surface, the screen maps, navigation, flows and a state table for every screen, with a coverage check (owner approval 2026-12-02)                                                                                                        |
| 4   | Grey wireframes        | In progress: [`04-wireframes.md`](04-wireframes.md); part (a), sign-in and the customer app, approved 2026-12-02; part (b), restaurant app and owner portal, approved 2026-12-03 (Figma, clickable prototype, expert evaluation and a persona review); next (c) captain app, (d) admin panel |
| 5   | Visual direction       | Two or three directions on one key screen of each app; the font (the same in Figma and in code), the primary colour and navigation settled; reviewed by a freelance designer                                                                                                                 |
| 6   | Foundations and tokens | Colour, type, spacing and shape from the chosen direction, in primitive, semantic and component tiers, as DTCG in the repository                                                                                                                                                             |
| 7   | Components             | Only what the approved wireframes need, with every state, in Figma and in code together                                                                                                                                                                                                      |
| 8   | Final screens          | One app at a time, then a second test round and an accessibility review                                                                                                                                                                                                                      |
| 9   | Handoff and build      | The first flow in code proves the chain: tokens, Flutter theme, screen                                                                                                                                                                                                                       |
| 10  | Governance             | Short rules and a component registry                                                                                                                                                                                                                                                         |
