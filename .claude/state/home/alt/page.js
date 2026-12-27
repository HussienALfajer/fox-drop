/* The three phones, alive, and the approved one beside them. */
/* global Alt, Screen, LOOK, LIVE, document, window */
const set = { theme: 'day', small: false, state: 'user' };
const $ = (q) => document.querySelector(q);
const IDEAS = [
  ['street', '1. شارع المطاعم', 'أنت تتمشى في سوق اعزاز. كل مطعم واجهة محل، والمغلق بابه منزّل، والثعلب يقود معك كلما سحبت الشارع.', ['اسحب المحلات وانظر إلى الثعلب.', 'اختر «مشاوي» من الأعلى: يتغير الشارع كله.', 'افتح أي محل بالضغط عليه.']],
  ['feed', '2. صورة تملأ الشاشة', 'مطعم واحد في كل مرة، وصورته هي الشاشة. تسحب إلى أعلى فيأتي التالي، والقرار سؤال واحد: يعجبني أم التالي؟', ['اسحب إلى أعلى، أو اضغط «التالي».', 'الصفحة الأولى للزبون المسجّل هي طلبه الأخير.', 'اختر تصنيفاً من الأعلى.']],
  ['say', '3. أكمل الجملة', 'تقول ما تشتهي بجملة عربية، فيقترح الثعلب مطعماً واحداً ويضع البقية تحته. لا تصفّح ولا قوائم طويلة.', ['اضغط كلمة ملوّنة في الجملة وغيّرها.', 'اضغط «غيره» لاقتراح آخر.', 'اختر «مشاوي» ثم «مجاني» لترى حين لا يوجد جواب.']],
];
const seg = (key, l) => `<div class="seg" role="group">${l.map(([v, t]) => `<button class="k" data-k="${key}" data-v="${v}" aria-pressed="${String(set[key] || '') === v}">${t}</button>`).join('')}</div>`;
document.documentElement.classList.toggle('calm', LIVE.calm);
$('#ctl').innerHTML = seg('theme', [['day', 'نهار'], ['night', 'ليل']]) + seg('small', [['', 'هاتف كبير'], ['1', 'هاتف صغير']]) + seg('state', [['user', 'زبون مسجّل'], ['home', 'زائر'], ['order', 'طلب نشط'], ['shut', 'كل المطاعم مغلقة']]) + `<button class="k" id="st">غيّر حالة الطلب</button>`;
$('#trio').innerHTML = IDEAS.map(([k, t, d, l]) => `<figure><h2>${t}</h2><p class="dim">${d}</p><div class="fit" id="p-${k}"></div><b>جرّب</b><ul>${l.map((x) => `<li>${x}</li>`).join('')}</ul></figure>`).join('');
let all = [];
const build = () => {
  const w = Math.min(350, document.documentElement.clientWidth - 36);
  document.body.dataset.theme = set.theme;
  document.documentElement.classList.toggle('night', set.theme === 'night');
  all = [...IDEAS.map(([k]) => [Alt, $(`#p-${k}`), { ...LOOK, dir: k }]), [Screen, $('#now'), { ...LOOK }]].map(([C, box, look]) => {
    box.innerHTML = '';
    const x = new C(box, { ...set, small: !!set.small, look });
    x.fit(w);
    return x;
  });
  $('#st').hidden = set.state !== 'order';
  window.__alt = all;
};
document.addEventListener('click', (e) => {
  const b = e.target.closest('button.k');
  if (!b) return;
  if (b.id === 'st') return all.forEach((x) => x.nextStatus());
  set[b.dataset.k] = b.dataset.v;
  b.parentElement.querySelectorAll('.k').forEach((x) => x.setAttribute('aria-pressed', x === b));
  build();
});
document.fonts.ready.then(build);
window.Alt0 = Alt;
