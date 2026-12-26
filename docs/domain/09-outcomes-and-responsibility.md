# 8.9 Outcomes and responsibility (money effects)

> Part of AP §8, the domain reference shared by all four V1 specs ([index](README.md)). A bare "§n" here means AP §n.

Every order that ends after pickup gets an outcome. Every outcome except `normal` also needs a **responsible party**: restaurant, captain, customer or platform.

| Outcome         | Arabic             | Status                               | Customer pays                                        |
| --------------- | ------------------ | ------------------------------------ | ---------------------------------------------------- |
| `normal`        | «عادي»             | delivered                            | Full total                                           |
| `free`          | «مجاني»            | delivered                            | 0, or a reduced amount set by OPS                    |
| `fake`          | «وهمي»             | failed                               | 0 (customer at fault, dues apply)                    |
| `damaged`       | «تالف»             | failed or delivered with a reduction | 0, or a reduced amount                               |
| `wrong_refused` | «خطأ ورفضه الزبون» | failed                               | 0                                                    |
| `failed_other`  | «تعذّر التسليم»     | failed                               | 0 (for example address unreachable or force majeure) |

**One rule computes the money effect of every non-normal outcome:**

1. **Custody** reflects what really happened: the pickup payment (the full items value) and whatever the captain actually collected. A negative position is reimbursed at the desk on the same business day.
2. **Commission and discount share** are posted to the restaurant account as usual, because the restaurant was paid in full at pickup. The only exception: when the restaurant is the responsible party, neither is posted.
3. **Loss amount** = merchant net − amount collected from the customer (floored at 0). Because the platform still collects the commission from the restaurant, its real loss on the food is the merchant net, not the full items value.
4. **Captain pay:** the captain receives `earn.order_pay` (and any waiting pay) unless the captain is the responsible party. A captain whose customer is missing is therefore paid in full (captain-app spec C20).
5. **The responsible party bears the cost:**
   - **Restaurant:** returns the full pickup payment (`merchant.debit`). No commission or discount share is posted, so the restaurant ends with nothing from the order. Whatever the customer paid stays with the platform and offsets the captain's pay; any remainder of the captain's pay is an operating cost.
   - **Captain:** `earn.charge` of the loss amount, and no pay.
   - **Customer:** a `dues.charge` per `customer.fake_order_dues_rule` (default delivery fee + merchant net), a block until paid, and a strike. The fake-order rule applies.
   - **Platform:** the loss amount and the captain's pay are booked to `platform.operating_cost` «كلفة تشغيلية».

**Check with the §8.4 example** (fake order, customer responsible): the captain paid the restaurant 400 and collected 0, so the desk reimburses 400. The restaurant still owes 60 commission on Saturday. The captain earns 35. The customer owes 40 + 340 = 380. Platform result once the customer pays: −400 + 60 − 35 + 380 = +5. The platform recovers its costs but does not earn its usual margin.

**After an edit after pickup (owner decision 2026-11-10: nobody pays twice).** The outcome books from the pickup payment and counts the entries the edits after pickup already posted (AP §9.3.3). With the restaurant responsible, it returns the pickup payment less what those edits already debited it, and the commission reversals of those edits are undone, so the restaurant still ends with nothing from the order. With another party responsible, the commission is posted on the pickup's items value as at a delivery, and the loss amount is the merchant net of the items still in the order less the amount collected, since the removed items' cost was already borne by their edit's party.

**«وهمي» on a customer with earlier orders (AP D33).** "Earlier orders" means at least one delivered order. The outcome goes to OWN for approval:

- **At once:** the order ends as `failed`, the captain is reimbursed and paid, and the commission is posted, as rules 1, 2 and 4 say.
- **On approval:** the customer's side of rule 5 applies: the dues, the block and the strike, with the loss of trust (§8.8). The customer sees the failed order at once, and hears of the dues and the block only now.
- **Until OWN decides**, the loss stays open on the order. If OWN refuses, they choose another outcome or responsible party: the server reverses the entries already posted that it does not have, then posts its own, as in "Changing an outcome" below.

A customer without a delivered order gets all of it at once, without approval.

**An amount to collect (owner decisions 2026-11-10).** Only a delivered outcome (`free`, or `damaged` delivered) may keep an amount for the customer to pay, below the order total; the order then waits «بانتظار تسجيل التحصيل» in its status until the captain or operations record the payment (K9). The outcome is posted from that payment as if the whole amount was collected: a gap within rounding goes to `platform.fx_rounding`, and a larger gap is a collection shortfall «نقص في التحصيل» on the order, which operations or finance resolve by its own flow (§8.6), so the outcome's responsible party never bears it twice. Rule 3's "amount collected" is that amount; what is collected beyond the merchant net is delivery revenue.

**Preview:** the outcome dialog MUST list each entry that will be posted, with its amount, account and party, before the user confirms. For example: «سيُعاد للكابتن 400 ₺ (عهدة) ويُقيَّد له أجر 35 ₺ (مستحقات). تُسجَّل عمولة 60 ₺ على المطعم. سيُحظر الزبون حتى دفع 380 ₺.»

**Food after a failed order.** OPS record where the food went: «يبقى مع الكابتن» (stays with the captain, the default), «أُعيد إلى المطعم» (returned to the restaurant) or «أُتلف» (disposed of) (captain-app spec C11). The record has no money effect of its own. «أُعيد إلى المطعم» is allowed only when the restaurant is the responsible party, which is the case where it returns the full pickup payment (rule 5 above).

**Changing an outcome.** OWN MAY change the outcome or the responsible party within `order.outcome_change_days` (7) of it being set, with a reason. The server reverses every entry and side effect of the old outcome (ledger entries, dues, block, strike, trust change), then posts the new ones. The same preview is shown first.

**Cancellation before pickup** (status `accepted` or `ready`). Normally the captain has not paid the restaurant yet (pickup is atomic, §8.1). If the captain had already reached the restaurant, the cash question in §8.1 is answered first. Then:

- OPS records whether food was prepared, and who is responsible.
- If food was prepared and the restaurant is not responsible, the platform credits the restaurant with the merchant net (`merchant.credit`), which is what it would have kept from a normal order. The platform bears this credit as `platform.operating_cost`, whoever is responsible; a responsible customer or captain is not charged for it (owner decision 2026-11-09).
- If the customer is responsible, the late-cancel strike applies.
- If no food was prepared, there is no money effect on the restaurant.
- **The pickup payment:** the office always repays the captain for a cancelled pickup (captain-app spec C22). What the restaurant did not return is posted as §8.1 says, so the captain's custody goes negative and the desk reimburses it.
- **Captain:** if a captain was assigned and had already arrived at the restaurant, the server posts `earn.order_pay` equal to the order's base pay, booked to `platform.operating_cost`, unless the captain is the responsible party (captain-app spec C32). There is no pay for a cancellation before the arrival.
