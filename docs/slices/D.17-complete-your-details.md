# D.17 «أكمل بياناتك» in the customer app

Status: Done · Tier: T1 · Branch: `feat/complete-your-details`
Spec: CU §5.3, §13, Appendix B; U4, U20, Q2, Q26; [design method](../process/design-method.md) §4, §5; [brand](../brand/README.md) «Which drawing a screen uses», «How the fox moves»; [icons](../brand/icons.md) · Definition of done: CU §19 item 3 (CU-3 in the [checklist](../launch/dod-checklist.md)); design method §5 for each component

## Goal

A new customer gives their name, gender and, if they like, their birthday on the approved screen, by day and by night, and returns to their order or to where they were. No name is refused for its Latin letters, and no saved details are reported as lost.

## Plan

**Over the size of workflow §3.1 (39 files) by the owner's choice of 2026-12-26,** who asked for one slice. Two parts, each ending in checkpoints that are committed and pushed green with "Stopped at" current, so a fresh session can take over at any of them. The pull request stays a draft until the second part is done.

The approved drawing is `.claude/state/profile/` (owner, 2026-12-26), on the owner's machine only and ignored by Git, so this slice is built **locally**. Look at it rendered (`out/day.png`, `night.png`, `small.png`; live: `out/index.html`). Its code never enters the repository, and the folder is not deleted before this slice is merged.

### Part 1: the components and the fox

1. **The drawings, started first**, since they wait on the owner's screen:
   - `fox/details-ask.png` and `fox/details-missing.png` become `fox-scene-details-ask.svg` and `fox-scene-details-missing.svg` in `docs/brand/character/scenes/`: the green ground removed, vectorized the way the sign-in scenes were (brand README, rule 4), in a frame of 1024, paths alone, three decimals. The owner allowed Figma for this slice (2026-12-26) and asked for it **in the browser**, which should leave their mouse free. Vectorize has only been used in the desktop app so far: try the browser first, and say so before taking the mouse for the desktop app.
   - Each gets its `-eyes-shut.svg` patch, joined by a mask. Neither exists yet, not even as a picture. First try the shut eyes of an existing scene moved into place, as D.16d did with the faces; if they do not fit, an edit of the finished picture that changes the eyes alone. The owner sees both before the pull request.
   - The two boards are in the same place, so one drawing takes the place of the other without the fox leaving the stage. Measure the board again on the vectors: in the drawing it is 25.8% from the left, 62.4% from the top, 48.2% wide and 18.6% high.
2. **The fox:** the scenes `detailsAsk` and `detailsMissing`, and what the board shows:
   - the first name, with the last name under it when both are written and he is at least 130 high; «اسمك؟», paler, while there is no first name. The words come from the caller;
   - one line each, shrunk to the board; a name that would be too small to read loses its last word instead;
   - a red badge with «!» on the board's corner when the save failed on our side. It is not on the drawing; the app draws it;
   - a refusal shakes him, a change of face nods; nothing moves as each letter is typed. `offline` is the existing scene and holds no board.
3. **`core_ui`:** plain values and callbacks, texts from the caller.
   - **Text field:** a pill of `touch` height on `sunken`. Edge: `outline` thin at rest, `pick` thick when focused, `bad` thick when refused. A label above it, with a lighter «(اختياري)». Read-only while busy.
   - **Choice of one:** a pill with a circle that is always there, so the word never moves. Chosen: `pick` ground, `onPick` text. Refused: a `bad` edge. A radio button to a screen reader.
   - **Tick box:** a square of the `sm` corner, `pick` when ticked, and its text; the whole row is the target.
   - The focused field and the ticked box stay **blue, not orange** (owner, 2026-12-26).
   - **Icon:** `calendar`, by the rules of `icons.md`, with its ember. The path is in the drawing's `src/screen.js` (`CAL`).
   - **Sheet:** a sheet may take the height of its content. Today it always fills the screen, which the country list needs and the birthday does not.

### Part 2: the rules and the screen

1. **Server:** `personName` takes every Latin letter («Çiğdem», «İpek», «José»), not only A to Z, with accents typed as separate marks. «اسم المستلم» shares the rule and widens with it. No migration, no change of the contract's shape.
2. **The logic (`profile.dart`):**
   - the app's name rule is the server's, letter for letter;
   - **a successful save is a success.** Today the app reads the terms and the profile again after the save, and a failed read shows «تعذّر الحفظ». The save's own answer holds the saved profile: it becomes what the app knows, and nothing is read again to call it saved. The terms are still read before the router sees the completed profile, and a failed read of them never fails the save;
   - a failed save says which: **no answer**, **our failure**, or `invalid_birthday`, which goes under the birthday;
   - a birthday is a day, not a moment: it is shown as it was chosen whatever the phone's time zone is, and "before today" is Syria's day by the server's clock, as the server judges it.
3. **The screen (`complete_profile_screen.dart`, new):**
   - the scenery, the card that scrolls and the button that stays under it; while the keyboard is up the button hides and the fox keeps a place;
   - from checkout: the order pill, «خطوة أخيرة، ليصل طلبك باسمك» and «حفظ والعودة إلى الطلب». From elsewhere: no pill, «خطوة أخيرة ليكتمل حسابك» and «حفظ». The pill hides on a short phone and while there are errors;
   - one link, «اقرأها», opens the terms and the privacy policy, and what was typed is still there on return;
   - **no close button** (owner, 2026-12-26). The phone's back does what it does today;
   - errors appear at the first «حفظ», each under its place, then follow what is typed; the first one is scrolled into sight. Nothing typed is ever lost.
4. **The birthday's sheet (`birthday_sheet.dart`, new):** three wheels, a line that says the date or what is wrong with it, «تم» closed until the date is real and past, and «إزالة التاريخ» when there is one.
5. **«بياناتي» in «حسابي» keeps working** and stays undesigned: `profile_screen.dart` becomes that screen alone, on the same logic. It gets the wider names, the separate failures and the birthday's sheet with its removal.
6. **Shared with the sign-in:** the scenery and the order pill have a second user, so they move to `lib/src/scenery/` (design method §4), unchanged.
7. **Spec, in the same pull request:** CU §5.3 takes the approved drawing: every Latin letter; the two openings and their button; one link for both texts; no close button; the hint about who sees the gender and birthday; the birthday's wheels and its removal; each error's text; the two failures; the fox's board. Appendix B gets a «Details» row, §13 the removal of the birthday. Then CU-3 in the checklist, and `docs/code` for the app and the `customers` module.

| Text                 | Arabic                                                                                                                                          |
| -------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| No first name        | «اكتب اسمك»                                                                                                                                     |
| A refused first name | «الاسم: حروف فقط، من 2 إلى 30»                                                                                                                  |
| A refused last name  | «الكنية: حروف فقط، من 2 إلى 30»                                                                                                                 |
| No gender            | «اختر الجنس»                                                                                                                                    |
| Terms not ticked     | «وافق على الشروط لتتابع»                                                                                                                        |
| Hint                 | «الجنس وتاريخ الميلاد لا يظهران للمطعم ولا للكابتن»                                                                                             |
| No answer            | «تعذّر الاتصال بالخادم، حاول مرة أخرى»                                                                                                           |
| Our failure          | «لم تُحفظ بياناتك بسبب عطل عندنا. حاول مرة أخرى.»                                                                                                |
| Birthday's sheet     | «اختر {ما بقي}» · «لا يوجد يوم {اليوم} في {الشهر} {السنة}» · «اختر تاريخاً قبل اليوم» · «تم» · «إزالة التاريخ» · «كانون الثاني» to «كانون الأول» |

| State                         | Scene                            |
| ----------------------------- | -------------------------------- |
| Opening, typing, full, saving | `detailsAsk`                     |
| Something missing or refused  | `detailsMissing`                 |
| No answer                     | `offline`                        |
| Our failure                   | `detailsMissing`, with the badge |

### Files

Hand-written, 39; generated files, drawings, goldens and the other documents apart.

- `packages/core_ui/lib` (6): `src/text_field.dart`, `src/choice.dart`, `src/tick.dart`, `src/icons.dart`, `src/sheet.dart`, `core_ui.dart`.
- `packages/core_ui/test` (4): `text_field_test.dart`, `choice_test.dart`, `tick_test.dart`, `sheet_test.dart`. `icons_test.dart` reads every icon by itself; only its golden changes.
- `packages/core_ui/widgetbook/lib` (3): `fields.dart`, `fox.dart`, `main.dart`.
- `apps/customer/lib/src/fox` (4): `fox.dart`, `fox_scene.dart`, `fox_parts.dart`, `fox_board.dart` (new).
- `apps/customer/test` (3): `fox_test.dart`, `fox_parts_test.dart`, `fox_change_test.dart`.
- `scripts/fox-layers.mjs` (1); `docs/brand/README.md` (1).
- Server (2): `modules/customers/address-fields.ts`, `customers.test.ts`.
- `apps/customer/lib/src` (8): `profile/profile.dart`, `profile/complete_profile_screen.dart` (new), `profile/birthday_sheet.dart` (new), `profile/profile_screen.dart`, `router.dart`, `scenery/scenery.dart` and `scenery/order_pill.dart` (moved), `sign_in/sign_in_screen.dart` (its imports).
- Strings (1): `app_ar.arb`. The ones nothing uses any more leave it (`customerProfileTermsLink`, `customerProfilePrivacyLink`, `customerProfileInvalidName`).
- The designed-folders list of `scripts/raw-values.mjs` (1): `profile` and `scenery`.
- `apps/customer/test` (5): `profile_test.dart`, `complete_profile_screen_test.dart` (new), `complete_profile_layout_test.dart` (new), `birthday_sheet_test.dart` (new), `my_account_test.dart`.

### Tests written first

Locked in the red phase of each part.

- Components, by design method §5: a golden per state by day and by night; targets of 48; 130% text; long Arabic; the screen reader's role, label, value and error. The text field types, pastes and moves on with the keyboard's «التالي»; busy refuses all of it. A second tap on the chosen one changes nothing.
- Sheet: as high as its content, and still full height for the country list.
- Fox: the board shows nothing typed, a first name, both names, and only the first when he is small; 30 letters stay inside the board; the badge only on our failure; ask to missing stays on stage, `offline` changes the stage; reduced motion is still; every scene has its drawing and its shut eyes; `fox-layers.test.mjs` finds the layers current.
- **Names**, the same list on the server and in the app: Turkish, accented, separate marks, Arabic with a shadda, spaces and «-»; refused: digits of both kinds, Cyrillic, one letter, dashes alone, 31 letters.
- **Saving:** the terms or the profile cannot be read after a good save, and the customer still leaves the screen, with nothing said to have failed; no answer; a 500; `invalid_birthday`; a second tap while saving sends nothing; a retry after a lost answer saves once more and goes on.
- **CU-3:** each missing thing has its text and its fox; the birthday can be skipped, chosen and removed (`birthday: null` is sent); the terms can be read without losing what was typed.
- **Return:** from checkout back to the order, with nothing ordered; from elsewhere to that place with home under it; an app stopped before the details asks for them again; an outside `from` is refused.
- **Birthday:** 31 شباط, 29 شباط in a leap year and not, today and tomorrow by Syria's day; the same day on a phone in another time zone.
- **«بياناتي»:** opens with the saved details, saves without accepting the terms, removes the birthday, and tells the two failures apart.
- **Layout:** no overflow at 360×640 with the keyboard, with every error, and with 130% text; reduced motion.

Checkpoints: the drawings; the components; the fox and the workshop; the server and the logic; the screen and the sheet; «بياناتي»; spec and evidence.

## Stopped at

Done.

## Evidence

- `node scripts/verify.mjs --changed`, twice: on the whole branch before the review (passed, 8 min 32 s) and on the final tree (passed, 6 min 11 s).
- `/verify` on an emulator was started and not finished: the app was installed, a guest filled a cart and reached checkout, then another project took the emulator, and the second one could not give a location. The owner stopped it to try the whole sign-in on their own phone.
- On the owner's phone (a Samsung), against the local server, on 2026-12-26: the whole sign-in, from the number to the saved details. The owner found everything right and accepted it. Not tried there: a save that fails without a connection, which the tests cover.
- Rendered with the brand typeface, outside the repository: the nine states, by day and by night, at 390×844 and 360×640; the order pill; 130% text with a long name; a refused birthday; the sheet with «إزالة التاريخ».
- `critic` on those renders and on the two vectors beside their pictures: no blocking finding. Fixed: typed names stood 4 further in than the date, and errors stood too near the next field. Left as approved: on a phone 640 high the first refusal does not show that the terms are missing too; the second one scrolls to them.
- `reviewer` at medium, two rounds: no blocking finding. Fixed: a refused birthday's error went away when another field changed; room above the terms' error when its label takes two lines.
- Two locked tests were corrected with the owner's yes: `profile_test.dart` prepares the binding, `complete_profile_screen_test.dart` uses the tests' usual wide phone.

## Before deploying

The server before the app: an older server refuses the names the new app accepts. New staging APKs of the customer app.

## To check on staging

Accepted by the owner on their phone on 2026-12-26, against the local server. Still to try there: airplane mode at «حفظ».

## Notes for the next session

- A new account has no way to leave this screen but closing the app: the router keeps it until the details are saved. The owner approved the screen without a close button.
- If the terms cannot be read just after the save, the app may show them once more later, and accepting them again is harmless. That is `TermsCheck`'s own retry; it is left as it is.
- Out of scope: the design of «بياناتي», of the terms' screen, and of «حسابي».
- The board's text needs the brand typeface, which a pull request's tests do not have: test the fit with the test font, and look at the real one in the workshop.
- `offline` keeps its own rule: it means no answer from the server, never our failure (owner, 2026-12-25).
