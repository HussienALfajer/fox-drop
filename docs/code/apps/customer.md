# apps/customer

> Moved here from `apps/customer/CLAUDE.md` on 2026-11-20. In these notes, a folder's `CLAUDE.md` (or "its `CLAUDE.md`") means that folder's file under `docs/code/` when there is one, otherwise the folder's own `CLAUDE.md`; the folder's own `CLAUDE.md` now holds only the rules for working there.

The customer app «تطبيق الزبون» (Android, iOS), a Flutter app in the Dart pub workspace (architecture §11, §13).
`apps/captain` (Android, iOS) and `apps/merchant` (Android, Windows) follow the same rules.

## The sign-in (`sign_in/`, slice D.16c)

- **What it is:** `/sign-in?from=…&restaurant=…` (`signInFrom`), pushed over the place that asked, or put in its place by a redirect. CU §5.2 says what each state shows. Everything it knows comes from `customerAuth.signIn` (`core_auth`); the screen holds only what is on the glass: the two texts, the clocks, what was refused.
- **The hold (`hold.dart`):** once the code is right the session is signed in, but the router leaves the customer on the screen while `SignInHold.on`, so the verified step is seen. It covers every redirect, the place under the screen included; a required update or maintenance still wins. The terms' prompt waits too (`_promptWaits`).
- **Leaving:** to `from`. The page it was pushed over is popped back to when it is that very path, so a cart, a scroll or a form is as it was. A new account goes by `go`, through the redirect to «أكمل بياناتك», which leaves no place under it; so its end puts home under `from` (`returnTo`). A profile not read yet pops like a completed one, and once it is read as not completed the redirect takes the place shown, not the lowest one, as `from` (`_shownPlace`).
- **The first screen is always home:** `routerProvider` ignores the route the platform names, and the manifest turns Flutter's deep links off, because another app on the phone could open the sign-in with its own words in the title. A link that should open the app one day needs a list of the places it may name.
- **The number shown is the number asked for:** a whole number is tidied to its national digits (at once for a paste, after 600 ms for typing), and a number that belongs to another country only until its next digit stays in the picked one (`_typeNumber`).
- **A guest's heart** is not saved by itself after the sign-in: they tap it again, and the title named the restaurant.
- **The drawing (`scenery/scenery.dart`, shared with the details since slice D.17):** the fox takes the height the card and the keyboard leave, beside the close button when that is more than under it, never under the pill; the town, the sun and the stars are painted once per size.
- **The default country (`default_country.dart`):** the selected point's city's, from `GET platform`, given to `customerAuth.defaultCountry` in `main.dart` and `TestApp`.

## The details (`profile/`, slice D.17)

- **What it is:** `/complete-profile?from=…` (`complete_profile_screen.dart`), «أكمل بياناتك» of CU §5.3; `profile_screen.dart` is «بياناتي» alone, undesigned, on the same logic (`profile.dart`).
- **A good save is a success:** its answer holds the saved profile and becomes what the app knows (`ProfileNotifier.saved`); nothing is read again to call it saved. The terms are read between the two, so the router does not ask for them again, and a failed read of them changes nothing. Before this slice such a read showed «تعذّر الحفظ» over details that were saved.
- **A failed save** is `ProfileFailure.noAnswer` only when no answer came at all; a proxy's 502 is `ours`, as in the sign-in's fox: `offline` never stands for our own fault. `invalid_birthday` is told under the birthday and stays until the birthday changes.
- **The birthday is a `Date`, never a moment:** `formatDate` moves a moment to the city's clock, so the day is given to it as midnight in UTC, which is the same day there. «Today» is Syria's, by the server's clock (`syriaToday`), as the server judges it.
- **The wheels (`birthday_sheet.dart`):** each opens on its title, which is a place of its own. The years' title stands between 2001 and 2000, so most customers turn little. `ListWheelScrollView` takes no taps on its lines and says nothing to a screen reader, so `_Wheel` does both.
- **The card:** the form scrolls and the button stays under it; the fox keeps the least height of `_Least`. While the keyboard is up the button hides: the keyboard's «تم» brings it back.
- **No way out:** a new account leaves this screen only by saving or by closing the app (owner, 2026-12-26).

## The theme and the icon (slice D.16c)

- `app.dart` gives the whole app `foxTheme` by day and by night, as the phone is set (Q26). The screens not drawn yet take its colours and typeface, and nothing else.
- **The icon:** Android's adaptive icon and iOS's icon set, both from `docs/brand/app-icon/`. `drawable/ic_launcher_fox.xml` is the foreground and the one-colour (`monochrome`) layer; its neck is drawn on below the source's frame, which only the bottom of a moving icon shows. iOS has the colour icon and the tinted one (white on black, which the system colours). `ic_notification.xml` is the same fox for a push: the launcher icon is opaque now and would be a blot in the status bar.

## The fox (`fox/`, slice D.16b)

- **What it is:** `Fox(scene, typed, of, refusals)`, the fox of the sign-in, the details and the home. `FoxScene` has one drawing per thing the customer is living through; the screen chooses it. The rules he follows are the brand's (`docs/brand/README.md`, «How the fox moves»).
- **His files:** `node scripts/fox-layers.mjs` cuts each drawing of `docs/brand/character/scenes/` into layers in `assets/fox/`; its test fails when they are stale. Never edit them. `fox_parts.dart` draws what follows the digits (the dots on his phone, the places of a short number, the dots of the message, the stars) in the drawings' frame of 1024.
- **Compiled at build time:** `vector_graphics_compiler` is an asset transformer in the pubspec, so the phone reads no XML. Its overdraw optimizer is off (slice D.18b): it dropped thin shapes and opened grey hairlines, and the files are smaller without it. The files keep their `.svg` names and hold compiled bytes.
- **Drawn once:** he is laid out at one fixed size and only transformed to the size he is given, because `vector_graphics` keeps a picture per layout size and each costs about 230 shapes.
- **His board (`fox_board.dart`, slice D.17):** the details' two scenes hold an empty board in one place (`foxBoardPlace`, measured on the vectors; measure it again when a drawing changes). The words come from the caller; the last name shows only from a fox 130 high. The badge of our own failure is drawn by the app, not on the drawing.
- **Changing scene:** where he stands alike in two drawings one takes the place of the other; else the old one sinks and the new one rises, outside his square, so the screen covers or clips what is under his ground. The drawings he can change to in place stay read, so he never leaves an empty stage. Three clocks move him, for taking the stage, for what he does in place and for what he holds, which moves once when the scene comes: something that happens while he rises neither brings him up at once nor brings back the one who left.
- **At rest** nothing asks for a frame. He blinks, in the scenes that have a drawing with shut eyes (`blinks`), by a timer, stopped while his screen or the app is hidden, and stands still under reduced motion.
- **The running order (`order_fox.dart`, `order_motion.dart`, slice D.18b):** `OrderFox(stage)` goes on doing what the stage is; `OrderHead(stage)` is his head for the thin bar. `fox-layers.mjs` cuts each stage by whole shapes; only the outline that runs under two parts is cut along a line, its two sides lapping over each other further than he leans, except the sparks of `ready`, which come apart from him, each side with its own edge. The layer `edge` is that outline whole, shown only when he stands still, so the parts are the drawing again (a test compares them); `fill` closes a hole of it only while he moves. The loops are the approved drawing's, as lists of moments (`OrderBeat`), with the wheels' turn made two bounces long (1.12 s, not 1.1) so the ride is one loop. The speed lines have no edge while he rides, and are ivory at night. The sparks of `ready` lie under him, so they never cover his glove as they draw in. His loop and the road's run on `EndlessLoop` (`loop.dart`), at 60 pictures a second also on a 120 Hz screen, and only in sight (`InSight`). The foxes and the foods are kept as pictures of the size shown (`DrawnAt`).- **He stops** when none of him is in sight (he listens to every scrollable he is in), under another screen (`TickerMode`), in the background, and with reduced motion, where he stands as he is drawn. A change that brings him back into sight without any scrolling is seen at the next scroll or rebuild.
- **From one stage to the next** he leaves to the left while the next comes from the right, each still doing what he does; a change in the middle of another starts from where everyone is.

## The foods (`food/food_art.dart`, slice D.18b)

- **`FoodArt(code, plays, picture)`** draws a category by the server's `drawing` code and makes its movement once each time `plays` grows; a press in the middle of it changes nothing. A code the app does not know, or none, shows the caller's `picture`, which takes one small hop. `FoodMix(plays)` is «الكل».
- **From the drawing:** the movements are the approved ones. Two things were settled here: the sparks grow in their place (in the prototype they slid to the corner, by the way a browser reads their transform), and the four of the mix follow each other at 50 ms, so that all of it ends within the second the brand allows.

## The tabs and the place (`home/`, slice D.18c)

- **The tabs (`router.dart`, `home/shell.dart`):** a `StatefulShellRoute` of `/`, `/search`, `/orders` and `/account`, whose bar is `FoxNavBar`. What opens over a tab is on the root navigator, so it covers the bar; `/restaurants/:id`, `/codes` and `/orders/:id` are children of `/`, so a push or a banner that opens one has home under it. A hidden tab's providers are paused, not closed.
- **`returnTo` goes to a tab, and pushes anything else.** While the app is blocked an order may still be open over the tabs: when it closes and uncovers one, the router goes home itself, because a pop runs no redirect.
- **What home shows** is `homeShowsProvider` (`home/place.dart`): waiting for the kept place, the restaurants, or an `Ask`. `AskView` draws every `Ask` with one card, and the place's name from `placeName`. An answer with an error is `Ask.noHome` also when a kept list was read before it; only no answer keeps the list. While it is asked for again the question stays, though `browse` gives the kept list first (`HomeShowsNotifier` remembers what it showed). The map does not wait for the phone's position: a pin confirmed on it is the place, also when the restaurants opened under it meanwhile; the pill's mark then fills until the pin is checked. The card in the scenery (`SceneryCard`) is the sign-in's too.
- **The last place (`location/last_place.dart`):** written only when the server says a place is served, one write after another. The address and its name carry the account they belong to and are forgotten with it. The kept place is a served one for every screen before the zone check answers, checkout included: what protects an order is the quote and the placing, which check the zone and the restaurant's coverage on the server.
- **The point follows its address** (`followAddress`, `forgetAddress`): whoever reads `savedAddressesProvider`, the controller hears it (a `weak` listener, so it reads nothing itself), and an address edited or deleted on another phone moves or leaves the place shown and the one kept. Until some screen reads the list (the panel, checkout, «عناويني») the old name stays.
- **The choice that arrives late is dropped:** every request for a place takes a number, and only the last one may answer. A choice that fails inside the panel is told there, and the place before it stays; closing the panel or going to the sign-in calls the choice off (`callOff`). The panel's route closes itself alone and once (`_PanelRoute._close`).
- **After a sign-in that began on a question,** the panel opens by itself once the addresses are read, unless the customer has gone elsewhere. It waits for the route to be shown, not for `push` to answer: a refresh of the router drops that future.
- **The phone's settings (`PhoneSetting`):** the app asks again once when it is resumed, and only after it opened them.
- **The panel (`place_panel.dart`)** grows from what was pressed and returns to it; with reduced motion it opens and closes at once.
- **The tabs' contents,** «البحث», «طلباتي» and «حسابي», are not drawn yet; only the two invitations, the empty orders and the search without a place are.

## The home's restaurants (`home/`, `browsing/`, slice D.18d)

- **One page over a scene.** `HomeSections` is one `CustomScrollView` over `StageSky`. `HomeStage` (`home/stage.dart`) holds where the scene stands: lowered by the message, pulled by a finger, gone up as far as the page is scrolled; the place's pill, the sky and the header read it. The place's pill is over the page, so it is not in it. A layout that corrects the scroll does not tell the controller's listeners: the page's `ScrollMetricsNotification` does (`HomeStage.settle`), else the scene stays away from a page that got too short.
- **The home of the place that shows is `homeHereProvider`,** never `homeProvider`: a provider that reads again keeps its last value, also when the new read fails, and after a change of the place that is another place's restaurants. Only a new read (`ref.invalidate`) goes to `homeProvider`.
- **A refresh** is `homeRefreshProvider` (`browsing/refresh.dart`): the home, the categories, the notifications, the account, the hours and the emergency stop together. It ends with the live read (`HomeView.pending` is the kept one), and `last` says how: only `fresh` is announced, `failed` shows by itself (`Ask.noHome`, in the list's place), `offline` is the message's.
- **The message (`home/notices.dart`):** `homeNoticeProvider` gives the strongest that holds, in CU §6.2's order, and the fox over it. A new message is a type of `HomeNotice`, a place in that order and a strip.
- **The hours (`HoursCheck`, `platform.dart`):** read again a second after the opening, and every 5 minutes while open, since the server does not say when it closes.
- **The fox of the hour (`foxOfTheHour`):** morning from 5, noon from 11, evening from 16, night from 19, by the city's clock.
- **A category filters in place:** `chosenCategoryProvider` and `homeFiltersProvider` over the answer already read (`HomeView.list`). `SliverTrade` fades the old part out before the new one comes; the row is the same widget (one `GlobalKey`) in the page and pinned. `Glide` moves the page and the row, not `animateTo`, under which a second quick press is lost. The room under a short list is inside the trade, so the page keeps its length until the old part has gone. While the categories are read, `CategoryRowSkeleton` holds the row's height.
- **Opening from what was pressed (`home/opening.dart`):** wrap it in `OpenFrom` and give its route `openedPage`. The route keeps what was pressed: the router builds the page anew without `extra` at every change of the session. What was pressed hides only while its page stands, whatever took the page away, and is back in the frame in which the page's way back ends: the route is disposed later. What is in a card learns that the page over it went from `BackInFront` (`home/covered.dart`), never from `TickerMode` in its own `context`, which builds every card of the home in the frame the page moves first. A page that gets smaller on its way back is a still picture from its second frame (`LeavesStill`, around what of it does not move): its letters are drawn anew at every size otherwise.
- **What fades is never the page itself** (`docs/performance/customer-app.md`): the opening and the place's panel paint the ground's colour over what is under it, and what was pressed and the scenery card's sides are still pictures (`StillFade`, with `floats` for what may have a shadow). `Covered` holds the phone's measures for the shell and the home while another screen is over them, so that screen's keyboard does not build them; they get the present ones when they are seen again. `SliverTrade` paints the ground over the list it changes. `textSize` (`home/text_size.dart`) keeps the sizes of texts, and drops them when a font loads.
- **The bell** counts the notifications newer than the last look, kept on the phone for each account (`notificationsSeenProvider`); a push that arrives while the app is open is counted at once.
- **A height counted from the text** goes through `lineHeight` (`home/parts.dart`): the size alone is scaled, then multiplied, since Android makes a larger number grow less. `home_full_layout_test.dart` has Android's own table for 130%; the linear scale of the tests hides such a fault.
- **Without a picture** a restaurant shows its first category's food on that category's ground, else the mark (`_Stand`). A banner shows its title.
- **`RestaurantTile` and `HeartButton`** are the undesigned ones, left for the search, the favourites, a banner's list and the restaurant's page. The designed are `RestaurantCardView`, `RestaurantRow` and `FoxHeart`.

## The running order, the cart and ordering again (`home/`, `orders/`, slice D.18e)

- **The running orders (`order_live.dart`, CU §6.1):** `runningOrdersProvider` holds them, the newest first: the list (`activeOrdersProvider`) says which run, and each one's `orderFeedProvider` keeps it current. The newest version wins, whichever answered last.
  `HomeShell` calls `follow` while the home or the search is on the screen and `letGo` under another screen, on another tab and in the background, so nothing is asked and no channel is held there. After any time away the list is read again.
- **The card (`order_card.dart`):** `OrderWords` is what the home says of an order, for the card, the bar, the list and a screen reader; its title is `titleTexts`, as on the order's screen. `OrderCard.heightOf` is the same for every state, so a change moves nothing under it.
- **`HomeDock` (`dock.dart`)** stands over the tabs: the thin bar and the cart button, on one line. The home says through `orderCardsSeenProvider` whether its cards are in sight, and the bar shows only when they are not. The page fades out behind them, so while either stands there the whole line keeps presses from it. The dock also ends a cart whose 24 hours are over.
  Beside the cart, what does not fit leaves the bar in this order: the time, the head, the restaurant. A time after a name is isolated (`_timed`), as a Latin name would else take its digits to the other side.
  `RollingDigits` gives each digit a place of one width, so a changing amount moves nothing beside it.
- **`SteadySliver` (`steady.dart`)** is a part of the home that comes, goes or grows by itself. In sight it moves softly; once it is scrolled past, it corrects the scroll, so what is in sight stays. What leaves is seen until its place is closed (`SoftSize`), never an empty hole. The orders, the banners' two places and the past orders are in one each.
- **«اطلب مرة أخرى» (`again_rail.dart`):** `againOrdersProvider` reads the first page of the history, and again when a running order ends; `againHere` keeps the newest of each restaurant that is on the home.
  `homeAgainProvider` runs `OrderAgain.run` behind the list, one at a time. It gives the cart the customer agreed to replace: when another one is there by then, nothing is replaced. «في السلة» holds while the order's lines are in the cart.
- **Tests:** a running order's fox never rests, so `pumpAndSettle` waits for ever: use `homeApp`, `settle`, `runs` and `answers` of `test/fixtures.dart`. `FakeServer.on('POST /path', …)` answers one method of a path that is both read and written.

## The item's page (`item/`, `cart/item_choice.dart`, slice D.19b)

- **What it is:** `/restaurants/<id>/items/<itemId>` (CU §9.4, U35), over the menu the restaurant's page read, so it asks the server for nothing of its own. With `?line=<CartLine.key>` it changes that line of the cart, found by its key: a line that left meanwhile is added again.
- **The choice (`ItemChoice`)** holds what is picked and counts the price, in minor units. `on` moves it to an item read anew and releases what can no longer be chosen; `whole` says nothing required is missing; `isFrom` that the price is still the least it can be. No sum over two currencies, as on the server.
- **A new read:** the page keeps the last read that had the item (`_page`). When the menu loses it, or it cannot be ordered, the page stays for reading with the reason in the footer: `itemBlock`, then `restaurantBlock`.
- **The way in (`item_route.dart`):** `ItemFrom` around a row gives its `open` and holds its photo; `ItemRoute` flies the photo over the page and back. The ground's colour fades, never the page. Without a photo, after a scroll, with the row out of sight, from the cart or with reduced motion it only fades. The page leaves its own photo's place empty while `flying`.
- **The footer** does not count the line as it is added (`_adding`), or its maximum would flash as the page leaves. A label too long for one line loses its dash, then stands on two (`FoxButton.shown`); a screen reader hears the whole one. How many are asked for (`_asked`) is kept apart from how many are shown: an equal line of the cart may leave less room only while a note is typed.
- **The note over the keyboard:** `FoxTextArea.roomBelow` keeps the field's foot and its count in sight, and `_showRefusal` the reason, at every letter: the field's own way to its cursor stops the one before.
- **A cart the phone cannot keep:** `CartController._save` takes the change back and throws; the page says «تعذّر الحفظ، حاول مجدداً» in its footer.
- **`PhotoShade`** is the ground behind the phone's bar, over any photo.
- **The question of a new cart (`cart/new_cart_question.dart`)** is one for this page and the home's «أعد الطلب».
- **Tests:** `itemApp` of `test/fixtures.dart` opens the page from its row, `bringIn` brings a part to the middle, clear of the bar and the footer. `AndroidTextCurve` is Android's large text.

## The restaurant's page (`browsing/restaurant_screen.dart`, `restaurant/`, slice D.19c)

- **What it is:** one `CustomScrollView`: the header, the categories held under the bar (`SliverHeld`), a list for each category, and `MenuTail`, which leaves room for the last category to reach the top.
- **Where a category is (`MenuPlaces`)** is known only once every row over it has its height, so all rows are laid out, a few in each frame after the page has opened (`MenuPage`). A press on a category lays out the rest at once. Photos are asked for only within a screen of what is shown (`look`). Nothing in the scroll listener asks where a box is: it runs before the page is laid out at its new place, so a box answers for the frame before (`_laidOut` keeps the name's place).
- **A new read of the menu** keeps the place and the photo of each category and item that stays (`MenuPlaces(was:)`), and an equal menu builds no row.
- **The categories follow the page** but while `Glide` takes it to the one pressed; a finger on the page ends that way.
- **The keyboard** builds nothing of the page (`_Room`): it covers the foot, and only the search's results read its height. The cart stays under it.
- **The search (`menu_search.dart`)** is over the page, not a route: the page keeps its place under it, and is hidden and silent once covered. Its rule is the server's (`search/search_text.dart`, the same examples as `search-text.ts`).
- **Before and instead of the page:** `Browsed.point` says which place a read was for, so that another place's fee and time never stand under a new one. A 404 is «غير متاح» even over a kept page; every other failure is «تعذّر تحميل».
- **The cart button and the fade under it** are shared with the home (`cart/cart_button.dart`); `PageBar` with the item's page.
- **Tests:** a row out of the screen is found with `itemRow(id, anywhere: true)`.

## The cart on the restaurant's page (`restaurant/`, `cart/`, `home/opening.dart`, slice D.19d)

- **«+» on a row (`row_counter.dart`, CU §9.3, U40):** `RowCounter` watches only its own item in the cart, and `MenuOrders` hands it the restaurant and why nothing can be ordered, so a change of the cart builds no row. It lies beside the row's press, not in it. `CartController.add` and `takeOne` read the cart again once it is their turn, so quick presses all count. `_keep` shows a change at once and stores the changes in their order; what the phone cannot keep goes back to the last cart it holds (`cart_store_test.dart`). `putInCart` (`cart/new_cart_question.dart`) is the one way into the cart, with the question, for a row and the item's page.
- **What is left (`goal.dart`):** `goalOf` is pure, in minor units, and null when it cannot be told: another restaurant's cart, or two currencies. `Goal.face` picks the fox's face; past 75% of free delivery he winks.
- **The bar (`cart_dock.dart`):** `CartDock` shows the cart, `Goal` over it, or the reason nothing can be ordered once `away` says that the page's own message is out of sight. It writes the height it takes of the page into `height`, which the menu's tail and the search leave free. The bar begins at once at the share of another goal, since the two are not of one length, and moves otherwise.
- **`FoxHead` (`fox/fox_head.dart`)** is a still head by `FoxFace`, used here and by the order's thin bar.
- **The ember (`ember.dart`):** `embersProvider` sends it from a place on the screen to the `EmberEnd` in front, over every page, and the number answers. The first item brings the bar up with it, so the end is where the number will stand, not where it is.
- **The logo's way (`home/opening.dart`):** `TravelsFrom` in a card's or a row's `OpenFrom`, `TravelsTo` in the page's head and in its bones. While `_OpenedRoute._flying`, both places are empty and a copy goes over the page. The way back is only between two places in sight, with the page's own clear of its top bar; with reduced motion there is none.

## Checkout's address and note (`checkout/`, slice D.22b)

What is under the note is the next section, and how it all moves the one after that.

- **The card (`address_card.dart`):** one button over the whole address, the panel of places opens out of it (`PlacePanelOrigin` with its `radius`, `checkout: true`, `onChosen`). The estimate is on its map, not among the amounts, and is left out where the restaurant does not deliver. `isLoose` alone says that a position must be set on the map first. In a large text «تغيير» stands under the place.
- **The map (`location/still_map.dart`):** `PlaceMap` draws the pin, the ring, the phone's dot and the credit over `stillMapProvider`'s picture, on places a `MapFrame` gives; tests read `TestApp.stillMap.frames`. The style is the app's own by day or by night (`mapLookOf`, D.23a), here and on the pin's map.
- **The form (`address_form.dart`):** what was typed, and which optional parts are open (`CheckoutForm.parts`), live in `checkoutFormProvider`, so they outlive the page and the sign-in. The recipient is checked and sent only while the part is open; «إزالة» clears both fields. «عناويني» has no parts: a number there still asks for a name.
- **The number:** a Syrian or a Turkish mobile (`contactCountries`); its country sheet is two rows, with no search. A pasted number is tidied at once, a typed one when it is left.
- **The note (`note_part.dart`):** ready ones are kept by code, sent by their label in Content's order, joined with the written one by «، » (`orderNote`). What may be typed is what they leave (`noteRoom`); one that no longer fits is said and stops the order, nothing is cut. `_opposites` holds the pair of the cutlery by code.
- **What is refused (`_wrong` in the screen):** only what was refused on the press, or a phone number in a note that was left; each goes as soon as it is mended.
- **The order of the checks** (owner, 2026-12-30): a loose position, the address and the note, the sign-in, «أكمل بياناتك», the far pin, the notifications.
- **The icon of a place** is `addressGlyph(nameOf(address))`, everywhere.
- **`place-add`** pushes `/account/addresses/new`, which answers an `AddedAddress` when it is saved.

## Checkout's money, its reasons and the sending (`checkout/`, slice D.22c)

- **What stops the order (`checkout_tells.dart`):** `checkoutTells` is pure: from the cart, the quote, the place and the sending it gives the reasons in their order, and the button's word and `CheckoutAct`. One reason is on the button; several are one card that counts them (`checkout_card.dart`), each with its small button. `CheckoutReason.closed` marks what stops the whole order: no time of arrival is said then. A problem the app does not know has a general text and «إعادة المحاولة», never silence.
- **The code (`coupon.dart`, `codes_sheet.dart`):** a typed one is asked about by `codeCheckProvider`, a quote of its own, before it touches the cart; only an accepted one goes in, in capitals with its spaces gone.
- **«سأدفع بـ» (`pay_part.dart`, `pay_with.dart`):** the rows are the quote's equivalents, so a choice asks for no new quote, and `payIn` is not sent with one. `payNotes` holds the notes of each currency. The amount is in `CheckoutForm.have` only, and is let go when it no longer covers what is due.
- **Sending (`place_order.dart`):** `SentOrder` is written on the phone before the command goes: the body, its key, and the cart, quote, place and form the page then shows. `PlaceLost` is an order without an answer: nothing on the page can be changed, and «إعادة المحاولة» sends that very body with that very key, whatever changed since. Only an answer to it settles it. It belongs to its account: another one on the phone neither sees nor sends it. After `sentLifetime` (the server's 24 hours less a minute, on the server's clock) it is let go with its cart, never sent. Once placed, the cart is emptied before the key is let go, also when the account has signed out meanwhile: the other way round left a full cart with nothing that says it was sent. A quote, place or form that a newer version cannot read is taken from the page (`SentOrder.decode(shown:)`), so the command still goes; the cart never is, since it is what is emptied.
- **What was confirmed is what goes:** the profile, the far pin and the bell take time after the press, so `_isStill` compares the cart, the place and the quote's version again right before `place`; if one changed, nothing is sent and the customer confirms what the page shows.
- **`CheckoutForm` empties when a signed-in account leaves,** and stays when a guest signs in. The page's fields hold a copy of it and move with their `GlobalKey`, so the account is in the key of each.
- **Whatever `_confirm` waits for must end:** `_busy` holds the button meanwhile. The sign-in is pushed and not waited for, since it goes back by `go` and its push never answers.
- **`badNoteOn(over:)`** lifts the note of a failure over the foot, or it lies on the button that is pressed again. The cart's does not have it yet.
- **The feet share `FootFrame`** (`cart/cart_foot.dart`); what stands over the button changes with `away`.
- **«طلباتي» is a tab:** `go`, never `push`: a second shell over the first has the same keys.

## Checkout's movements, and the order that is sent (slice D.22d)

- **It opens out of the cart's foot.** `FootFrame` gives both feet one place and one shape; the page's frame opens from there and the page itself stands still (rule 7 of the folder's `CLAUDE.md`). With no cart under it (after the sign-in) it opens as any page. `OpenedPage` and `PageEntrance` (`home/opening.dart`) are how a page asks for an entrance of its own.
- **Parts open through `Folds`** (`cart/cart_moves.dart`), what they hold as wide as the place. A part shut within a frame or two of its opening closes too. The amounts roll as one with `WaitedAmount`: `rolling(text)` in `test/support.dart` finds them.
- **The form waits for the saved addresses:** a place that is not among them shows its form once they are read or could not be, else it opened and closed again on each visit. Confirming before that opens the form instead of sending: what was written for another place is never sent unseen.
- **`_glide`** brings the first wrong field or the card in sight, then what is wrong shakes once.
- **A sent order (`orders/order_sent.dart`):** `openSent` puts the order's page in the place of the cart and checkout, so one back leaves both. `JustSent` carries what the head says before the order is read, and the foot the receipt leaves; it is not kept, so after a restart the head comes from the order. `_SentRoute` lasts 900 ms. The head stands while the order is `placed`, or until the receipt has landed when the restaurant answers sooner. Under it the screen is the unstyled one.
- **Its measuring:** the flow `sent` answers the order by itself (`takes`) and empties the phone's cart.

## The cart (`cart/`, `checkout/quote.dart`, slice D.20b)

- **What it says (`cart_tells.dart`):** `tellsOf` is pure: from the cart, its amounts, the last answer and the place it gives the fox's card, the button's word and its `CartAct`, the first that holds in the order of CU §10.1. `blockOf` alone says why nothing can be ordered; the item's page asks it too for a line it opens, so nothing is added from there (CU-9).
- **What it costs (`cart_sum.dart`):** `sumOf` gives the server's amounts while they are of these very lines, and counts by itself from the last answer's fee and limits until the next one. When that answer had a rounding, the total waits. `troublesOf` names the lines that wait by `CartLine.key`, through the cart that was asked for.
- **Its quote:** `cartQuoteProvider`, not checkout's `quoteProvider`: without the code (its total is the one before the discount) and without «سأدفع بـ», asked again when the lines or the place change, once for presses that come within 280 ms. `CartQuote` holds the cart each answer is of. It is asked again whenever the cart is uncovered (back from checkout, a menu or an item). Whatever leads to the cart goes through `uncoverCart` first: a second cart over the first kept its old answer. An answer is used only while it is of this restaurant and this place (`CartQuote.isOf`), and so is the menu: after a change of the place the cart counts again, and never shows the last place's fee.
- **Its own page in place of the lines (`cart_bare.dart`):** empty, expired, and a 404 of the quote: the restaurant is not seen any more. A test that opens the cart answers `/v1/customer/quote`, or it is that last page (`itemApp` and `browsingApp` answer a failure).
- **Removing:** `_lost` in the screen holds the cart before it; `CartController.giveBack` puts the line back or joins it. A failed write takes the change back and leaves no «تراجع». A «تراجع» that could not be kept stays. The 24 hours of an emptied cart count from the removal.
- **The foot (`cart_foot.dart`):** `CartFoot.room` lays out the foot with the card over it, unseen, at the page's end, so the last amount is never covered when the card comes down there.
- **A line's page without a menu** (no place, or one that is not served) says why with `insteadAt`, as the restaurant's page does, and not that the item is gone.
- **`CartExpiry`** ends the cart while the home's dock or the cart shows it, also after the background.

### The cart's movements (slice D.20c)

- **Opening from the restaurant's bar:** the whole card of `CartDock` is in `OpenFrom(stands: true)`: the page stands in its place and only its frame opens, since its foot lies where the bar was. Its head goes to the page's card (`TravelsFrom(radius: null)`, never cut); when the page has no `TravelsTo` for it, or it is scrolled away, it does not fly. `CartButton` alone, on the home, is `OpenFrom(wide: true)`: the page is at its own size from the start and only its frame opens (the owner, 2026-12-30). Beside a running order it is narrow, and the page grows as out of a card, or its sides would be cut; so does the page out of «في السلة».
- **A copy of what was pressed** lies over the page on its way, so a `GlobalKey` in it goes through `KeyedOnce`, or it is twice in the tree. As the page leaves, the copy and its place are taken again (`_aim`), and once more after the first frame: what was under the page was not laid out.
- **`CartDock` listens to the cart through the container,** not `ref.watch`: Riverpod stops what a covered widget watches, and the page would go back into the bar as it was. What changes while it is covered is there at once.
- **The button as the bar (`_OnItsWay` in `cart_foot.dart`):** until the page is 40% open (or there, while the total is still counted), and all the way back, the cart's button says what the bar says: «السلة», or whose cart it is when it was opened from another restaurant's page, all the pieces, the items' value. One content goes before the next comes, so that two words are never read as one, and on the way back the line over the button folds away for the bar's own.
- **`cart_moves.dart`:** `Folds` goes to the height of what it holds, and to nothing over what it held last; `Hop` answers one change with one small hop; `Shakes`; `RollingAmount`.
- **The list (`_settle` in `cart_screen.dart`):** each line has a `_Place` that outlives it, so a line, «تراجع» in its stead and the closing after it are one widget. A line changed by «تعديل» has another key and keeps its place.
- **«راجع» and «تعديل السلة» (`_lead`)** glide, then what they led to shakes once; not when a finger took the page meanwhile. With reduced motion the page jumps and nothing shakes.
- **In tests** an amount that rolls is not one text: ask for its semantics label.

## The opening scene (`opening_ride/`, slice D.21)

- **`RideLayer`** is in the `builder` of `MaterialApp.router`, around the app: the sky and the town are painted under it, the rider and the logo over it, and the app between them is moved down and comes up as one piece. Nothing of the home is copied, and it is built and reads from the first frame.
- **`ride.dart`** holds the times and curves as pure functions (`Ride`, `rideFrame`): one clock, no widget. It is one scene, the same on every opening: the ride (`Ride.stop`) was made longer than the drawing's, at the same speed, so that the whole takes 3 s (owner, 2026-12-29).
- **The home gives and leaves** through `ride_spots.dart`: `RideSpot` marks a place that is measured from the real widget, never a fixed number; `UnderRide` is a ground that is clear while the scene is under the home. Without a scene each is its child as it is, so a screen's own test needs nothing.
- **The first screen is built under the still logo**, for at most 0.45 s once the phone has said what started the app (at most 1 s): its slow frames would cut the start of the ride. A touch waits for neither.
- **The first screen is looked at until the logo has landed:** when another one comes during the arrival (new terms, maintenance, a place no longer served), the scene fades from over it with its picture as it was, but for the pill, which goes at once.
- **The pill is a picture while the page rises** (`toImageSync`, once): each navigator cuts its page off at its top edge, and the pill opens above that edge.
- **The town keeps the home's phase:** its scroll slows into the place where the home draws the same town, so nothing jumps when the home takes over. When he had to ride on longer, one town fades into the other early in the arrival.
- **`initialTapProvider`** (`notifications/push.dart`) is read by the scene and by the push both: the phone says only once which notification started the app.
- **The tests** play no scene unless `TestApp(ride: true)`.
- **The launch screen:** the logo is drawn at the size of the scene's first frame on Android up to 11 (`drawable/launch_background.xml`), Android 12 and later (`values-v31`) and iOS (`LaunchScreen.storyboard`). `MainActivity` takes the splash of Android 12 away at once, since its fade would show two logos. The scene's middle is that of the glass, not of the app's part of it.

## Looking at a screen without a phone (`test/pictures.dart`, `test/window.dart`, 2026-12-29)

- **What it is:** the layout tests draw what they show when they run with `--dart-define=PICTURES=<folder>` (`scripts/screens/draw.mjs`, the `pictures` command); in any other run nothing is drawn and a test sees what it always saw. `window.dart` is the real app over the tests' stand-ins for what only a phone has, run by the `window` command in a small app of its own (`scripts/screens/window.mjs`), since this app has no `windows/` folder.
- **Why:** on the emulator 12 states of the restaurant's page took 7 min 41 s; drawn, its 87 pictures and 9 movements take 38 s and match it to within 1% of the points. A list of states for the tests and another for the emulator were also two lists to keep.
- **What makes them true:** the brand's fonts in place of the tests' squares, shadows (a test turns them off), two pixels to a point, the bars of a phone with their marks in the colour the app asks for, Android's curve for large text, and a keyboard that rises in 250 ms between two frames, since the app looks where its field went once the next one is laid out.
- **Tried on five old faults put back** (2026-12-29: four of D.18d and D.19b in movements and live states, one at the keyboard). Three were found at once, one by the mark and two by the `critic`. Two were not: a film stopped 700 ms after the press and the way back of a page ends at 720 ms, and no film had the categories' answer come late. Since then a film goes on until the app rests, for one more second at most, its strip ends at the frame that is as the last, the smallest flash is 0.8% of the screen (it was 2%, more than a card of the list), and what arrives late has a film.
- **A flash:** a frame is marked when the points that are unlike both its neighbours are more than four times the change around it. The largest real movement measured 2.3 times, a fault of one frame put in on purpose 7 times. A share of the screen alone gave false alarms.
- **The first of the four parts starts alone** (`firstAlone` in `draw.mjs`, 2026-12-30): `flutter test` builds the assets again in a fresh checkout and after a drawing changes, with no lock, so four parts at once crashed or waited for ever. The others start at the first line of the runner's events, which Flutter writes once the assets are built: about 3 s in when none is new. From nothing the restaurant's page takes 109 s, then 40.
- **Firebase is left out of the window's build:** its Windows part first downloads an SDK of hundreds of megabytes, and the app never starts it there.

## Layout

- `lib/main.dart`: starts App Check (`startAppCheck`, `packages/core_auth/CLAUDE.md`) and push (`startPush`, `packages/core_push/CLAUDE.md`), then runs the app inside a Riverpod `ProviderScope` that gives the scope its token source.
- `lib/src/app.dart`: `MaterialApp.router`, fixed to Arabic. `lib/src/router.dart`: the go_router routes, as a provider.
- `lib/src/api.dart`: the API client providers and the server address.
  `lib/src/auth.dart`: the app's `AuthScope` (`packages/core_auth/CLAUDE.md`).
  `lib/src/device.dart` (customer): the device store, the clock and the app version.
  One screen per file next to them, until a feature needs a folder.
- Feature folders (customer, slice 1.14d): `profile/`, `location/`, `browsing/`, `cart/`, `checkout/`, `orders/`, `notifications/` (slice 2.3b) and `search/` (slice 2.28a).
  Each keeps its logic (providers, notifiers, pure functions such as `ItemChoice` or `checkoutTells`) in plain files and each screen in a `*_screen.dart` or `*_sheet.dart` that only reads that state and calls it (the design stop).
- `test/`: widget tests, run by `flutter test`.
- `android/`, `ios/`, `windows/`: written by `flutter create` with the app ID `com.foxdrop.<app>` (owner decision 2026-11-05). Edit them only for a reason, and say it in a comment.

## Rules

- **The device id (slice 2.25d, docs/domain/08):** `lib/src/device_id.dart`'s `customerDeviceId` overrides `customerAuth.stableDeviceId` in `main`: on Android, MainActivity's `com.foxdrop.customer/device` channel answers Android ID made a name-based UUID (`UUID.nameUUIDFromBytes`, never the raw id), which survives a reinstall until a factory reset;
  on iOS it answers null and the installation's id in the Keychain is kept across a reinstall.
  The sign-in sends it as `deviceId`, so a block follows the phone.
- **Libraries (architecture §11.3):** Riverpod for state and dependency injection, go_router for navigation;
  no other state library, no `Navigator.push` for screens.
  Every dependency is pinned to an exact version;
  a package shared with another member of the workspace takes the same version.
- **API (E6):** call the server only through `coreApiProvider` (the generated `core_api` client, with the session's interceptor) inside a provider;
  never Dio or `http` by hand, but for the one `PUT` of a report's photo to the storage's signed URL (`photoPutProvider`, «Reports» below).
  `authApiProvider`, without the interceptor, serves only the app's `AuthParty`.
  Tests replace both with `FakeServer` clients (`package:core_auth/testing.dart`) and the scope's `store` with `MemorySecureStore`, so they need no server or device.
- **Session and routes (slice 1.14b):** the router redirects on the scope's session: `/starting` while it is read, then home (the customer app lets guests stay, CU §5.1).
  In the customer app a screen that needs sign-in sends the guest to `signInFrom(<its path>)`, which leads to `/sign-in` and back to that `from`, only a path of the app («The sign-in» above);
  while `GET /v1/customer/profile` answers `completed: false` every route goes to `/complete-profile` («أكمل بياناتك», CU §5.3) with the same `from` (slice 1.14d).
  The restaurant app sends a signed-in device without a name to `/device-name` (RA §5.2 item 5);
  the captain's «سُجّل دخولك من جهاز آخر» after `other_device` (CA §4.9) left with the sign-in screen.
- **Ordering (customer, slice 1.14d; CU §7, §10):** the delivery point (`deliveryPointProvider`) comes from the phone through `positionSourceProvider` (`geolocator`; tests use a fake), a pin set on the map (`usePin`) or a saved address's pin, and is kept for the next opening («The tabs and the place» above);
  the last request wins, and the checkout's chosen address is the point's `addressId` (null for the point as an unsaved address).
  Sign-in from checkout and «أكمل بياناتك» use `context.go`, so the router's redirect sees them;
  «تأكيد الطلب» reads the profile first and never sends without a completed one;
  the server refuses such an order too (`details_missing`), which checkout shows when the profile could not be read, with «إكمال البيانات»: it reads the profile again and opens the details, or only asks a new quote when they were saved meanwhile.
  The cart is the only state kept on the device (`DeviceStore`, 24 hours), with each line's `unitPrice` as the quote's `knownUnitPrice`;
  «موافق» on a new price updates it;
  the order's code (CU §10.4, slice 2.21c) is kept in the cart (`Cart.code`, set by «تطبيق», cleared by «إزالة», dropped by a new cart) and sent with every quote and the order command, and the quote names it (`promoCode`) only while it applies;
  a refused code is the problem `promo_code` (`codeRefusalText` maps its `refusal` to CU Appendix C, with the missing `amount` for `below_minimum`) with «إزالة», blocking like every problem, and checkout lists the quote's `availableCodes` under «الأكواد المتاحة لك» (each with `codeValueText`, its minimum, «ينتهي {التاريخ}», and «يوفر عليك {المبلغ}» or what its minimum lacks) and its `suggestedCode` on the coupon (slice D.22c);
  only the customer's «تطبيق» applies one (U11), and a code that replaces the applied one asks first (`replacesCode`, slice 2.21d), and a code that stopped working at «تأكيد الطلب» comes back as `409 order_blocked` with the new quote showing it;
  a problem's action finds its line by `CartLine.key`, never by index.
  Above the maximum order (CU §10.2, slice D.20a) checkout says how much must go, with «تعديل السلة» (`backToCart` in `router.dart`): the cart under checkout, or, after «أكمل بياناتك», one with home under it. The cart says it on its card, and its button brings the counters in sight. A line with several choice problems is one tile.
  `quoteProvider` re-asks on every change of the cart or the point, and every problem it lists blocks «تأكيد الطلب» (`checkoutTells` gives each its text and way out).
  `placeOrderProvider` is kept alive, so leaving checkout never cancels a command, and `CustomerApp` opens the placed order wherever the customer is;
  its `Idempotency-Key` belongs to one command body (a lost answer resends the same key, a refusal or another body takes a new one).
  The far-pin check (`farPinMetres`) runs on the device only and never asks for the permission.
  Amounts are minor-unit strings formatted with `formatMoney`, and the money models the generator shares come out nullable in Dart (`price!`), though the server always sends them.
- **The live order (customer, slice 1.14e; CU §4.3, §6, §11):** `orderFeedProvider(id)` is a `LiveFeed` (`packages/core_realtime/CLAUDE.md`) of `GET /v1/customer/orders/{orderId}` over `order:{order_id}`, opened with the order screen and closed with it;
  the screen never patches the order.
  `titleOf` maps the order to the title and subtitle of CU §11.2 and §11.9 (the captain from `captain`, never the captain track), `stepOf` to the five-step progress;
  `titleTexts` and `statusText` turn them into strings.
  The home follows the running orders by the same feeds («The running order, the cart and ordering again»).
  Every countdown runs on `serverClockProvider` (`packages/core_time/CLAUDE.md`).
  Tests drive the channel with `FakeTransport` (`test/fakes.dart`, in `TestApp`) and end a test that opens an order with `app.done(tester)`, which stops the feed's polling before Flutter checks for pending timers.
  **«اتصال بالكابتن» (CU §11.3, §19 item 17; slice L.1b):** the captain card shows it while the order says `captain.canCall` (from pickup to the end), and the door ring's call uses the same `callCaptain` (`door_ring.dart`).
  The order never carries the captain's phone: a tap reveals it through `customerOrderContactsCallCaptain`, which records the tap, then dials `tel:`; a refusal dials nothing and shows the error snackbar. The button and the map leave when the order ends.
  **The late apology (CU §11.6, §19 item 19; slice L.1b):** `LateApologyBanner` shows «نعتذر، طلبك متأخر قليلاً…» once the server clock passes the order's `lateApologyAt` (20 minutes past the promised time) while the order is open; the push of the same moment comes from the server's timer.
  Not yet: «تريد تغيير العنوان؟» in «مساعدة» (§11.5, §11.10), the edit's banner of §11.6 and the delivery's amounts (§11.8).
  **A rejected or unanswered order (CU §11.9, Q22; slice 2.7b):** the title's subtitle is the rejection's customer text;
  `OrderAgainSection` lists the similar restaurants (`similarRestaurantsProvider`, the restaurant list with `similarTo` at the order's pin) and, for «صنف غير متوفر» while an item is left, «اطلب بدون الأصناف غير المتوفرة»: `OrderAgain.run` (`order_again.dart`) reads the restaurant's page at the pin and `rebuildLines` builds the cart from the order's lines without `unavailableItemIds`, at today's prices with the notes, skipping and naming («لم نضف: …») a line whose item or options are gone, unavailable or no longer fit their groups;
  the screen asks first when the cart is not empty, then `CartController.replaceWith` and `/cart`.
  «اطلب مرة أخرى» (CU §12.3, slice 2.28b) reuses it.
  **«مساعدة» and the customer's cancellation (CU §11.4–11.5; slice 2.8a):** the order screen's «مساعدة» (until the order ends) opens `OrderHelpSheet`: «اتصال بالدعم» and «واتساب الدعم» (prefilled «بخصوص الطلب #{رقم}») from `customerAuth.contact` through `customerAuth.launch` (tests record the links in `TestApp.launched`), the FAQ, and by `cancelHelpAt` «إلغاء الطلب» while placed, «لإلغاء الطلب تواصل مع الدعم» with the late-cancellation warning while accepted or ready, nothing after the pickup (Q24).
  The sheet answers a `HelpChoice` and the screen acts on it with its own context;
  while placed the screen also shows «إلغاء الطلب» itself (CU §11.1).
  `CancelOrderSheet` offers Content's `customer_cancel` reasons (`CustomerContent.cancelReasons`, a text field when the reason takes one, a retry when Content failed) and «نعم، ألغِ الطلب»;
  `cancelOrderProvider(id)` sends `POST /v1/customer/orders/{orderId}/cancel` with a key per command body, kept alive until its answer even when the sheet is dismissed, then refreshes the order's feed: `CancelOutcome.tooLate` (`409 order_state_changed`, the order not ended) shows «قبل المطعم طلبك قبل لحظات. لإلغائه تواصل مع الدعم.», a reason refusal reads Content again and asks again.
  An order with `cancellation.byCustomer` is titled «ألغيت طلبك» (`CancelledByYou`).
  **An outcome after the pickup (CU §11.9, AP §8.9; slice 2.11a):** a failed order is titled «تعذّر التسليم» with `outcome.text`, the reason the server copied from Content (`Failed`);
  a free or damaged one delivered with nothing to collect says «لم تدفع شيئاً لهذا الطلب» (`Delivered.paidNothing`);
  while an outcome waits for its amount (`outcome.awaitingCollection`, slice 2.11b, K9) the order on its way or at the door says «المبلغ المطلوب الآن: {المبلغ}» (`OnTheWay.dueNow`, `AtDoor.dueNow`).
  Checkout's `dues_unpaid` shows «عليك {المبلغ} لـ FOX DROP. ادفعه في المكتب ليُفك الحظر تلقائياً.» with «تواصل مع الدعم» (slice 2.25a).
- **The pin on the map (customer, slice 2.29a; CU §7.1, §7.4, architecture §7.2):** `location/pin.dart` and `pin_screen.dart`.
  «اختر على الخريطة» (in every question of the home and in its panel, so a refused permission or another point can still choose; `choosePointOnMap`) pushes `/pin?lat=&lng=&zoom=` (`pinPath`; without them `cityCentre` at `cityZoom` 14, a known point at `streetZoom` 17), which shows `pinMapProvider`'s map (`core_maps`' `maplibrePinMap` on `mapStyleUrl`; tests draw `FakePinMap` through `TestApp.pinMap` and `move` its camera) under the fixed pin;
  «تأكيد الموقع» works only while `pinConfirmable` (zoom 16 or closer), else «قرّب الخريطة لتحديد موقعك بدقة», and pops the centre, which the caller gives `usePin` (the zone check, no accuracy).
  At checkout, the phone's position worse than 100 m (`accurateMetres`) shows «دقة موقعك …», and «تأكيد الطلب» opens the map at that position instead of sending (slice D.22b).
- **Following the captain (customer, slices 2.29b and D.23a; CU §11.3, U12, U59, U60, architecture §6.2):** `orders/following.dart`, `captain_map.dart`, `rider.dart`.
  From the pickup until the order ends (`followedStatuses`) the order screen shows `CaptainMap(orderId, rides, height, wide, onWide, covered)`; none before the pickup, and nothing until the first read answers.
  `followingProvider(id)` reads `GET /v1/customer/orders/{orderId}/route` when the map opens (the first subscription's `RealtimeUp` reads nothing more), after a later reconnect that did not recover, after `order.handed_over`, and once when he took another way (at most once a minute, `awayRest`). It listens to `order:{id}` itself for `captain.position` (`positionOf`: this order's only) and gives each to `core_maps`' `Ride`; the order's `LiveFeed` ignores these publications, which carry no version. A failed read reads again after `followRetry` (30 seconds).
  **Never an invented way:** without a route, with an old position or away from the way there is only the dotted straight line, no pale way behind him and no distance in words (`customerCaptainAway` is for screen readers). An old position (2 minutes, the panel's limit) turns him grey with «آخر موقع قبل {د} د» by the server's clock.
  **How he moves:** one painter in its own repaint boundary on an `EndlessLoop`, that runs only while he is live and in sight; the line and the names follow four times a second. The map stands still under him and is fitted anew only when another thing is shown, what is left has become small, or he would leave what is seen; a finger on the open map stops that until «العودة إلى الكابتن». Closed, a drag scrolls the page and a press opens the map; the phone's back closes it first.
  **The pale way** begins where the customer began to follow, so it does not reach back to the restaurant as in the drawing: the server keeps no way behind him for the customer.
  **Tests:** `Followed` (`test/following.dart`) opens an order with a captain; endless movements never settle, so step with `run`. `TestApp.rideMap` records the lines and the cameras. The picture of the real map under him (`test/map/`) comes from `node scripts/map-pictures.mjs`, after `docker compose run --rm --build maps-build`: run it again when a style changes.
- **«عناويني» (customer, slice 2.29a; CU §7.3, §13):** `account/addresses.dart`, `addresses_screen.dart` and `address_form_screen.dart`.
  «حسابي» → «عناويني» opens `/account/addresses` (signed in only, under `/account`): `savedAddressesProvider` (shared with checkout), the default first and marked «العنوان الافتراضي», one outside every active zone with «خارج منطقة التوصيل حالياً» and no «اجعله الافتراضي» (Q6);
  «إضافة عنوان» up to `maxAddresses` (10), else «يمكنك حفظ 10 عناوين كحد أقصى».
  `/account/addresses/new` and `/account/addresses/:addressId` share the form: the pin first (`/pin` at street level, from the address's pin, the delivery point or the city), «الحي» the zone at it (`pinZoneProvider`, read-only), then checkout's fields and checks (`CheckoutForm`, `addressProblems` reuses `formProblems`; `formOf` prefills an edit, its own contact number as E.164).
  `addressBookProvider`'s `AddressBook` sends `POST`, `PUT …/{addressId}`, `PUT …/{addressId}/default` and `DELETE …/{addressId}` (after «تأكيد حذف العنوان»), reads the list again, and keeps the delivery point in step: an edited address that is the point moves it to the new pin (`useAddress`), a deleted one, or one a `404` says is gone, leaves it unsaved (`forgetAddress`).
  `outside_zones` and `address_limit` have their sentences (`addressOutcomeText`);
  a `404` reads the list again, and the form of an address no longer listed closes.
  A save sends `Idempotency-Key` (CU §19 item 28, slice L.1c): `AddressBook.create` keeps one key per body (its `toString()`) until an answer or a refusal, so a retry after a lost answer saves once; checkout's «احفظ هذا العنوان» saves through it. `PUT` and `DELETE` send none (the server takes none).
  Checkout's «احفظ هذا العنوان» builds its body with the same `newAddressDto`.
- **Categories (customer, slice 2.27a; CU §8.1–8.2, AP §9.13):** `browsing/categories.dart`'s `categoriesProvider` reads `GET /v1/customer/categories` (public; the active ones in the panel's order).
  Home shows them as `CategoryRow` where the panel puts «التصنيفات», and they filter the home («The home's restaurants» above).
  The cards and the restaurant page show the restaurant's `categories` joined by «، » (`categoriesText`);
  the generated client types each one as a shared nullable `{ id, name }` model, so read them with `nonNulls`.
  Tests answer the categories with none by default.
- **The home's sections (customer, slice 2.27b; CU §8.1, AP §9.11.3):** `browsing/browsing.dart`'s `homeProvider` reads `GET /v1/customer/restaurants?home=true` at the served point into a `HomeView`: every card in the list's order and the sections the panel shows in its order, each naming its cards by id (`cardsOf`, an id without a card left out).
  `HomeSections` shows them in that order, each as a `HomeSectionView` (its words in `sectionWords`), then «كل المطاعم» (`AllRestaurants`). «عرض الكل» opens `/sections/:kind?title=` (`SectionScreen`), which finds its section in the same answer.
- **Offline browsing (customer, slice L.1c; CU §4.5, §19 item 28, owner decisions 2026-11-21):** `browsing/browse_cache.dart`.
  `homeProvider`, `categoriesProvider` and `restaurantPageProvider` are `StreamProvider`s over `browse()`: a kept read that fits shows at once, then the live read replaces it and is kept (`deviceStoreProvider`, keys `browse_home`, `browse_categories`, `browse_page_<id>` with the index `browse_pages` of the last 20 pages fetched, its changes chained one after another; a page that answers `404` is dropped).
  An entry fits for 7 days (`browseCacheMaxAge`), for its account (null a guest; the categories for everyone) and within 1 km of the point (`browseCacheRadiusMetres`, decided by us: fees and «لا يوصل إلى موقعك» change with distance).
  A read with no answer (`noAnswer`: a `DioException` without a response) keeps a fitting entry, marked `offline`: «لا يوجد اتصال بالإنترنت» (`customerOffline`, key `offline`) over the page, the home's own words in its message; an answer with an error, or nothing kept, fails as before.
  A failed zone check (`PointUnavailable(null)`) shows the kept home at its stored point and pages from their entries there (`browsingPlace`), with no live read; pull to refresh and the return to the foreground repeat the last point request (`DeliveryPointController.retry`). Hearts read from a kept answer use its `savedAt` as `since`.
  Not kept: banner lists beyond home's answer, search, favourites and «طلباتي»; no connectivity package (the failed read is the signal) and no «آخر تحديث» time. The cart takes items offline; the quote and placing need the server.
- **Search (customer, slice 2.28a; CU §8.3, AP §9.17, owner decisions 2026-11-18):** `search/`.
  Home shows «ابحث عن مطعم أو صنف» while the point is served, which goes to the tab `/search` («البحث», guests too; `SearchScreen`; without a place it asks for one): the box searches `searchDelay` (400 ms) after typing stops, the trimmed text of `searchMinLength` (2) to 50 characters (`searchQuery`), through `searchProvider(query)` (`GET /v1/customer/search` at `browsingPoint`, the served point), whose cards `cardOfSearch` turns into the list's `RestaurantCard` (the same fields), so `RestaurantTile` shows them.
  The answer's «المطاعم» and «الأصناف» are two tabs in the server's order (closed last; the items tab first when only items were found);
  an item shows its restaurant and price («من» with `fromPrice`) and the restaurant's badge, and opens the restaurant's page.
  Each search made goes first in the recent searches (`recentSearchesProvider`, `recent_searches` in the device store, `withRecent`: once each, `recentSearchesMax` 10), listed while the box is empty, a tap searching again, «مسح» clearing them.
  Nothing found shows «لا توجد نتائج لـ «{البحث}»» with «لم تجده؟ أخبرنا», which opens `/search/suggest?q=` (`SuggestScreen`): «اسم المطعم» (required, 60), «ملاحظة (اختياري)» (200) and «إرسال» (`restaurantSuggestionProvider`: `POST /v1/customer/restaurant-suggestions` at the point with the search it followed, a key per body until an answer), then «شكراً، سنحاول إضافته».
  The bottom bar of CU §6.1 waits for the design.
- **Favourites (customer, slice 2.28b; CU §9.6, U18, owner decisions 2026-11-18):** `browsing/favourites.dart`.
  A heart (`FoxHeart`, or `HeartButton` where the design has not come) shows the card's or page's `favourite` unless this device changed it since (`heartsProvider`, by restaurant, started again on a sign-in or sign-out).
  A guest's tap opens `signInFrom` the current location, with the restaurant's name for the title;
  a signed-in tap changes the heart at once and sends `PUT` or `DELETE /v1/customer/favourites/{restaurantId}` without a confirmation, puts it back with «تعذّر حفظ المفضلة. حاول مرة أخرى.» when the call fails, and reads «المفضلة» again.
  «حسابي» → «المفضلة» opens `/account/favourites` (`FavouritesScreen`): `favouritesProvider` (`GET /v1/customer/favourites` at `browsingPoint`, its cards turned into the list's with `cardOfSearch`), only those that deliver to the point, «لا توجد مطاعم مفضلة توصل إلى هذا العنوان» without one.
- **«طلباتي» (customer, slice 2.28b; CU §12.3, U18):** the tab `/orders`, which «حسابي» opens too (a guest sees an invitation there; `orders/my_orders_screen.dart`): `myOrdersProvider` reads `GET /v1/customer/orders`, «الطلبات الجارية» first, then «الطلبات السابقة», each row the restaurant, «#{رقم}», the date, the status (`historyStatusText`) and the total, opening `/orders/:id`;
  «عرض المزيد» reads the next page by the answer's `next` (`loadMore`, a failure keeps the list).
  The order screen adds CU §12.3's detail: «قيمة الأصناف», «رسوم التوصيل», «الخصم», «تقريب» when not 0, the total, «سأدفع بـ», «استلم الكابتن: …» and «أعاد لك: …» (Q23), «الكابتن: {الاسم}» once ended, «مراحل الطلب» (the server's `timeline`, `timelineStepText`) and «اطلب مرة أخرى» (`OrderAgainButton`, shown when the server's `orderAgain` is true: delivered, rejected or cancelled, never a free re-delivery, while customers see the restaurant), which runs `rebuildCart` (shared with «اطلب بدون الأصناف غير المتوفرة»): asks before it replaces a cart, `OrderAgain.run` reads the restaurant's page at the order's pin and `rebuildLines` builds the cart at today's prices with the notes and without the code, naming what it skipped;
  a restaurant customers no longer see (`404`) shows «المطعم غير متاح حالياً» and builds nothing, and one that cannot take orders now still gets its cart (checkout shows the state).
- **Banners (customer, slice 2.27c; CU §8.1, AP §9.11.2, owner decisions 2026-11-18):** the home's answer carries `banners` (at most 10, the panel's order, only those the customer can open at the point), kept in `HomeView.banners`;
  «البانرات» is `BannerStrip` (`browsing/banner_strip.dart`): the whole pictures at 1200:500 (`bannerAspect`), one after another without end. They turn every 4.5 seconds and wait under a finger, 8 seconds after it, out of sight, with reduced motion and with a screen reader; nothing without a banner.
  A tap pushes `bannerPath`: `/restaurants/:id`, `/banners/:id` (`BannerListScreen`: the banner's title over its cards from the same home answer, `cardsOfBanner`, open first and closed last; «لا توجد مطاعم…» once the banner is gone) or `/codes?code=` («أكوادي» signs a guest in first and keeps the query; `MyCodesScreen(shown:)` puts that code first in «متاحة», `selected`, or says «الكود {الكود} غير متاح لك الآن»); a category's has no path and is chosen on the home.
- **The account's state (customer, slice 2.25a; CU §5.5, AP §8.8, §9.8, §9.12.1):** `account/`.
  `accountStateProvider` reads `GET /v1/customer/account-state` at the checked delivery point for a signed-in customer (none for a guest), when the point changes and when the app returns to the foreground;
  a block from the panel shows at the next read, and the quote refuses ordering meanwhile.
  Home's message shows one of them: the block («حسابك محظور حتى {التاريخ}: {السبب}» or «حسابك محظور: {السبب}. تواصل مع الدعم.», `blockText`, the date and time on the city's clock), the dues with «التفاصيل», which opens `OfficeSheet` (what is owed, the desk now, the hours from Saturday, `officeWeek`, and «موقع المكتب على الخريطة», a Google Maps link through `customerAuth.launch`; «لم يُحدَّد موقع المكتب بعد…» without one), or the review stop;
  the block and the review stop with «اتصال بالدعم» and «واتساب الدعم».
  Browsing goes on.
  Checkout's `account_blocked` shows the same block text (its `message` the reason's customer text, `until`);
  it, `review_stop` and `dues_unpaid` offer «تواصل مع الدعم» (`ProblemAction.contactSupport`: WhatsApp, else a call; CU Appendix C «Pre-order problems»).
  Tests answer the route through `TestApp.accountState(...)` (free to order by default).
- **«حسابي» (customer, slice 2.25b; CU §13, §5.4, §8.2; owner decision 2026-11-17):** the tab `/account` (a guest sees an invitation with the help and the terms; `account/my_account_screen.dart`): «بياناتي» (`/account/profile`: `ProfileScreen`, a `ProfileDraft` with `editing`, prefilled from `profileProvider`, the account's own number read-only with «لتغيير رقمك تواصل مع الدعم», no terms tick, and the save sends `acceptTerms: false`, so an edit never accepts a newer version), «أكوادي», «الإشعارات», «المساعدة» (the FAQ, «واتساب الدعم», «اتصال بالدعم» from `customerAuth.contact`), «انضم إلينا» («انضم ككابتن» opens `captainStorePage`, the captain app's Play page; «أضف مطعمك» WhatsApp to support with «أريد إضافة مطعمي إلى FOX DROP»), «الشروط والخصوصية», «عن التطبيق» (`appVersion`), «تسجيل الخروج» and «تسجيل الخروج من كل الأجهزة» (after a confirmation, `signOutEverywhereProvider`: `POST /v1/customer/auth/sign-out-everywhere`, then this device's session ends; a failed call stays with its sentence);
  both sign-outs go home as a guest.
  «عناويني» since 2.29a;
  «طلباتي» and «المفضلة» since 2.28b.
  «حذف الحساب» (slice 2.25c, CU §5.6, D19) opens `/account/delete` (`DeleteAccountScreen`): the three points of the explanation, «إرسال رمز التحقق» (`deleteAccountProvider.sendCode`: `POST /v1/customer/account/close-code` with the App Check token, a fresh code to the account's own number), the code and «تأكيد حذف الحساب» (`close`: `POST /v1/customer/account/close`), then this device's session ends and home opens as a guest;
  refusals have their sentences (`deleteAccountMessage`: «لا يمكن حذف الحساب أثناء وجود طلب جارٍ», the code request's limits, a wrong or expired code).
  A restaurant card and page with `testMode` (an admin test account's view, AP §9.8) start their line with «تجريبي».
- **The door ping (customer, slice 2.13d; CU §11.7, Q5, U12; owner decision 2026-11-11: no full-screen intent over the lock screen):** the order's `doorPing` is the captain's latest «تنبيه الزبون».
  `DoorRingGate` (`orders/door_ring.dart`) wraps the order screen: while `ringingPing` gives a ping (the order `arrived`, the ping unanswered, under `doorRingFor`, 30 seconds fixed, by the server's clock, and not put away on this phone) it shows the full screen «الكابتن عند الباب ويحاول الوصول إليك» (or «… إلى {المستلم}» for an order for someone else) and rings through `doorRingerProvider` (the phone's ringtone, looping, on Android and iOS since slice 2.46, until the bundled sounds; tests give `FakeDoorRinger` in `TestApp.doorRinger`), with «أنا قادم» (or «سأتصل بالمستلم»: the server picks the answer by the order) and «اتصال بالكابتن» while the captain card gives `phone` (from the pickup, U12; the app never prints it).
  Either button puts the ping away;
  the answer (`answerPingProvider`, `POST /v1/customer/orders/{orderId}/answer-ping` with one key per ping until an answer) refreshes the feed, and another device's answer (`409`) changes nothing.
  The ping arrives as `order.customer_pinged` on the order's channel;
  a ping while the app is open on another screen comes as a foreground push with `kind: door_ping` (`doorPingsProvider`, watched by `CustomerApp`), which opens the order;
  with the app closed the system shows the push on the `ring` channel.
- **A free re-delivery (customer, slice 2.23d; CU §11.2, AP §9.9.3):** an order with `redeliveryOf` shows «إعادة توصيل مجانية لطلب #{رقم}» at the top of its screen (the restaurant's board and the captain's order show the same badge, owner decision 2026-11-17), its total is 0, and `cancelHelpAt(…, redelivery: true)` offers no cancellation.
- **Reports (customer, slice 2.24a; CU §12.2, §12.3, §9.5, owner decisions 2026-11-17):** the order screen's `ReportSection` (`orders/report_section.dart`) shows, by `reportOfferOf` on the server's clock, «بلاغك T-{رقم}: {الحالة}» (AP Appendix C, `ticketStatusText`) with the resolution message once the order has `report`, «الإبلاغ عن مشكلة» while `reportUntil` is ahead (a delivered order, a free re-delivery too), else once the order ended «تواصل مع الدعم» with call and WhatsApp;
  and a link per `redeliveries` («إعادة التوصيل: الطلب #{رقم}»).
  `/orders/:id/report` (`ReportProblemScreen`) takes the type from Content's `customer_problem` (`CustomerContent.problemTypes`), the order's lines by `position` with how many for `itemReportTypes` (required there, none otherwise), the note («أخرى» requires it, up to 300) and up to 3 photos;
  `reportProblemProvider(id)` uploads each photo once (`uploadPhotos`), then sends `POST /v1/customer/orders/{orderId}/report` with a key per body, reads the order again and answers «استلمنا بلاغك T-{رقم}. سنرد عليك خلال 24 ساعة.»;
  `report_closed` and `already_reported` go back to the order with their sentence, a reason refusal reads Content again.
  The restaurant page's «نفس أسعار المحل» dialog offers «أبلغ عن سعر مختلف»: `/restaurants/:id/price-report` (signed in only; `PriceReportScreen`, `priceReportProvider`) with the item from the menu, the shop price typed in the menu's currency (`minorOfTyped` from `core_l10n`), the note and one photo, «شكراً، سنتحقق من السعر» or «أرسلت بلاغاً عن هذا المطعم اليوم».
  **Photos** (`reports/`): `photoPickerProvider` (`image_picker`, camera or gallery, scaled to 1600 pixels; typed by its first bytes, `imageTypeOf`; above 8 MB refused), `PhotoFields` to add and remove them, and `photoPutProvider`, the one request outside the API client: a plain Dio `PUT` of the bytes to the signed URL of `POST /v1/customer/uploads/report-photo` (the storage, with no session; the signature covers the type and size).
  Tests give both through `TestApp`'s overrides. iOS's `Info.plist` names the camera and the photo library.
- **Ratings (customer, slice 2.26a; CU §12.1, U15, Q16):** the order screen's `RatingSection` (`orders/rate_order_sheet.dart`) shows each part the order's `rating` gives as sent («تقييمك للمطعم: {النجوم} من 5», «تقييمك للكابتن: …», with the reasons and the comment; never edited) and «قيّم طلبك» while `ratingPartsLeft` (`orders/rate_order.dart`: the parts not sent while `rating.until` is ahead on the server's clock, the captain's only with `captainRatable`) has any.
  The sheet opens by itself once per order on this phone (`RatingSheetOnce`, `rating_sheet_shown:<id>` in the device store), then only from «قيّم طلبك».
  `RateOrderSheet` has «قيّم المطعم» and «قيّم الكابتن», each with five stars, the reason chips of Content's list for the stars (`CustomerContent.ratingReasons` by list name, `ratingReasonList`: other stars clear the chips; the chosen star tapped again clears the part) and a comment up to 300 characters counted in code points as the server counts them (`commentFits`; the field's counter does not enforce it);
  a part without stars is skipped.
  `rateOrderProvider(id)` sends `POST /v1/customer/orders/{orderId}/rating` with no key (a sent part is never edited: a repeat is `already_rated`), then reads the order again: «شكراً لتقييمك».
  On `already_rated` (a lost answer retried, or a part sent from another phone) it reads the order and sends once more only the parts it carried that are still left, «شكراً لتقييمك» when none is;
  `rating_closed`, `not_ratable` or a second `already_rated` «لم يعد بالإمكان إرسال هذا التقييم»;
  `unknown_reason` reads Content again.
  The cards and the restaurant page show the server's `rating` and `ratingCount`, or «جديد» while null (below 5 ratings).
- **An edit by FOX DROP (customer, slice 2.10a; CU §11.6):** while the order's `edited` is set, the order screen shows «عدّلت FOX DROP طلبك. المجموع الجديد: {المبلغ}»;
  a line an edit added is marked «أُضيف», a changed quantity shows «{الصنف}: {قبل} ← {بعد}», and `removedLines` are listed struck through with «حُذف».
  No approval is asked (operations agree it by phone).
- **The item-unavailable report and a moved time (customer, slice 2.9; CU §11.6, RA §8.12):** while the order's `itemReport` is set (the restaurant reported an item and the report is open), the order screen shows «المطعم أبلغ أن صنفاً في طلبك غير متوفر. سيتصل بك فريق FOX DROP الآن.» after the emergency delay notice;
  it goes when the read gives null (edited, cancelled, closed or withdrawn).
  `order.time_changed`, `order.item_reported`, `order.item_report_withdrawn` and `order.item_report_closed` carry a newer version, so the feed reads the order again and «يصل حوالي {الساعة}» shows the new `promisedAt`;
  the push «تغيّر موعد وصول طلبك إلى {الساعة}» is the server's.
- **Push (customer, slice 2.3b; CU §4.4, §13, §14):** `pushTokensProvider` keeps the installation's token registered while signed in (`PUT /v1/customer/push-token`) and `pushTapsProvider` opens a tapped push's target, both watched by `CustomerApp`;
  `pushTargetPath` maps a push's data to a route (`order`, `home`, and `codes` for «أكوادي», CU §14 #23; the account with its slice), for the «الإشعارات» screen too.
  Android's channels `default` and `ring` are created in `MainActivity`.
  The permission is asked once per installation (`notifications_asked` in the device store), at the first order, after the far-pin check and before the command: «سماح» asks the phone, «ليس الآن» does not, and the order goes either way (`NotificationAsk`);
  a phone that already allows notifications is not asked.
  While the customer was asked and the phone does not allow them, an active order's screen shows `NotificationsOffBanner`, which opens the phone's settings and is read again when the app resumes.
  «الإشعارات» (`/notifications`, signed in only) reads `GET /v1/customer/notifications` when it opens;
  it is reached from «حسابي».
  Tests give `FakePush` through `pushProvider`, and `TestApp.permission`, a `FakeNotificationPermission` that allows notifications unless the test says otherwise.
  Not yet: a push received while the app is in the foreground is not shown (the screens are live; only the door ping acts on it), the app's own sounds for «الكابتن عند الباب», iOS.
- **«أكوادي» (customer, slice 2.21d; CU §12.4):** `/codes` (signed in only; linked from «حسابي», and opened by the push «أُعيد الكود {الكود} إلى أكوادك») reads `GET /v1/customer/promo-codes` at the checked delivery point (`myCodesProvider`; «حدّد موقعك لعرض أكوادك» without one, since the codes are a city's) when it opens, pulling reads again.
  «متاحة» and «منتهية» are tabs;
  each code shows `codeValueText`, its minimum, restaurants, zones and hours (`formatMinuteOfDay`), then «ينتهي {التاريخ}» and the uses left, or when it was used or ended;
  «استخدم» opens the restaurant of a one-restaurant code, home otherwise (`useCodePath`).
  The customer's personal codes (compensation, the late code) come in the same list and in checkout's «الأكواد المتاحة لك» from the server (slice 2.22b);
  the push «لك كود تعويض…» (CU §14 #16) opens `/codes`.
  A cancelled order with `cancellation.compensation` shows «لك كود تعويض {القيمة}: {الكود}» (`personalCodeValueText`, the push's words) with «ينتهي {التاريخ}» and «أكوادي» under its title (CU §11.9).
  An order with `lateCode` (slice 2.22c) shows «تأخر طلبك، وهذا كود خصم {القيمة} لطلبك القادم: {الكود}» (CU §11.6's words; a percentage without a maximum is «15%») with «ينتهي {التاريخ}» and «أكوادي»;
  the code changes the order without an event, so any push of the order on screen reads it again (`doorPingsProvider`).
- **Update and maintenance (slice 2.4a; CU §4.2, §4.7, RA §4.2, §4.10, CA §4.2, §4.8):** each app's `platformCheckProvider` (`lib/src/platform.dart`) is a `PlatformCheck` (`packages/core_platform/CLAUDE.md`) on `GET /v1/<app>/platform` with the app's version, started with the app.
  The router listens to it: while `status.blocks` (maintenance, or a required update) it redirects to `/blocked` («يلزم تحديث التطبيق» or «التطبيق في صيانة» with the panel's message), and back to home once lifted;
  `MaterialApp.router`'s `builder` puts the suggested update's banner (`UpdateBannerFrame`) over every screen.
  What stays reachable: the customer's `/orders/:id` (the blocked screen lists the active orders with `ActiveOrdersBar`);
  in the captain app, `captainBlocked` keeps home while an order is current, and while the captain is online, for a required update (it applies the next time they go online, CA §7.2) and for maintenance alike (owner to confirm: so an online captain keeps the offers and the switch to go offline), and decides nothing before the work's first read, so the router follows the work feed too;
  in the restaurant app nothing, on every device, owner or cashier, signed in or not (RA §4.2, §4.10).
  Tests answer the route through `TestApp.platform(...)` (no update, no maintenance by default).
  A screen can now leave before it read its providers, so a state that uses one in `dispose` reads it in `initState`.
- **Terms (slice 2.4b; AP §9.13, CU §4.7, CA §4.8, K7, RA §4.10, S13):** each app's `termsCheckProvider` (`lib/src/terms.dart`) is a `TermsCheck` (`packages/core_platform/CLAUDE.md` «Terms») on `GET /v1/<app>/terms`, kept for the app's life (never rebuilt at sign-in: the router reads it, and a router rebuilt loses its screens), started at each sign-in and cleared at sign-out;
  `/terms` shows `TermsScreen`.
  The customer app pushes `/terms` once per pending version (`termsPromptProvider`, watched by `CustomerApp`) when the screen on top is not one that waits (before home, `/blocked`, an order's screen);
  the customer may go back and browse, home shows «وافق على الشروط الجديدة لتتمكن من الطلب» with «عرض الشروط», checkout's `terms_pending` offers the same and asks the quote again on return, and the sign-up's tick links to the terms (the tick accepts the version in force on the server, and the app reads the terms again before the profile counts as completed).
  A guest reads the text when the screen opens and has nothing to accept.
  Tests answer the route through `TestApp.terms(...)` (version 1, accepted, by default).
- **Emergency stop (customer, slice 2.4d; AP §9.1.6, CU §4.7, §10.6, §11.6, §14 #18–19):** `lib/src/emergency_stop.dart`.
  `emergencyStopProvider` is an `EmergencyStopCheck` (`packages/core_platform/CLAUDE.md`) on `GET /v1/customer/emergency-stop` at the checked delivery point, read when the point changes and on each return to the foreground: the app has no channel of its own, so a stop that starts while it stays open shows at the next read, and the quote refuses the order meanwhile.
  `StopNotice` (`home/notices.dart`) shows the browsing message on the home (second among CU §6.2's banners), the restaurant page and the cart;
  browsing goes on.
  Ordering stops at checkout: the quote's `emergency_stop` problem shows its `message` and keeps «تأكيد الطلب» off, like every problem.
  The quote checkout's first frame asks carries `openedCheckout: true` (`CheckoutOpening`, marked in the screen's `initState`, taken by the quote before any wait; a cart quote still alive is asked again), so the server counts the attempt;
  every later quote sends false.
  `orderEmergencyStopProvider(id)` reads the stop at the order's address while its screen is open and follows `order:{id}` for `platform.emergency_stop` (and reads again whenever it connects);
  `EmergencyDelayNotice` shows the delay notice, its reason filled by the server, on an order that has not ended.
  The pushes are the server's (#18 opens the order; #19 «الخدمة عادت» has `target: home`, which opens home).
- **Images (customer, slice 2.5; CU §4.5, architecture §5.8):** the API gives keys in `public-media` (`logoKey`, `coverKey`, `photoKey`, null without an image);
  `MediaImage` (`lib/src/media_image.dart`) shows one at a logical size, asking imgproxy for the smallest preset width that fills it on this screen (`mediaUrl`, `mediaWidth` in `lib/src/media.dart`, `mediaWidths` kept equal to `infra/imgproxy/imgproxy.env` by a test), as WebP, cached on the phone's disk (`cached_network_image`);
  while it loads or if it fails, the space stays empty.
  The list shows the logo, the restaurant page the cover, the logo and item photos, the item's page the photo. `asked` is the width to ask for where a picture is drawn at another, so one that grows stays one picture.
  The images' base is `--dart-define=MEDIA_BASE_URL`, else the API's host under `/media` (nginx), or, in a debug build, the API's host on port 8088 (the development imgproxy).
  Tests answer every image from memory through `mediaLoaderProvider` and record the URLs in `TestApp.mediaUrls`.
- **Content (slice 2.1; AP §9.13):** each app reads `GET /v1/<app>/content` once into its `contentProvider` (`lib/src/content.dart`, kept for the app's life; a failed read is read again with `ref.invalidate`, and after 30 s by itself in the customer and restaurant apps): the reason lists it picks from, as `{ code, label, needsText }`, and its FAQ set.
  A reason list is never a constant in an app: the choice sends the code back, shows the label, and offers a text field when `note` is `optional` or `required` (required: «أخرى»).
  A command refused with `unknown_reason`, `reason_note_required` or `reason_note_not_allowed` means the panel changed the list: the app reads it again (`ReasonChanged` in the captain app) and the person chooses again.
  The customer app shows «الملاحظات الجاهزة» at checkout (none while not read), the FAQ at `/faq`, and the `cancellation.text` of an order operations cancelled under «أُلغي طلبك» (the automatic cancellation keeps CU §11.9's own «لم يرد المطعم على طلبك، نعتذر»);
  the captain app takes the away and shortfall reasons from it and shows the work rules (`/work-rules`, one rule per line) and the FAQ (`/faq`).
- **Server address:** `--dart-define=API_BASE_URL=http://<address>:3000`.
  Without it a debug build uses the development machine (owner decision 2026-11-05): `10.0.2.2:3000` on the Android emulator, `localhost:3000` on iOS Simulator and Windows;
  a phone needs the machine's address.
  A release build refuses to start without it: `main()` reads the address before `runApp`.
  Android has three flavors (architecture §11.4, slice 1.14b): `development` (`.dev`, the pubspec's `default-flavor`, so `flutter run` needs no flag), `staging` (`.staging`) and `production`;
  CI builds the staging APKs signed with each app's key (the `deploy` skill, «The staging APKs»).
  A release build without `FOXDROP_KEYSTORE_FILE` is signed with the debug key: never hand it out. iOS has the same three flavors (slice 2.46, Android's bundle IDs), from iOS 15.5 (`IPHONEOS_DEPLOYMENT_TARGET`, the Podfile's platform: MapLibre's minimum, CU §4.1 and CA §4.1; owner decision 2026-11-20): one scheme per flavor and the configurations `Debug-<flavor>`, `Release-<flavor>` and `Profile-<flavor>`, each on its own `ios/Flutter/<configuration>.xcconfig` (which includes CocoaPods' file when it exists, then `Generated.xcconfig`), with `Runner/Runner.entitlements` (push, time-sensitive notifications, App Attest).
  Every plugin builds through Swift Package Manager but `flutter_ringtone_player`, so this app keeps a `Podfile` mapping the nine configurations;
  a new configuration goes into it too.
  Its `Podfile.lock` and the `[CP]` build phases `pod install` adds come from the first build on a Mac (CI builds without them).
  Info.plist's `remote-notification` background mode lets a mass push, which the server sends with `content-available`, wake the background handler that acknowledges it (AP §9.11.4).
  CI builds both iOS apps unsigned on every pull request (`ios-release`) and signs and uploads them to TestFlight once the Apple account exists (the `deploy` skill, «The staging iOS builds»).
  On iOS the Firebase values are the iOS app's ID and the iOS API key.
  On Windows, when the repository and the pub cache are on different drives, a release build needs `--android-project-arg=kotlin.incremental=false` (Kotlin's incremental caches fail across drives).
  Plain HTTP is allowed only in the Android debug manifest and, on iOS, for the local network (`NSAllowsLocalNetworking`).
  Firebase (App Check) takes four more `--dart-define` values, which CI passes to the staging APKs (the `deploy` skill, «App Check»);
  without them the app sends no App Check token, which the local server accepts while `otp.app_check_required` is off.
  Never put a key or secret in the app (E7): every `--dart-define` ships inside it, the Firebase API key included, which is an identifier, not a secret.
- **Arabic, right to left (AP §4.7):** every user-facing string is a getter of `AppLocalizations` from `core_l10n` (`packages/core_l10n/CLAUDE.md`);
  never a string literal in a widget.
  The app's `locale` is `ar`, so Flutter lays it out right to left.
  Use `EdgeInsetsDirectional`, `AlignmentDirectional` and `start`/`end`, never `left`/`right`.
  The launcher name and the system's permission texts are the only text outside ARB: `android:label` in `AndroidManifest.xml`, the push channels' names in `res/values/strings.xml`, `CFBundleDisplayName` and the `NS…UsageDescription` keys in `Info.plist`, and the window title in `windows/runner/main.cpp`.

## Commands

From the app's folder, with the pinned Flutter (`.fvm/flutter_sdk/bin` first on `PATH`), after `docker compose up --detach` and the server on port 3000:

- `flutter run`: on the running emulator, simulator or (merchant) `-d windows`.
- `flutter test` and `dart analyze --fatal-infos`: what `pnpm verify` runs for every Flutter package through Melos.
