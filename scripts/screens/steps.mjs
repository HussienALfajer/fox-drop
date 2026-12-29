// What a state's `steps` and a movement's `does` are made of. Each waits for
// what it needs, and never for a time.

/** Presses a text once it is on the screen. `aim` finds it alone, before a movement is recorded. */
export const press = (text) => {
  const aim = async (phone) => {
    const { x, y } = await phone.seen(text);
    return () => phone.tap(x, y);
  };
  return Object.assign(async (phone) => (await aim(phone))(), { aim });
};

/** Does a step, and waits until the app has asked for something after it: a RegExp of `GET /v1/…`. */
export const asks = (request, step) => async (phone) => {
  const since = await phone.asked();
  await step(phone);
  await phone.askedFor(request, since);
};

/** Moves the page up by most of the screen, [times] times. */
export const down =
  (times = 1) =>
  (phone) => {
    for (let i = 0; i < times; i++) phone.swipe(0.72, 0.32, 350);
  };

/** Moves the page up until a text is on the screen, clear of the bars at its ends. */
export const to = (text) => async (phone) => {
  for (let i = 0; i < 15; i++) {
    // On a small phone the cart and the tabs take the last quarter.
    if (phone.find(text, 0.15, 0.7)) return;
    phone.swipe(0.65, 0.4, 700); // slow, so that it stops with the finger
  }
  await phone.seen(text, 0.1);
};

/** Pulls the page down from its top, which reads it again. */
export const pull = (phone) => phone.swipe(0.35, 0.75, 350);
