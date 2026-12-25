# 15. Security

> Part of the [technology stack](README.md). A bare "§n" here means §n of the technology stack.

## 15.1 Authentication

| Product        | Method                                                                  |
| -------------- | ----------------------------------------------------------------------- |
| Admin panel    | Password (Argon2id) and TOTP, mandatory (AP §5.1)                       |
| Owner portal   | Phone and WhatsApp code (§8.3)                                          |
| Restaurant app | Phone and WhatsApp code; device registration on first sign-in (RA §5.2) |
| Captain app    | Phone and WhatsApp code; one device (CA §4.9)                           |
| Customer app   | Phone and WhatsApp code at «تأكيد الطلب» (CU §5.1–5.2)                  |

- Apps receive a short-lived access token (15 minutes, JWT signed with a rotating key) and a refresh token. Refresh tokens are stored hashed, rotated on every use, and revoked on reuse. A retry within 10 seconds of a token's first use, before its successor is used, is not a reuse: it gets a new pair that replaces the one whose answer was lost (owner decision, 2026-11-05).
- Blocking, closing an account or forcing sign-out revokes every refresh token at once (CU §5.4).

## 15.2 Authorisation

- Roles and permissions checked by NestJS guards on every route (AP §1.3 item 7). The UI hides actions, the server enforces them.
- Every query is scoped by city and by the caller's party (a restaurant sees only its orders, a captain only their tasks).
- Automated tests call every forbidden route for every role (RA §22 item 2).

## 15.3 Data protection

- TLS everywhere; HSTS on the web.
- Phone numbers encrypted at the application level in addition to disk encryption, with a searchable hash; masked by default in the panel (AP §5.4).
- Captain documents in the private bucket only (§5.8).
- No log keeps a customer's delivery point, which the customer app sends in the query of its reads: nginx's access log and the server's hold the path alone, without the query or the `Referer`; nginx's error log, whose lines hold the whole request, takes none from the customer routes; a failed database query is logged without its values, and OSRM logs no request. Tests hold each rule (`infra/infra.test.mjs`, `apps/server/src/logging/`); the details are in `docs/code/infra.md`.
- Audit log append-only, enforced by database permissions (AP §4.6).

## 15.4 Secrets (E7)

- Secrets live in one environment file per environment on the server, outside the repository, readable only by that environment's system user, and reach containers as environment variables (T9). CI secrets, such as the deploy key, are GitHub Actions secrets.
- No secret in an app or a web bundle: routing, maps, WhatsApp and other keys are used only by the server (research §11 item 1).
- Provider keys entered in the panel are write-only (AP §5.4).

## 15.5 Edge protection

No Cloudflare (blocked in Syria) and no CDN in V1 (T9):

- **nginx** on the server is the only public gateway for the API, the panel, the portal, the media and the map (`/maps/`, reads of `public-maps` only, §5.8). Every container listens on `127.0.0.1` or a Docker network only, never on a public address (Docker bypasses the host firewall).
- TLS from Let's Encrypt, with a `CAA` record that allows only it; HSTS on the web (§15.3).
- **Rate limits** in two layers: per-IP limits in nginx (`limit_req`) on the sign-in and code routes, and the server's limits in Valkey (§5.7).
- nginx sets `X-Forwarded-For` to the client address it sees (replacing, never appending), and the API believes the header only from the host nginx runs on (its requests arrive from the gateway of one of the API container's Docker networks), never from another container, so sessions, limits and the audit log record the real client address.
- fail2ban on SSH and on repeated refusals in the nginx logs, the error log's only outside the customer routes (§15.3); the provider's network-level DDoS protection.
- The admin panel MAY be restricted further with an IP allow-list in nginx.

## 15.6 Threat model

What is protected, from whom, and which control answers each. It names kinds of threat only: this repository is public, so a hole found in the code never goes here (report it as [`SECURITY.md`](../../SECURITY.md) says). The controls are the ones the cited sections ask for; what is built is in the [roadmap](../roadmap.md).

**What is protected**

- **Cash in custody:** the platform's cash in the captains' hands and in the desk's drawers (AP §8.5, §9.10.3).
- **The ledger:** the only record of who owes whom (§5.6).
- **Personal data:** phone numbers, delivery points and addresses, the captains' positions and documents. In Azaz, knowing who lives where can put a person in danger.
- **The WhatsApp sending numbers:** without them no new customer signs in (§8.3.3).
- **The panel's accounts,** the owner's above all (AP §5).
- **Keys and secrets:** the environment files, the deploy key and the backups' password (§15.4, §17.2), and the apps' signing keys (§11.4).

**From whom**

| Actor                                                                | What they could gain                                                                                                       | What answers it                                                                                                                                                                                                                                                                                                     |
| -------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| A customer                                                           | Food without paying, a discount twice, another customer's data                                                             | One active order for a new account, dues and the device block (AP §8.8); code limits per customer, phone and device (AP §9.11.1); every amount computed by the server (AP §1.3); every read scoped to its caller (§15.2)                                                                                            |
| A captain                                                            | Cash kept, a pickup recorded for more than was paid, pay for work not done, a customer's number or address after the order | The cash limit and the daily hand-in (AP §8.5.3, §8.5.4); every pickup confirmed or disputed by the restaurant (RA §8.10); arrival and delivery by distance, or with a reason operations see (CA §9.2, C9), and mock-location detection (CA §4.3); the customer's details leave the app when the order ends (CA K8) |
| A restaurant's staff                                                 | A credit for cash they did receive, the owner's figures, a customer's number                                               | A dispute ticket that shows both amounts and how the pickup was confirmed (AP §9.9.3); a cashier sees no commission, net amount or statement (RA §5.4); the restaurant never sees the number (RA §1.4)                                                                                                              |
| An operator of the panel                                             | An outcome or a compensation given to a friend, a list of customers taken out                                              | Roles checked by the server, caps and approvals (AP §6); a reason for each sensitive action, and an audit event for each action, number shown and export (AP §4.5, §4.6, §5.4); a blind count at the drawer's close (AP D30)                                                                                        |
| An outsider on the internet                                          | An account by guessing codes, the sending numbers banned by mass requests, the service down                                | Code and request limits and App Check (§8.3.2, §8.3.3); password and TOTP on the panel (AP §5.1); nginx as the only gateway, with its limits (§15.5)                                                                                                                                                                |
| Someone on the phone who claims to be a captain or a restaurant user | An emergency sign-in code read out to them                                                                                 | Operations verify the person by a phone call; a reason and an audit event for each code, which lasts 10 minutes and works once (§8.3.5)                                                                                                                                                                             |
| Someone who robs a captain, perhaps through a false order            | The cash and the phone                                                                                                     | The cash limit (AP §8.5.3); the emergency button (CA §9.11); what happens to stolen custody is open in the [backlog](../backlog.md)                                                                                                                                                                                 |
| Whoever holds a stolen phone                                         | The orders, custody or restaurant account of the person signed in                                                          | A captain's phone released by operations (CA §4.9); a customer signed out of every device by themselves or support (CU §5.4); a restaurant's device signed out by an owner or the panel (RA §14.2, §5.3); each ends the sessions at once (§15.1)                                                                    |
| A compromised dependency or build step                               | The server's secrets, or an app update that everybody installs                                                             | Exact versions (§19.4), and for npm packages a day's wait and no install scripts (`renovate.json`, `pnpm-workspace.yaml`); build actions pinned by digest (`renovate.json`); a deploy key that may run one script only (`docs/code/infra.md`); no secret in an app (§15.4)                                          |

**Risks accepted:** those of [§22](22-risks-and-open-items.md), for the reasons given there: WhatsApp as the only code channel, and its terms (items 1 and 2), hosting without Cloudflare (item 9), and one shared server without a standby (item 10). A limit that a cited section records as decided is settled too, such as those of App Check (§8.3.3), root and jailbreak signals that do not block (§14.3) and a pickup confirmed by its timer (RA R20).

**Decided by the owner on 2026-12-25.** The first, second and fourth are still to be built ([backlog](../backlog.md)):

1. **The phone as the only proof of who someone is.** Whoever takes over a number, or holds a phone unlocked, is that person until somebody reports it. The money screens of the captain and of a restaurant's owner will ask for a PIN or a biometric check; the customer app stays as it is.
2. **An agreement that no check sees:** one person who holds OPS and FIN (AP D1), or a captain who agrees with a cashier or a customer. The owner will review once a week, in the panel, the orders one person both changed and took the cash for, and the cases that repeat between the same captain and restaurant or customer.
3. **One break-in reaches everything.** Production stays on the shared server, with a review of its protection before launch (§22 item 10).
4. **How long delivery points are kept.** An order's exact point and address are deleted after 90 days (AP §8.8).

A risk that nobody has accepted is added here as «for the owner to decide», never as accepted.
