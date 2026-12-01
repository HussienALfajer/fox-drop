# FOX DROP design

The design system and the UI/UX of the five surfaces: the customer, restaurant and captain apps (Flutter) and the admin panel and owner portal (web).

## Clean start (owner, 2026-12-01)

The design work starts again from nothing on 2026-12-01, as if none had existed before. Everything made earlier is archived and is **never read, restored or reused**: the Figma files moved to the `99 Archive` folder, this folder's earlier files in git history, old branches, pull requests and their reviews on GitHub, earlier sessions' transcripts, artifacts and reports, and any memory of them. If a task seems to need any of it, ask the owner instead.

What stays as input: the specs (`docs/product/`), the identity pack ([`../brand/`](../brand/README.md)) and the translation files.

## Order of work (owner, 2026-12-01)

Each phase ends with the owner's approval before the next starts. Documentation stays short: a page or two per phase.

| #   | Phase                  | Output                                                                                                                                                               |
| --- | ---------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0   | Framing                | One page: goals, constraints (cheap phones, sunlight, unstable internet, right to left), success measures                                                            |
| 1   | Research               | Short interviews and on-site observation with 3 to 5 people of each party in Azaz, and a summary of the findings                                                     |
| 2   | Definition             | Short personas, journeys and a service blueprint linking the parties around one order                                                                                |
| 3   | Flows and architecture | Each app's screen map and its flows with every state                                                                                                                 |
| 4   | Grey wireframes        | The main flows without colour, a clickable prototype, tested with the same people                                                                                    |
| 5   | Visual direction       | Two or three directions on one key screen of each app; the font (the same in Figma and in code), the primary colour and navigation settled; reviewed by the designer |
| 6   | Foundations and tokens | Colour, type, spacing and shape from the chosen direction, in primitive, semantic and component tiers, as DTCG in the repository                                     |
| 7   | Components             | Only what the approved wireframes need, with every state, in Figma and in code together                                                                              |
| 8   | Final screens          | One app at a time, then a second test round and an accessibility review                                                                                              |
| 9   | Handoff and build      | The first flow in code proves the chain: tokens, Flutter theme, screen                                                                                               |
| 10  | Governance             | Short rules and a component registry                                                                                                                                 |
