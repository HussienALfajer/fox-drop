# Phase 3: Flows and architecture

Approved by the owner on 2026-12-02. For each of the five surfaces: the screen map, the navigation model, every important flow step by step and a state table for every screen. No colours, fonts or drawn screens (phases 4 and 5). This page holds what the five share; each surface has its own file.

| Surface          | File                                                   |
| ---------------- | ------------------------------------------------------ |
| Customer app     | [`03-flows-customer.md`](03-flows-customer.md)         |
| Restaurant app   | [`03-flows-restaurant.md`](03-flows-restaurant.md)     |
| Owner web portal | [`03-flows-owner-portal.md`](03-flows-owner-portal.md) |
| Captain app      | [`03-flows-captain.md`](03-flows-captain.md)           |
| Admin panel      | [`03-flows-admin.md`](03-flows-admin.md)               |

## Method

- **Inputs:** every V1 spec section with its appendices, `docs/domain/`, the architecture, the open items, backlog and roadmap; the API contract (541 operations; 377 error codes read from the server, since the contract declares none); the realtime channels and every push; the screens built in the five apps with their routers; the translation files (1,727 Flutter keys, 5,508 web keys). Each surface's spec was checked against its built screens, every order state and timer against what each party sees, every error code against a screen state and every push against its landing screen.
- **Research:** delivery platforms' navigation and edge states, Baymard and NN/g, Material and Apple navigation and right-to-left guidance, low-connectivity patterns (sources below; the platform evidence of phases 1 and 2 is not repeated).
- **The owner's reference concept** (a pizza-delivery app, chosen 2026-12-02) informs how the customer app works, never its looks: see the customer file.
- **Serves** the goals, principles and hypotheses of [`00-framing.md`](00-framing.md) and [`01-research.md`](01-research.md), and the personas, journeys and fail points of [`02-definition.md`](02-definition.md).

## Tags and marks

- **Pr1–Pr8:** the principles of phase 0, in order (nothing missed; money clear before every decision; one main action per screen; glanceable in the sun with one hand; honest about the network; Azaz words, text with an icon; research before looks; every assumption a hypothesis).
- **T, C1–C8, R1–R6, K1–K5, O1–O2:** the hypotheses of phase 1. **F1–F17:** the fail points of phase 2.
- **Marks:** **spec** (§ cited), **built** (in the code, unstyled), **I** (proposed here and approved by the owner).
- **Screen IDs:** CU customer, RA restaurant, OP owner portal, CA captain, AD admin frame and operations, AM admin modules.

## State taxonomy

Every state table uses these codes; a screen lists those that apply and names its domain states.

| Code       | State                                  | Default pattern                                                                                                  |
| ---------- | -------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| L          | Loading, first                         | Nothing under 1 s; a skeleton for a page, a spinner for one card; past 10 s a progress line and a way out        |
| R          | Refreshing                             | Content stays; a small inline indicator                                                                          |
| C          | Content                                | The ideal state                                                                                                  |
| P          | Partial                                | What loaded shows; a failed section has its own retry, never a full-page error                                   |
| E0, E1, E2 | Empty: first use, no results, all done | E0 says what will appear and gives one action; E1 names the filter and offers to clear it; E2 is calm, no action |
| O          | Offline or stale                       | Cached data with «آخر تحديث…»; actions that need the network disabled with the reason                            |
| Q          | Sending                                | «جارٍ الإرسال…», the button locked, no double send; then sent or failed with a retry                             |
| X, XF      | Error, recoverable or blocking         | Plain words, whose fault, what happened to the order or money, one action                                        |
| V          | Validation                             | On submit, next to the field, input kept                                                                         |
| D-os       | Phone permission refused               | Explained where the feature would be, with the next step; no nagging                                             |
| D-role     | Role or account not allowed            | A page or line that explains; never a silent redirect or a validation error                                      |
| K          | Conflict                               | The state changed elsewhere: show the current state and the next valid action                                    |
| T          | Session ended or ending                | Warn first where the session has a limit; after sign-in, return to the page asked for                            |
| S          | Success                                | A notice for small actions; a full screen only for an order placed or cash handed over                           |

## Rules for every surface

1. **Nothing is missed (Pr1).** Every event that needs action leaves a lasting state (a banner, a card line, a badge or an event line), never a transient notice alone; sound always comes with a visible state.
2. **Rings and offers cover every screen.** The restaurant's ring prompt and the captain's offer are one layer above every screen and open sheet, input underneath kept; only a decision or the condition ending closes them, and the user returns where they were.
3. **Banners:** at most two at once in the spec's priority order, the rest behind «+n»; each with text and an icon and one action.
4. **The network (Pr5):** reads come from the cache with their age; writes that need the server are disabled offline with the reason; every command carries an idempotency key, shows «جارٍ الإرسال…» and survives an app restart; every countdown uses the server clock.
5. **Conflicts:** a 409 shows the order or value as it is now and the next valid action. Clients switch on the error code, never on the HTTP status alone (the same code comes with different statuses).
6. **Push landing:** every push opens one screen with the back stack built as if entered from the app; it lands even when the order has moved on and shows the current state.
7. **Permissions:** asked when the feature is first used, with the reason; a refusal keeps the app usable and offers the next step once.
8. **Roles and sessions:** a forbidden screen explains itself; a session end says why and returns to the asked page after sign-in.
9. **Money (Pr2):** the amount in the payer's currency, with its equivalents, before every decision that moves cash.
10. **Right to left:** layout, back arrows, steppers, progress bars and timelines mirror; map content, clocks, charts, digits and phone numbers do not; inserted names and numbers keep their own direction.

## Coverage

Each surface file maps every spec section, order state, sub-state, outcome and timer, error code and push to the flow or state that covers it.

| Surface           | Covered | Covered, with a gap | Not covered |
| ----------------- | ------- | ------------------- | ----------- |
| Customer          | 35      | 32                  | 2           |
| Restaurant        | 80      | 30                  | 2           |
| Owner portal      | 62      | 29                  | 0           |
| Captain           | 127     | 55                  | 6           |
| Admin, operations | 123     | 15                  | 0           |
| Admin, modules    | 73      | 25                  | 0           |

The gaps are mostly screens not yet built and cells the specs left undefined; the owner's decisions of 2026-12-02 settle the undefined cells, and each surface file lists what closes the rest. All ten uncovered items are pushes without a landing screen or a template, each given one by a decision.

## Findings across the surfaces

- **No app can sign in.** The shared sign-in screen was removed on 2026-11-27 from the customer, restaurant and captain apps; every signed-in flow waits for it (roadmap 1.14h). Its wireframes come first in phase 4.
- **WhatsApp codes:** Meta lists Syria as restricted for business messages; the owner tested on 2026-12-02 that codes reach a Syrian number. Sign-in stays as specified; C1 is measured by country code.
- **The API contract declares no error responses,** so the generated clients carry no typed errors (architecture §5.3, E6).
- **Commands lost on restart:** the customer and captain apps keep pending commands in memory only; the restaurant app persists them.
- **Idempotency keys** are missing on several customer and captain routes the specs say carry them (CU §15, CA §15); only the restaurant spec exempts value setters (RA §2.4).
- **Live updates:** the customer account channel is not built, and neither are the panel's red disconnect bar or the restaurant account events; these screens read on resume or poll.

## Sources

- Specs: CU, RA (with §17), CA, AP (V1) and their appendices; `docs/domain/01`–`11`; architecture §5, §6, §7, §8, §10–§14, §22.
- States and loading: [Hurff, the UI stack (2015)](https://www.scotthurff.com/posts/why-your-user-interface-is-awkward-youre-ignoring-the-ui-stack/); NN/g on [response times](https://www.nngroup.com/articles/response-times-3-important-limits/), [progress indicators](https://www.nngroup.com/articles/progress-indicators/), [skeleton screens](https://www.nngroup.com/articles/skeleton-screens/), [empty states](https://www.nngroup.com/articles/empty-state-interface-design/), [error messages](https://www.nngroup.com/articles/error-message-guidelines/), [confirmation dialogs](https://www.nngroup.com/articles/confirmation-dialog/), [icon usability](https://www.nngroup.com/articles/icon-usability/); [Carbon empty states](https://carbondesignsystem.com/patterns/empty-states-pattern/); [GOV.UK problem pages](https://design-system.service.gov.uk/patterns/problem-with-the-service-pages/).
- Network and offline: [offline-first](https://developer.android.com/topic/architecture/data-layer/offline-first), [Build for Billions: connectivity](https://developer.android.com/docs/quality-guidelines/build-for-billions/connectivity), [web.dev offline UX](https://web.dev/articles/offline-ux-design-guidelines), [Stripe idempotency](https://docs.stripe.com/api/idempotent_requests), [AWS retries with jitter](https://builder.aws.com/content/3EumjoZascWd1oZiEgL8ORlv3qE/timeouts-retries-and-backoff-with-jitter), [Uber Lite](https://www.uber.com/blog/engineering-uber-lite/).
- Notifications and permissions: [Android notification navigation](https://developer.android.com/develop/ui/views/notifications/navigation), [deep links](https://developer.android.com/guide/navigation/design/deep-link), [permission requests](https://developer.android.com/training/permissions/requesting), [full-screen intent limits](https://source.android.com/docs/core/permissions/fsi-limits), [Android 14 changes](https://developer.android.com/about/versions/14/behavior-changes-14), [alert fatigue (AHRQ PSNet)](https://psnet.ahrq.gov/primer/alert-fatigue).
- Right to left: [Material bidirectionality](https://m1.material.io/usability/bidirectionality.html), [Apple right to left](https://developer.apple.com/design/human-interface-guidelines/right-to-left), [Android languages and bidi](https://developer.android.com/training/basics/supporting-devices/languages).
- Web sessions and conflicts: [WCAG 2.2 timing adjustable](https://www.w3.org/WAI/WCAG22/Understanding/timing-adjustable.html), [HTTP 412](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status/412).
- Platform patterns per surface are cited in each surface file. Research done 2026-12-02; the notes stay outside the repository.
