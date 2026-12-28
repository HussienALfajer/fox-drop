# D.19a What the restaurant and item pages need from the server

Status: Done · Tier: T1 · Branch: `claude/happy-ptolemy-kf4gjj`
Spec: CU §9.3, §9.4, §10.3, Q25; RA §9.1, §9.3; AP §9.6.6 · Definition of done: the server's part of CU §19 items 9, 10 and 13

## Goal

The app is told an item's badge, never offers an item that cannot be made, and a phone number written with spaces no longer passes in a note.

## Plan

No migration: `merchants.items.badge` exists, the panel's menu editor already sets it, and only the customer's answer leaves it out.

1. **The badge.** `storefrontItem` answers `badge`: `new`, `most_ordered`, `spicy` or null. It is a **nullable string, not an enum**, as D.18a did for a category's drawing: a generated Dart enum refuses a value it does not know. The search and the two customer previews share the shape and get it too; showing it in the previews is not part of this slice.
2. **A required group that is short.** `MerchantsService.menus` counts an item out when a required group has **fewer available options than its minimum**, not only when it has none. The quote and the order read the same `available`, so they refuse it as `item_unavailable`.
   - The reason (`unavailableReason` in `browsing.service.ts`) counts the same way for each short group: «يتوفر غداً» when the options available now with those off only until tomorrow reach the minimum, else «غير متوفر حالياً».
3. **A phone number in a note (Q25).** Seven or more digits, in any digits of Unicode, count as one run also when only spaces, hyphens, dots, parentheses, «+» or direction marks stand between them: «0944 123 456», «+963-944-123-456». A comma, a slash or a word ends the run, so «12/1/2027» and «2 كباب و 3 لبن» pass.
   - The rule is `noPhone`, for the item's note and the order's. The app's twin, `hasPhoneNumber`, comes with the item's page (D.19b) and its tests hold the same list of examples.
4. **Contract:** `pnpm generate:api`, in a commit of its own.
5. **Docs, in the same pull request:** CU §9.3 and RA §9.3 (fewer available than the minimum), CU §2.2 Q25, §9.4 and §10.3 (the separators), CU-10 and CU-13 in the checklist, `docs/code` of `merchants`, `customers` and `ordering`.

Size (workflow §3.1): 25 to 40 minutes, no compaction; no built slice to measure it against, since D.18a was built in the cloud. Apart from the pages because it is built in the cloud at the same time as D.19b.

Files:

- Server: `merchants/merchants.service.ts`, `merchants/activation.service.ts` (added while building), `customers/browsing.service.ts`, `customers/customer-browsing.controller.ts`, `ordering/customer-quote.controller.ts`.
- Server tests: `merchants/merchants.test.ts`, `merchants/admin-restaurant-activation.test.ts`, `customers/browsing.test.ts`, `ordering/quote-route.test.ts`.

Tests written first:

- `merchants.test.ts`: a group of at least two with one option left takes its item out; with two left it does not; an optional group never does; the group shared by two items takes both out.
- `browsing.test.ts`: each badge and null; the badge in the search; the reason of a short group whose missing options are off until tomorrow, off until turned on, and one of each; the short item keeps its place in the menu.
- `quote-route.test.ts`: the short item is refused as unavailable; the list of notes, refused and accepted, on an item's note.

## Stopped at

Complete: in its pull request.

## Evidence

- Red phase: 12 new tests of the four files failed before the code, each for the missing behaviour, and 71 passed.
- `node scripts/verify.mjs --changed` in the cloud: the contract, format, scripts, Dart analysis, Dart tests and the server's 1,093 tests passed; two steps failed for reasons outside the slice, and what they left unrun then ran alone and passed. The web smoke tests did not find Chromium (Turborepo does not pass `PLAYWRIGHT_BROWSERS_PATH`): the panel's and the portal's Playwright tests passed when started directly, and lint, types, builds and unit tests passed. `session_test.dart` of `core_auth` failed on its timing on the loaded machine, as in D.18a, and stopped the other packages: `core_auth` (120), the customer app (808), the captain app (156), the restaurant app (176) and `core_platform` (18) then passed.
- Kept pages: the customer app's fixtures carry no `badge`, today's shape, and its tests pass on the new client.
- Review: `reviewer` (medium): no blocking finding; this file and the roadmap were behind, fixed; two minor, one in the backlog and one in the notes below.
- Took: about 25 minutes, no compaction.

## Before deploying

Nothing. The new field is nullable, so an app built from here reads an older server and its own kept pages, and an older app ignores it: check both once with a kept page of today's shape.

## To check on staging

Set a badge on an item in the panel and read it in `GET /v1/customer/restaurants/{id}`. Switch off options of a required group until fewer than its minimum are left: the item turns unavailable.

## Notes for the next session

- **Added to the plan:** the activation checklist (`activation.service.ts`) repeats the rule of a required group "as `menu()` reads it", so it counts a short group the same way now. Otherwise a restaurant could be activated with no item a customer can order.
- **For D.19b's twin:** hyphens and dots join digits, so a date written «12-1-2027» or «12.1.2027» is refused, while «12/1/2027» passes. This is the approved rule. The list of examples is in `quote-route.test.ts`; hyphens are every Unicode dash (`\p{Pd}`) and spaces every `\s`, line breaks included.
- The rule for the separators changes Q25, a rule of the spec's author; it is approved with this plan.
- Can run beside D.19b: no code file in common. CU §9 and the checklist are in both: the second one to merge rebases.
- Until D.19b is merged, the app lets a note with a spaced phone number through and the server refuses the quote. No app is released.
- A cart kept on a phone from before the update may hold a note that is now refused; it empties within 24 hours, and no released app exists. Nothing is built for it.
