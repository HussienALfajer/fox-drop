# 9.11 Problems, withdrawal and emergencies

> Part of the [captain app spec](../README.md) (CA). A bare "§n" here means CA §n.

**«مشكلة» (problem)** is on every step. It has three options:

- call operations
- WhatsApp operations
- report with a quick reason: «المطعم متأخر», «صنف ناقص», «مشكلة في مبلغ الاستلام», «العنوان خاطئ», «الزبون لا يرد», «حادث أو طارئ», «أخرى». «مشكلة في مبلغ الاستلام» opens a pickup-dispute ticket (§9.4).

A report creates a ticket linked to the order, urgent while the order is active (AP §9.9.1). The captain can record a voice note instead of writing: «سجّل رسالة صوتية بدل الكتابة» (C27). The app asks for the microphone at the first recording.

**«لا أستطيع إكمال الطلب» (C5)** is inside «مشكلة»:

- **The dialog asks for a reason** (Appendix C): «عطل في المركبة», «حادث», «ظرف طارئ», «لا أملك المبلغ المطلوب للمطعم», «أخرى» (with text).
- **Effect:**
  - OPS get the critical alert «كابتن لا يستطيع إكمال الطلب» (AP §9.1.3)
  - the order shows «بانتظار العمليات», and the captain keeps it until OPS act
  - the captain can withdraw the request with «تراجع»
- **OPS decide:** reassign before pickup (with the cash question if a request was made, AP §8.1), hand over after pickup, or call the captain and resolve it.
- **Recording:** it counts as a captain cancellation, unless OPS mark it «دون خطأ» (no fault) (AP §9.7.6).

**«طوارئ» (C15)** is a red button on the order screen during an active order:

- **Activation:** a 2-second press (K12, fixed), with a progress ring, so it is never pressed by accident.
- **Effect:**
  - the phone calls the operations number: directly on Android (with the call permission from the device check), and after iOS's own one-tap call confirmation on iPhone
  - the server receives the captain's current location and marks the order «طوارئ»
  - OWN and OPS get the critical alert «طوارئ كابتن» with the location (AP §9.1.3)
- **The ambulance (C21):** «اتصل بالإسعاف» calls the city's number, `captain.ambulance_phone` (AP Appendix A).
- **Next:** operations decide the next step, usually a handover after pickup or a reassignment before it.
- The button does not cancel anything by itself.
- **A robbery (AP D35):** once the captain is safe, operations open a ticket and may freeze the stolen cash, so it does not stop the captain from working (AP §8.5.6). They tell the captain on the call that the report alone does not clear the amount. Outside an order, the captain calls operations or opens a «مشكلة في العهدة أو الأرباح» ticket.
