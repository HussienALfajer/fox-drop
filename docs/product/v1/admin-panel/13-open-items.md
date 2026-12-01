# 13. Open items (these do not block the build)

> Part of the [admin panel spec](README.md) (AP). A bare "§n" here means AP §n.

1. **Early exit from a captain's contract.** _Decided_ (captain-app spec C17): no financial penalty in V1, the kit is returned or the deposit is withheld, and rehiring needs OWN's approval (§9.7.2).
2. **A restaurant that does not pay on Saturday.** With D26 the platform collects commission from restaurants after the fact, so a restaurant can fall behind. The panel raises the overdue alert (§8.7) and leaves the action to OWN. Decided for V1 (owner decision 2026-11-16): the alert and the reminders only, never an automatic pause; OWN decides. An automatic pause after some days or above an amount can return in a later version.
3. **Captain cash at pickup.** _Decided_ (captain-app spec C4): each captain sets the most they can pay a restaurant, and dispatch does not offer them larger orders (§9.12.6). Operations should still brief captains on carrying enough cash.
4. **Azaz base currency.** Chosen when the city is created (D25). Verify on the ground which currency restaurants price in. Until then the development and staging seeds use a value marked as a placeholder; the production value is set after the field check (owner, 2026-11-04). Owner, 2026-12-01: Azaz restaurants price in TRY; the second sign-up question (design [`01-research.md`](../../../design/01-research.md)) confirms it with the first partners.
5. **Values to enter before launch:**
   - default commission and launch commission (proposed 15%, and 10% for the first 20 restaurants for 3 months)
   - the delivery fee table
   - captain pay tables
   - suggested cash limits per vehicle
   - the late-delivery compensation value
   - the fake-order dues rule (proposed: delivery fee + merchant net)
   - rounding units
   - minimum order
6. **Data retention after account closure (D19).** _Decided_ (owner, 2026-11-28): only what fraud prevention and financial records need is kept (phone, device, orders, ledgers, blocks); the rest of the personal data is erased at closure (§8.8, `docs/domain/08`), and the privacy policy says so (CU §18 item 4).
7. **Document validity.** _Decided_ (captain-app spec C18): the criminal record certificate is valid for 12 months from its issue date, with the usual 30-day expiry task.
8. **Distance service.** _Decided_ (technology-stack §7.1, 2026-11-04): self-hosted OSRM with OpenStreetMap data for Syria. The straight-line fallback stays for when OSRM does not answer.
9. **Tax.** V1 has no tax line. If local rules require one, it will be added to the order money (§8.4) as its own line.
