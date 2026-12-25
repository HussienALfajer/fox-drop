# apps/server

> Moved here from `apps/server/CLAUDE.md` on 2026-11-20. In these notes, a folder's `CLAUDE.md` (or "its `CLAUDE.md`") means that folder's file under `docs/code/` when there is one, otherwise the folder's own `CLAUDE.md`; the folder's own `CLAUDE.md` now holds only the rules for working there.

The FOX DROP server: one NestJS on Fastify application, strict TypeScript, ES modules (architecture §4, §5).

## Layout

- `src/modules/<name>/`: one folder per module of architecture §4.2, created by the first slice that needs it.
  `index.ts` is the module's public entry: its Nest module, public service and domain events.
  Everything else in the folder is private.
- Everything else in `src` is the shared layer: `http/` (the API app and route groups), `database/` (the connection and the migration runner), `valkey/` (the Valkey client), `jobs/` (pg-boss), `centrifugo/` (the tests' Centrifugo), `storage/` (the object storage's setup command, the map's publishing command `maps-publish` (architecture §7.2) and the tests' Garage, `startTestStorage`), `logging/`, `phone/` (`maskedPhone`, the panel's masked number with its own calling code, slice D.11a; shared so captains, customers and reporting need not load identity's entry), `roles/` (process roles), `seed/` (the placeholder data of development and staging) and `main.ts`.
- **Phone metadata** (slice D.11a): `libphonenumber-js` 1.13.15, pinned exactly (MIT), read with its `max` metadata (`libphonenumber-js/max`) in `identity/app-phone.ts` and `phone/masked-phone.ts` only.
- `src/modules/<name>/schema.ts`: the module's Drizzle tables, in the PostgreSQL schema of the module's name.
  `migrations/`: the SQL migrations generated from them.
  `db/`: the one-time bootstrap of the database roles.
- Tests sit next to the code as `*.test.ts`;
  `test/` holds tests of the tooling and their fixtures.
  Vitest spreads files, not tests, across its workers and CI's shards, so a test file whose tests take more than about 30 s splits by its top-level `describe`s into files that share their setup and helpers through a `<name>.fixture.ts` beside them (`ordering/order-edits.fixture.ts`; kept out of the build like the tests).
  CI's shards split the files by their measured seconds (`test/timed-shards.ts`, `test/test-seconds.json`: the files of 4 s or more on CI, median of four runs; an unlisted file counts 2 s). Refresh the list from a run's per-file times when a shard runs well past the others.
  Each test file importing a fixture gets its own app, database and Valkey.

## Rules

- **Module boundaries:** a module imports another module only from its `index.ts`.
  `eslint-plugin-boundaries` fails any other import, and every file under `src` must belong to a module or the shared layer (`eslint.config.mjs`, proved by `test/module-boundaries.test.ts`).
- **Routes:** every controller uses `AdminController`, `MerchantController`, `CaptainController` or `CustomerController` from `src/http/route-groups.ts`, never Nest's `Controller` (a lint rule).
  Routes are served under `/v1/<group>/` (architecture §5.3).
- **Access, deny by default (architecture §15.2):** every route declares who may call it with a decorator from `src/http/access.ts`: `@Public()`, `@SignedIn()`, `@RequirePermission('<permission>')` or `@RequireAnyPermission(...)` (any one of them) for admin routes, `@AppSignedIn()` for an app route that needs the app's bearer token (`{ portal: true }` on a restaurant route the owner web portal may call with its cookie, RA §17), `@AppSignedInOrGuest()` for one open to guests that answers more to a signed-in user (`@OptionalAppSession()`, null for a guest; a token that fails is still `401`), `@RealtimeProxy()` for a route only Centrifugo calls (its secret header; kept out of the OpenAPI document with `@ApiExcludeEndpoint()`);
  a handler takes the session with `@CurrentAdminSession()` or `@CurrentAppSession()`.
  They live in the shared layer so every module can use them, the settings module included, which the identity module imports.
  `RouteAccessGuard` in the identity module (registered in `api.module.ts`) refuses a route that declares nothing with `403`.
  A new route also goes into the route table of `src/modules/identity/admin-team.test.ts`, which calls every route with every role and fails on a route it does not know.
- **DTO names:** a `createZodDto` class's name is its schema's name in the OpenAPI document, so names are unique across the server;
  prefix a route group's DTOs with the group when another group has the same one (`CustomerSignInDto`).
  `src/http/openapi.test.ts` fails on a repeated name.
- **Idempotency (architecture §5.3):** a command route takes the `Idempotency-Key` header with `@Idempotent()` (documents it, so the clients send it) and `@IdempotencyKey()` (`400 idempotency_key_required`) from `src/http/idempotency.ts`.
  The module that runs the command keeps the key with its result in the command's own transaction, in its own schema (`ordering.idempotency_keys`), and answers a repeat within 24 hours with that result.
  A command idempotent by its nature needs no key either: one that sets a state to a value (the admin settings and content edits) or answers a repeat with what the first did (acknowledging an alert).
  So does a command whose repeat is refused because of what the first changed, and which names its target: the emergency stop's start (`409 already_stopped`) and resume (by the stop's id, `409 stop_ended`).
  The other exception is a command whose answer is a secret shown once, such as the emergency sign-in code (architecture §8.3.5) or a pre-signed upload URL (`POST /v1/admin/uploads`): it takes no key, since storing its result would store the secret, and a repeat makes a new one.
- **Validation:** request bodies, queries and params are Zod schemas wrapped with `createZodDto` from `nestjs-zod`; the global pipe rejects a mismatch with `400`.
- **OpenAPI (E6):** the document is generated from the controllers (`src/http/openapi.ts`);
  each route group is its tag, so each client has one API class per group.
  Declare every response with `@ZodResponse({ status, type })` and a `createZodDto` class, so the response is parsed by its schema and documented with it (`src/http/openapi.test.ts` fails an operation without a documented success response).
  After changing a route or a schema, run `pnpm generate:api` from the repository root and commit the regenerated `packages/api-schema` and `packages/core_api`;
  `pnpm verify` fails on a stale contract.
  No `z.discriminatedUnion` or `z.union` of objects in a route's schema: they become `oneOf`, which the generated Dart client cannot take (`dart analyze` fails on it);
  use one object with a `kind` and the fields of the other kinds null, checked by the route (`admin-delivery-fees.controller.ts`, slice 2.37a);
  `openapi.test.ts` fails on a `oneOf`.
- **Server-Time:** every response carries `Server-Time`, the server clock in Unix milliseconds.
  Do not remove the hook in `create-api-app.ts`.
  Two raw Fastify replies skip it: the `503` while the server is closing and the reply to a malformed HTTP request.
- **Logs:** use the Nest `Logger` or the `nestjs-pino` logger, never `console`.
  Logs pass through `src/logging/redact.ts`: name fields so it can find secrets (`code`, `otp`, `token`, `password`, `phone` and the rest of its lists), and add a key there when a new kind of secret appears.
  Redaction runs on every finished log line (`hooks.streamWrite`): secret field names by their ending, phone numbers in any string, and the values of a failed query (Drizzle puts them in the error's message and its `params`), which may be a customer's point, name or address.
  Requests are logged by id, method and path only, so a code or token never goes in a URL path;
  put it in the body.
- **Placeholder data** for development and staging (AP §13 items 4 and 5) goes in `src/seed/placeholder-seed.ts`, through the modules' public services, never in a migration.
  The API runs it at start when `FOX_DROP_ENVIRONMENT` is `development` or `staging`, and it sets each value only while it is missing, so an edit on staging is never replaced.
  Reference data every environment needs stays in its migration.
- **Process roles:** `PROCESS_ROLE` is `api`, `worker`, `dispatcher` or `otp-sender` (architecture §4.4). Background work joins its role in `src/roles/start-role.ts`.
- **Database:** follow the `db-migration` skill for every schema change.
  Two roles (`db/bootstrap.sql`): `fox_drop_migrator` runs the migrations and owns the schemas;
  the server connects as `fox_drop_app` (`DATABASE_URL`), which gets `SELECT`, `INSERT` and `UPDATE` on its tables, never `DELETE`, and can never change the schema.
  Append-only tables (the audit log, the ledger, later the order events) get `SELECT` and `INSERT` only.
  `src/database/migrations.test.ts` proves it on a freshly migrated database, so `pnpm verify` needs Docker running: Vitest's global setup (`src/database/test-postgres.global-setup.ts`) starts one PostGIS per run with Testcontainers and migrates its template once, and `startTestDatabase()` (`src/database/test-database.ts`) gives each database test file its own copy.
  Every container a test run starts (PostGIS, the Valkeys, a file's Centrifugo or Garage) carries the label `fox-drop.server-test-run=<host>/<pid of the run's Vitest>` (`src/database/test-containers.ts`; a test file reads its run's labels with `inject('testRun')`). Ryuk removes a run's containers about 10 s after the run ends or is killed; when Ryuk itself is gone (a Docker Desktop restart, Ryuk disabled) nothing removes them, so each run's global setup first removes, with their volumes, the labelled containers of a Vitest process that no longer runs. Containers Testcontainers starts itself (Ryuk, the `sshd` of `exposeHostPorts`) carry no label and rely on Ryuk alone.
  The files share the server and its roles, so a test that reaches anything cluster-wide (`pg_locks`, `pg_stat_activity`, terminating a backend) limits it to `current_database()`.
  A module that reads or writes its tables imports `DatabaseModule` and injects `DATABASE`: one pool per process, built from `DATABASE_URL`, closed on shutdown.
- **Jobs and timers (architecture §5.5):** pg-boss in the `pgboss` schema.
  The migration role installs or upgrades it and creates every queue (`installJobQueue` in `src/jobs/job-queue.ts`, run by `runMigrations`), and waits for the upgrade's background steps, and grants the application role its rows, `DELETE` included since pg-boss deletes completed jobs after their retention (never `pgboss.version`);
  a new queue goes into `QUEUES` with `QUEUE_OPTIONS` (retries with backoff).
  The application role's pg-boss never migrates and refuses to start on another schema version, so a pg-boss update that changes `pgboss.version` is a non-backward-compatible migration: the owner approves it, and Renovate keeps it apart (`renovate.json`).
  A module imports `JobsModule` and injects `Jobs`: `send` a timer inside the transaction of its state with `{ db: inTransaction(tx) }`, so it exists exactly when the state commits;
  the worker `work`s the queue (its polling and batch size are options), and the handler re-reads the record under its lock and acts only on the state and version the job carries.
  `Jobs` connects on first use and only the `worker` supervises.
- **Valkey:** a module that caches, locks or limits in Valkey imports `ValkeyModule` and injects `VALKEY`: one client per process, built from `VALKEY_URL`, closed on shutdown.
  Nothing in Valkey is the only copy (architecture §5.7);
  a test takes one with `startTestValkey()` (`src/valkey/test-valkey.ts`): the global setup (`src/valkey/test-valkey-slots.ts`) starts one Valkey per Vitest worker slot (`VITEST_POOL_ID`) on the slot's first request, at most `maxWorkers`, and a file gets its slot's instance after closing the earlier file's connections and emptying its keys and scripts (`FLUSHALL`, `SCRIPT FLUSH`), so a file still has an instance to itself while it runs. Its `stop()` does nothing; the run's teardown stops them.
  Until 2026-11-25 every one of the 92 Valkey test files started its own container: 144 a run, the whole suite 268 s; per slot it starts 12 and took 166 s and 156 s on the same machine.
  The rest of a run is about 42% import: each test file runs in a fresh process and evaluates the API app again (3.2 to 4.1 s in an idle worker: the server's own modules 1.3 to 1.6 s, `exceljs` and `@sentry/nestjs` 0.3 to 0.6 s each, `testcontainers` 0.3 s); SWC's output is cached (transform 1 to 2%). Measured 2026-11-25: `--pool=threads` 163 s (no gain); `--no-isolate` 104 s but 28 files fail on module state shared between files (a pool ended by the earlier file), so isolation stays.
  Since 2026-11-25 a test file loads neither `exceljs` (`newWorkbook()` in `src/workbooks/new-workbook.ts` imports it with the first workbook a process makes; a lint rule refuses a value import elsewhere outside tests) nor Testcontainers (the global setup's halves live in `src/database/test-postgres.ts` and `src/valkey/test-valkey-slots.ts`; `test/test-containers.test.ts` keeps them out of `test-database.ts` and `test-valkey.ts`): a typical file's import went from 3.0 s to 2.5-2.7 s, and four interleaved whole runs each, on one machine, from 159-179 s (median 176 s, import 39-44%) to 149-155 s (median 152 s, import 35-37%; a fifth took 198 s with a test timed out under load).
  What a file still imports: the server's own modules (1.1 to 1.4 s through `cashdesk`, `captains`, `customers`), `@sentry/nestjs` 0.43 s (kept: `ErrorTrackingFilter` extends Sentry's filter at load, and Sentry is meant to load before the code it instruments), `drizzle-orm/node-postgres` 0.27 s (every database access).
  Garage stays one container per file (14 files): its buckets have fixed names the server uses, so a file cannot get its own, and emptying and setting up a shared one again (objects, buckets, keys) would save about 1.5 s of the 2 s start in each of 14 files, about 2 s of a run's wall time, below its noise.
- **Centrifugo:** real time goes through the `notifications` module (its `CLAUDE.md`);
  a test starts a Centrifugo with `src/centrifugo/test-centrifugo.ts`, whose proxies can call an API listening on a real port.
- **Imports** end in `.js` (Node ES modules). Classes injected by Nest are imported as values, not with `import type`, so decorator metadata survives.

## Commands

From the repository root:

- `pnpm --filter @fox-drop/server test` (or `lint`, `typecheck`, `build`). Every test run, even of one file that needs no database, starts the run's PostGIS first, so Docker must be running.
- `docker compose up --detach` (after copying `.env.example` to `.env`), then `pnpm --filter @fox-drop/server db:migrate`: the local services and database.
- `pnpm --filter @fox-drop/server db:generate --name <module>_<change>`: the SQL migration for a schema change.
- `docker build -f apps/server/Dockerfile -t fox-drop-server .`, then `node apps/server/scripts/smoke-image.mjs fox-drop-server`: starts the image in each role (the `server-image` CI job).

NestJS stays on 11.x until `nestjs-zod` supports NestJS 12.
