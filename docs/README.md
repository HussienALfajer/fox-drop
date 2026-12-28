# FOX DROP documentation

Start here. This page says where each kind of information lives. Each rule has exactly one home; other documents point to it instead of repeating it.

## Map

| Folder or file                                                       | What it holds                                                                                                                                    |
| -------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| [`product/v1/admin-panel/`](product/v1/admin-panel/README.md)        | Admin panel V1 spec (AP)                                                                                                                         |
| [`product/v1/restaurant-app/`](product/v1/restaurant-app/README.md)  | Restaurant app and owner web portal V1 spec (RA)                                                                                                 |
| [`product/v1/captain-app/`](product/v1/captain-app/README.md)        | Captain app V1 spec (CA)                                                                                                                         |
| [`product/v1/customer-app/`](product/v1/customer-app/README.md)      | Customer app V1 spec (CU)                                                                                                                        |
| [`domain/`](domain/README.md)                                        | Shared domain rules (AP §8): order statuses, timers, order money, custody and earnings, currencies, restaurant account, trust, outcomes          |
| [`architecture/`](architecture/README.md)                            | Technology stack and architecture                                                                                                                |
| [`brand/`](brand/README.md)                                          | The brand files: the logo with its rules, the app icon and the fox character                                                                     |
| [`runbooks/`](runbooks/staging-cycle.md)                             | Run books: [the whole order cycle on staging](runbooks/staging-cycle.md) on real phones, and [building and publishing the map](runbooks/maps.md) |
| [`launch/dod-checklist.md`](launch/dod-checklist.md)                 | Every item of the four definitions of done, the test or staging demonstration that proves it, and its state                                      |
| [`performance/customer-app.md`](performance/customer-app.md)         | How smooth the customer app is: every movement measured on a phone, the proven causes, and the proposed rules                                    |
| [`code/`](code/)                                                     | What the features of each code folder do and why, one file per folder (`code/<folder path>.md`); grep it, never read it whole                    |
| [`process/development-workflow.md`](process/development-workflow.md) | How the project is built with Claude Code: risk tiers, the slice loop, definition of done, verification, pull requests, hooks                    |
| [`process/design-method.md`](process/design-method.md)               | How the look is chosen, split into components, built and changed: the tools, one screen's steps, where a part lives, when a component is done    |
| [`slices/`](slices/README.md)                                        | One file per slice since 2026-11-23: its plan, progress, evidence and hand-over                                                                  |
| [`backlog.md`](backlog.md)                                           | Open items that outlive a slice: decisions waiting for the owner, non-blocking review findings, follow-ups                                       |
| [`roadmap.md`](roadmap.md)                                           | Versions V1–V6 and the V1 build phases, and the status of every slice                                                                            |
| [`open-questions.md`](open-questions.md)                             | Where every open item lives                                                                                                                      |

The principles behind the decisions: the product's in AP §1.3, RA §1.4, CA §1.4 and CU §1.4, the design's in [`process/design-method.md`](process/design-method.md) with the brand's rules in [`brand/`](brand/README.md), and security's in [architecture §15](architecture/15-security.md), with the threat model in §15.6.

## Citations

Documents cite each other by spec code and section number:

| Code | Document                                                     |
| ---- | ------------------------------------------------------------ |
| AP   | Admin panel spec. AP §8 is in [`domain/`](domain/README.md). |
| RA   | Restaurant app spec                                          |
| CA   | Captain app spec                                             |
| CU   | Customer app spec                                            |

A bare "§n" means a section of the document the file belongs to; each file says which document that is in its first line. File names start with the section number, so "CA §9.4" is `product/v1/captain-app/09-the-active-order/04-the-pickup-request.md`.

## Decisions

Each document records its decisions in its §2. The ID prefix tells you where to look:

| Prefix | Meaning                                                              | Home                                                  |
| ------ | -------------------------------------------------------------------- | ----------------------------------------------------- |
| D      | Owner decisions for the admin panel and the shared domain            | [AP §2](product/v1/admin-panel/02-owner-decisions.md) |
| R, S   | Owner decisions (R) and spec-author rules (S) for the restaurant app | [RA §2](product/v1/restaurant-app/02-decisions.md)    |
| C, K   | Owner decisions (C) and spec-author rules (K) for the captain app    | [CA §2](product/v1/captain-app/02-decisions.md)       |
| U, Q   | Owner decisions (U) and spec-author rules (Q) for the customer app   | [CU §2](product/v1/customer-app/02-decisions.md)      |
| T, E   | Owner decisions (T) and architecture rules (E) for the technology    | [Architecture §2](architecture/02-decisions.md)       |

Spec-author and architecture rules (S, K, Q, E) stand until the owner changes them. A new decision goes into §2 of the document it belongs to, with its date and reason, and every section that depends on it is updated in the same change.

## Language

Documentation, code and commit messages are in English. Arabic appears only as user-facing labels in «guillemets»; in the apps those labels live in translation files.
