/* A phone inside the comparison page: it takes the page's orders and reports what it shows. */
/* global addEventListener, document, innerHeight, parent */
/* global $, S */
{
  document.documentElement.classList.toggle('tall', innerHeight > 800);
  /* The two phones share the page's gallery, so this one draws none. */
  $('#grid').remove();
  const DO = {
    play: () => $('#play').click(),
    screen: (k) => $(`#scr [data-k="${k}"]`)?.click(),
    speed: (s) => $(`#slow [data-s="${s}"]`)?.click(),
    move: () => $('#rmgo').click(),
  };
  addEventListener('message', (e) => e.source === parent && DO[e.data?.act]?.(e.data.v));
  let last = '';
  /* The camera's cut-out is blue, and ivory while the top of the screen is blue. */
  const onBlue = () => S.d === 1 && ((S.scr === 'order' && S.stage !== 6) || (S.scr === 'rest' && !!$('.rest:not(.scrolled) .a-tb:is(.t-b, .t-d)')));
  setInterval(() => {
    $('#phone').classList.toggle('on-blue', onBlue());
    const now = { id: S.d, scr: S.scr, stage: S.stage, playing: !!$('.ptr') };
    const key = JSON.stringify(now);
    if (key !== last) parent.postMessage(now, '*');
    last = key;
  }, 120);
}
