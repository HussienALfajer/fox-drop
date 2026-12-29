// The opening scene (CU §6.3; slice D.21), which is all movement. What a
// movement is made of is in run.mjs.
const NEAREST = /^الأقرب إليك/;

export default {
  opened: NEAREST,
  states: {},
  moves: {
    /** The logo lands on the mark of the place. */
    place: { shows: NEAREST, does: (phone) => phone.reopen() },
    /** With nothing kept, it lands on the pin of the phone the fox holds. */
    pin: { shows: NEAREST, does: (phone) => phone.reopen({ anew: true }) },
  },
};
