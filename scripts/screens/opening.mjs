// The opening scene (CU §6.3; slice D.21), which is all movement. What a
// movement is made of is in run.mjs.
const NEAREST = /^الأقرب إليك/;

/** Opens the app again, up to a text of its first screen: the logo stands still before it rides. */
const reopened = (text, how) => async (phone) => {
  phone.reopen(how);
  await phone.seen(text, 60);
};

export default {
  opened: NEAREST,
  states: {},
  moves: {
    /** The logo lands on the mark of the place. */
    place: { shows: NEAREST, does: reopened(NEAREST) },
    /** With nothing kept, it lands on the pin of the phone the fox holds. */
    pin: { shows: NEAREST, does: reopened('أين نوصل طلبك؟', { anew: true }) },
  },
};
