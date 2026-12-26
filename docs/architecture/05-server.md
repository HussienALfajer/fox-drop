# 5. Server

> Part of the [technology stack](README.md). A bare "§n" here means §n of the technology stack.

## 5.1 Language and framework

- **TypeScript (strict), Node.js current LTS, NestJS on Fastify.**
- One language across the server, the admin panel and the owner portal: shared validation schemas and types.
- NestJS enforces the module structure of §4, has dependency injection, guards for permissions, and OpenAPI generation.
- **Validation:** Zod schemas at every API boundary, shared with the web clients (`nestjs-zod`).
- **Database access:** **Drizzle ORM** with SQL-first migrations (`drizzle-kit`), reviewed as SQL. Complex reporting queries are written as plain SQL.

## 5.2 Data model rules (MUST)

- `city_id` on every business record from day one (AP §1.3 item 6).
- Primary keys are **UUIDv7** (time-ordered). Human numbers (`#10423`, `AZ-2026-000123`, `T-5521`, AP §4.8) are separate columns from per-city sequences.
- Times are stored as `timestamptz` in UTC. The city's time zone is applied for display and for the business day (AP §4.3).
- Money is stored as **`bigint` in minor units** with an explicit currency code on every amount. The minor unit per currency comes from `fx`. Floating point is never used for money.
- Every order keeps a snapshot of the exchange rates, the fee rule, the commission and the pay table version it used.
- Phone numbers are stored in E.164 format.
- Soft state, such as "closed account", is a status column. Business records are not deleted.

## 5.3 API (E6)

- **REST over HTTPS, documented by OpenAPI 3.1** generated from the NestJS controllers.
- Clients are generated in CI: Dart (`openapi-generator`, `dart-dio`) for the Flutter apps, TypeScript (`openapi-typescript`, `openapi-fetch`) for the web. A breaking change fails the build of a client.
- Separate route groups per product: `/admin/*`, `/merchant/*`, `/captain/*`, `/customer/*`. Each group has its own guards and rate limits.
- Versioned under `/v1`. Apps also send their app version; the server can refuse versions below `app.*.min_version` (AP §9.14).
- **Idempotency:** every command carries an `Idempotency-Key` header (RA §4.7). The server stores the key with the response for 24 hours and returns the stored response for a repeat. Exception: a command whose answer is a secret shown once (the emergency sign-in code, §8.3.5) takes no key, since storing its response would store the secret; a repeat issues a new one. A restaurant command that only sets a value takes none either (RA §2.4).
- **Optimistic concurrency:** commands on an order carry the order version they were made against. A stale command returns `409` with the current state, which the apps explain (RA §4.7).
- **Server time:** every response carries a `Server-Time` header. The apps compute their clock offset from it (RA §4.7).
- **Light and heavy reads are separate** (CU §4.5): lists come first from a cheap cached call, estimates and fees after.
- GraphQL is not used: it adds caching complexity without benefit on weak networks.

## 5.4 Database

- **PostgreSQL**, latest stable and at least 18 (the migrations use its built-in `uuidv7()`), self-managed in its container on the shared server, with no standby and no read replica in V1 (T9, §17.2).
- **PostGIS** for zones (polygons), point-in-zone checks, distance checks and the vote heatmap.
- **Partitioning** by month for orders, order events, location history, ledger entries and the audit log.
- **Search in V1:** every word compared in one normalised form that removes diacritics and tatweel and unifies «أ إ آ ا ٱ», «ة ه» and «ى ي» (`searchText`, owner decision 2026-11-18, CU §8.3); the panel's name searches use `ILIKE`. PostgreSQL full text and a `pg_trgm` index come when the catalogue or the customers outgrow it (when needed).
- **Backups:** §17.2 (continuous WAL archiving with pgBackRest before launch, slice L.5; staging has a nightly `pg_dump` until then, `infra/server/backup.sh`).
- The reporting module reads the primary in V1; it moves to a read replica once one is needed (§17.4).

## 5.5 Order state machine, timers and the outbox (E3, E4)

- The order lifecycle (AP §8.1) is an explicit state machine in the `ordering` module. Each transition:
  1. checks the current state and version,
  2. writes the new state and increments the order version,
  3. appends a row to `order_events`,
  4. schedules or cancels the timers this state needs,
  5. writes the outgoing events to the outbox,
  6. all in **one transaction**.
- **Timers** are pg-boss jobs created in that transaction, so a timer exists exactly when its state exists. When it fires, the job re-reads the order and acts only if the state and version still match. A late or repeated job is therefore harmless.
- **Outbox:** a relay job reads committed outbox rows in order and publishes them to Centrifugo and to push. Delivery is at least once; clients ignore events older than the version they show (RA §4.3).
- **From V3:** when errands, stores and multi-step flows multiply the long-running processes, move them to **Temporal**. The state-machine and outbox design above makes this a module change, not a rewrite.

## 5.6 Ledger

- **Double entry.** Every money movement is one journal with two or more entries that balance to zero per currency.
- Accounts per party and purpose: captain custody per currency, captain earnings, restaurant account, platform revenue, platform cash per drawer, discounts, compensation and so on (AP §8.5, §8.7, §8.11).
- Entry types are enum values (for example `custody.pay_merchant`, `earn.order_pay`, CA §0).
- **Append-only, enforced in the database:** the application role has `INSERT` and `SELECT` on ledger tables, never `UPDATE` or `DELETE`. Corrections are reversing journals with a reason (AP §1.3 item 5).
- Balances are computed from entries; V1 caches none. The first cached balance brings its nightly reconciliation job, which rebuilds it from the entries and alerts on any difference.
- The ledger is designed for V5 from day one: a wallet is one more account type, and an e-payment is one more journal type.

## 5.7 Valkey (E2)

- Last known captain position and state, as a GEO set per city, for `GEOSEARCH` in dispatch.
- Rate limits (OTP, API), short locks, and caches (settings, menus, home sections).
- Everything in it can be rebuilt from PostgreSQL or from the next location update.

## 5.8 Files and images

- **S3-compatible object storage self-hosted on the server** (T9): **Garage**, the same software as in development (T7). It listens only on the server and is reached through nginx on FOX DROP's domain, so phones in Syria reach it without any outside provider. The server's storage setup (`apps/server/src/storage/`) creates its layout, its keys (the server's, which reads and writes, and a reader for imgproxy and the backups) and its buckets, and runs again on every deploy. Three buckets per environment:
  - `public-media` (slice 2.5): menu photos, logos, covers, later banners. Served by nginx through **imgproxy** under `/media/` on every host, which resizes and converts to WebP at four fixed widths (160, 320, 640 and 1280 pixels; presets only, so the URLs need no signature) for the app to pick by screen size (CU §4.5); nginx caches the results, in place of a CDN in V1. A key names one upload and is never reused, so a cached image never goes stale.
  - `private-docs` (with its first use, the captain documents): captain documents, contracts, report photos, and the captains' voice notes when they are built (CA C27). Encrypted at rest, never public, opened with short-lived signed URLs, every view audited.
  - `public-maps` (slice 2.29a, §7.2): the map of the city's region (the PMTiles file, the style, the glyphs and the sprite), written only by the server's `maps-publish` command from a build of OpenStreetMap data (`infra/maps/`, `docs/runbooks/maps.md`) and served to everyone by the storage's website endpoint behind nginx's `/maps/` on every host, range requests included. It is the only bucket with website access.
- Uploads go directly from the app to storage with a pre-signed `PUT` that signs the type and the size, so the storage refuses any other body; the panel and the owner web portal upload to `/public-media/incoming/<file>` on their own origin, which nginx forwards to the storage for `PUT` only (no CORS). Before linking the file to a record, the server copies it to its published key, which no upload URL covers, and checks the copy's size, type and first bytes (the `files` module, §4.2); nginx serves only published keys.
- `public-media` and `private-docs` are copied every night, encrypted, to a destination off the server (§17.2). `public-maps` is not: it is rebuilt from OpenStreetMap.

## 5.9 Exports

Excel exports (AP §9.10.1, §9.17) are generated on the server by a worker job with **ExcelJS**, stored in `private-docs` for 24 hours and downloaded through a signed URL. Every export is audited (AP §5.4).
