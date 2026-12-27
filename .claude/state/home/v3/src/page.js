/* The page: the live phone, its states, the frozen movements and the sheet of states. */
/* global Screen, LIVE, IntersectionObserver, document, window, addEventListener */
window.Screen0 = Screen;
const GROUPS = [
  ['تحديد المكان', [['first', 'عند أول فتح', 'لا مكان بعد. زر واحد رئيسي، والخريطة بديل دائم.'], ['locating', 'جارٍ تحديد الموقع', 'الانتظار داخل الزر نفسه، والشاشة لا تختفي.'], ['denied', 'لم يسمح بالموقع', 'الخريطة تصير الزر الرئيسي.'], ['service', 'خدمة الموقع متوقفة', 'زر يشغّلها مباشرة.'], ['failed', 'تعذّر تحديد الموقع', 'السبب المحتمل وما العمل.'], ['server', 'لا جواب من الخادم', 'ولا يوجد شيء محفوظ لنعرضه.']]],
  ['خارج المنطقة', [['outside', 'زائر خارج المنطقة', 'يصوّت، أو يختار مكاناً آخر، أو يسجّل الدخول إن كان له عنوان محفوظ.'], ['voteBad', 'لم يصل الصوت', 'الخطأ عند الزر، والزر باقٍ.'], ['voted', 'بعد التصويت', 'النتيجة مكان الزر.'], ['outsideUser', 'زبون مسجّل خارج المنطقة', 'يختار من عناوينه المحفوظة.'], ['outsideNew', 'مسجّل بلا عناوين', 'لا شيء يختار منه، فيبقى التصويت هو الزر الرئيسي.'], ['norest', 'لا مطاعم توصل إلى هنا', 'داخل المنطقة، لكن لا مطعم يغطي النقطة.']]],
  ['الرئيسية', [['home', 'زائر', 'الأقسام بترتيب لوحة الإدارة، ثم كل المطاعم.'], ['user', 'زبون مسجّل', 'اسم عنوانه في الأعلى.'], ['reload', 'زبون معروف ولا جواب', 'عنوانه باقٍ، والمحاولة تعيد تحميل المطاعم فقط.'], ['loading', 'أثناء التحميل', 'أماكن المحتوى بأحجامها، فلا يقفز شيء.'], ['cat', 'تصنيف مختار', 'الشاشة نفسها: يثبت الصف تحت البحث وتتبدّل المطاعم.'], ['catOrder', 'تصنيف مع طلب وسلة', 'الطلب في شريطه الصغير بجانب السلة.'], ['catNone', 'تصفية بلا نتائج', 'السبب، وزر يزيل التصفية.'], ['fresh', 'زبون جديد', 'لا طلبات سابقة ولا إشعارات. افتح الجرس و«طلباتي» لترى الشاشتين الفارغتين.'], ['bellNone', 'لا إشعارات', 'شاشة فارغة بشخصيتها وزرها.'], ['ordersNone', 'لا طلبات', 'شاشة فارغة تدعو إلى أول طلب.'], ['cart', 'سلة فيها أصناف', 'العدد والقيمة.'], ['order', 'طلب نشط', 'بطاقة بالمرحلة والمبلغ. بعد تمريرها يظهر شريط صغير.'], ['both', 'طلب نشط وسلة', 'السلة في الأسفل، والطلب في بطاقته.'], ['many', 'أكثر من طلب جارٍ', 'بطاقتان متجاورتان، ثم شريط واحد بعددها.'], ['shut', 'كل المطاعم مغلقة', 'باهتة، مع وقت الفتح.']]],
  ['التنبيهات', [['stop', 'إيقاف طارئ', 'التصفح مستمر، والنص من فريق العمليات.'], ['dues', 'حساب محظور بسبب مبلغ', 'المبلغ وأين يُدفع.'], ['hours', 'خارج ساعات العمل', 'متى نستقبل الطلبات.'], ['terms', 'شروط جديدة', 'تنتظر الموافقة.'], ['offline', 'بلا إنترنت', 'آخر ما حُفظ في الهاتف.'], ['warns', 'كل التنبيهات معاً', 'تظهر الأهم وحدها، وتأتي التالية حين تنتهي.']]],
];
const MOVES = [
  ['فتح مطعم', 'home', (s) => s.press(s.$('.cd .open')), 530],
  ['مطعم من القائمة', 'home', (s) => ((s.$('.scroll').scrollTop = s.$('.list').getBoundingClientRect().top - s.el.getBoundingClientRect().top - 300), s.press(s.$('.row[data-id="saha"] .open'))), 530],
  ['لوحة المكان', 'user', (s) => s.press(s.$('.loc')), 530],
  ['البحث', 'home', (s) => s.press(s.$('.find button')), 530],
  ['من السؤال إلى الرئيسية', 'first', (s) => s.go('home'), 530],
  ['اختيار تصنيف', 'user', (s) => s.press(s.$('.cat[data-n="1"]')), 800],
  ['تغيّر حالة الطلب', 'order', (s) => ((s.status = 2), s.jump('order'), s.m.items.clear(), s.nextStatus()), 1100],
  ['بطاقة الطلب إلى الشريط', 'both', (s) => ((s.$('.scroll').scrollTop = 330), (s.$('.mask').style.opacity = 1), s.bar(true)), 480],
  ['إعادة الطلب', 'user', (s) => ((s.wait = 0), s.again(s.$('.ac .ag1'))), 480],
  ['نتيجة التصويت', 'outside', (s) => ((s.wait = 0), s.vote()), 480],
  ['القلب', 'user', (s) => ((s.wait = 0), s.loves.clear(), s.saved.clear(), s.jump('user'), (s.html = ''), s.draw(false), (s.$('.scroll').scrollTop = 330), (s.$('.mask').style.opacity = 1), s.press(s.$('.ht'))), 580],
  ['شريط التنقل', 'home', (s) => s.press(s.$('.nav button[data-n="3"]')), 680],
  ['ظهور السلة', 'order', (s) => s.add(145), 480],
  ['رقم السلة', 'cart', (s) => s.add(85), 530],
];
const set = { theme: 'day', small: false, big: false, look: LOOK };
/* The directions to choose from, each in a phone of its own; one press puts it in the live phone. */
const WAYS = {
  card: ['بطاقة المطعم', 'ثلاثة اتجاهات للمعلومات نفسها. الصور أمثلة لما يرفعه المطعم، ومن لا صورة له تظهر رسمة طعامه.', 'user', 560, [['ticket', 'التذكرة', 'الصورة فوق، وتحت خط القطع ثلاثة أرقام في أماكن ثابتة: الوصول والتوصيل والتقييم. المقارنة بين مطعمين أسرع.'], ['whole', 'القطعة الواحدة', 'صورة وشعار دائري وكل شيء داخل بطاقة واحدة. الوقت فوق الصورة.'], ['poster', 'الملصق', 'الصورة هي البطاقة. الأجمل حين تكون صور المطاعم جيدة، والأضعف حين لا تكون.']]],
  trip: ['بطاقة الطلب الجاري', 'اضغط «الحالة التالية» لترى الشخصية وحركتها في كل مرحلة.', 'order', 0, [['scene', 'المشهد', 'الثعلب بطل البطاقة، والوقت كبير بجانبه، ثم المرحلة والمبلغ.'], ['road', 'الطريق', 'الثعلب يتقدّم على الطريق من المطعم إلى بيتك مع كل مرحلة.'], ['talk', 'الثعلب يخبرك', 'الأقصر: الثعلب يطلّ من فوق البطاقة ويقول أين وصل طلبك.']]],
};
const $ = (q) => document.querySelector(q);
let phone;
const seg = (key, opts) => `<div class="seg" role="group">${opts.map(([v, t], i) => `<button class="k" data-set="${key}" data-v="${v}" aria-pressed="${!i}">${t}</button>`).join('')}</div>`;
$('#ctl').innerHTML = seg('theme', [['day', 'نهار'], ['night', 'ليل']]) + seg('small', [['', 'هاتف كبير'], ['1', 'هاتف صغير']]) + seg('big', [['', 'خط عادي'], ['1', 'خط 130%']]) + seg('rate', [['1', 'سرعة عادية'], ['0.2', 'أبطأ 5 مرات']]) + seg('calm', [['', 'كل الحركة'], ['1', 'حركة أقل']]);
$('#side').innerHTML = `<div><h3>جرّب بالترتيب</h3><ol class="try"><li>اضغط التصنيفات واحداً بعد آخر، وراقب حركة كل طعام.</li><li>اختر «طلب نشط» ثم «غيّر حالة الطلب» عدة مرات، ومرّر الصفحة لترى الشريط الصغير.</li><li>اضغط القلب: يمتلئ فوراً. ثم اختر «فاشل» وجرّبه مرة أخرى.</li><li>اضغط «أعد الطلب»، أو اسحب الصفحة إلى أسفل من أعلاها، لترى مؤشر الشعار.</li><li>انتظر قليلاً: البانرات تتحرك وحدها، وتتوقف حين تلمسها.</li><li>اختر «زبون جديد» وافتح الجرس ثم «طلباتي»: شاشتان فارغتان بشخصيتين.</li><li>تنقّل بين الأزرار السفلية بسرعة.</li></ol></div>
  ${GROUPS.map(([t, l]) => `<div><h3>${t}</h3><div class="chips">${l.map(([k, n]) => `<button class="k" data-st="${k}">${n}</button>`).join('')}</div></div>`).join('')}
  ${Object.entries(WAYS).map(([key, [t, , , , l]]) => `<div><h3>${t}: اختر الاتجاه</h3><div class="chips">${l.map(([k, n]) => `<button class="k" data-set="look" data-key="${key}" data-v="${k}" aria-pressed="${set.look[key] === k}">${n}</button>`).join('')}</div></div>`).join('')}
  <div><h3>أحداث تصل من الخارج</h3><div class="chips"><button class="k do" data-do="back">زر الرجوع في الهاتف</button><button class="k do" data-do="status">غيّر حالة الطلب</button><button class="k do" data-do="add">أضف صنفاً إلى السلة</button><button class="k do" data-do="refresh">حدّث القائمة</button></div></div>
  <div><h3>رد الخادم على القلب والتصويت وإعادة الطلب والاتصال</h3><div class="chips">${seg('ok', [['1', 'ناجح'], ['', 'فاشل']])}</div></div>
  <div><h3>نتيجة «استخدم موقعي الحالي»</h3><div class="chips">${seg('found', [['home', 'داخل المنطقة'], ['outside', 'خارجها'], ['denied', 'بلا إذن']])}</div></div>
  <div><h3>الثعلب حسب الوقت</h3><div class="chips">${seg('hour', [['', 'حسب الوضع'], ['morning', 'صباح'], ['noon', 'ظهر'], ['evening', 'مساء'], ['night', 'ليل']])}</div></div>`;
const mark = (name) => document.querySelectorAll('[data-st]').forEach((b) => b.setAttribute('aria-pressed', b.dataset.st === name));
const width = () => {
  const [w, h] = set.small ? [360, 640] : [390, 844];
  const wide = document.documentElement.clientWidth;
  return Math.min(w, wide - 32, wide > 900 ? Math.max(310, ((window.innerHeight - 96) * w) / h) : w);
};
const build = (name = phone?.name || 'home') => {
  $('#phone').innerHTML = '';
  $('#phone').className = 'fit';
  phone = window.__live = new Screen($('#phone'), { ...set, state: name });
  phone.ok = set.ok !== '';
  phone.found = set.found || 'home';
  phone.fit(width());
  mark(name);
};
const ways = {};
const choices = () => {
  for (const [key, [, , state, y, l]] of Object.entries(WAYS)) {
    $(`#w-${key}`).innerHTML = l.map(([k, t, d]) => `<figure><div class="fit"></div><figcaption><b>${t}</b><span>${d}</span></figcaption><button class="k do" data-set="look" data-key="${key}" data-v="${k}" aria-pressed="${set.look[key] === k}">ضعه في الهاتف الكبير</button></figure>`).join('');
    ways[key] = l.map(([k], i) => {
      const x = new Screen($(`#w-${key}`).children[i].firstChild, { ...set, state, look: { ...set.look, [key]: k } });
      x.fit(Math.min(320, document.documentElement.clientWidth - 48));
      x.$('.scroll').scrollTop = y;
      return x;
    });
  }
};
let move = 0;
const freeze = () => {
  $('#moves').innerHTML = MOVES.map(([t], i) => `<button class="k" data-mv="${i}" aria-pressed="${i === move}">${t}</button>`).join('');
  $('#four').innerHTML = [0, 35, 70, 100].map((q) => `<figure><div class="fit"></div><figcaption>${q}%</figcaption></figure>`).join('');
  const [, state, run, ms] = MOVES[move];
  [0, 0.35, 0.7, 1].forEach((q, i) => {
    const s = new Screen($('#four').children[i].firstChild, { ...set, state, still: true });
    run(s);
    s.m.tick(0);
    for (let t = 0; t < ms * q; t += 4) s.m.tick(4);
    if (q === 1) for (let t = 0; t < 1500; t += 4) s.m.tick(4);
    s.fit(272);
  });
};
let watch;
const gallery = () => {
  watch?.disconnect();
  $('#gal').innerHTML = GROUPS.flatMap(([, l]) => l).map(([k, t, d]) => `<figure data-g="${k}"><figcaption><b>${t}</b><span>${d}</span></figcaption><div class="two"><div class="fit"></div><div class="fit"></div></div></figure>`).join('');
  const w = Math.min(240, (Math.min(document.documentElement.clientWidth, 1200) - 60) / 2);
  document.querySelectorAll('.two > div').forEach((h) => (h.style.cssText = `width:${w}px;height:${(w * (set.small ? 640 : 844)) / (set.small ? 360 : 390)}px`));
  watch = new IntersectionObserver((es) => es.forEach((e) => {
    if (!e.isIntersecting) return;
    watch.unobserve(e.target);
    ['day', 'night'].forEach((theme, i) => new Screen(e.target.querySelectorAll('.fit')[i], { ...set, theme, state: e.target.dataset.g, still: true }).fit(w));
  }), { rootMargin: '600px' });
  document.querySelectorAll('[data-g]').forEach((g) => watch.observe(g));
};
document.addEventListener('click', (e) => {
  const b = e.target.closest('button.k');
  if (!b) return;
  const { st, mv, v } = b.dataset;
  if (st) (mark(st), phone.go(st));
  else if (b.dataset.set === 'look') {
    set.look = { ...set.look, [b.dataset.key]: v };
    document.querySelectorAll(`[data-key="${b.dataset.key}"]`).forEach((x) => x.setAttribute('aria-pressed', x.dataset.v === v));
    build(b.dataset.key === 'card' ? 'user' : 'order');
    freeze();
    gallery();
    if (b.closest('figure')) $('.stage').scrollIntoView({ behavior: 'smooth' });
  } else if (b.dataset.do === 'stage') ways.trip.forEach((x) => x.nextStatus());
  else if (mv) ((move = +mv), freeze());
  else if (b.dataset.do) ({ back: () => phone.hw(), status: () => (phone.s.order || phone.go('order'), phone.nextStatus()), add: () => (phone.ask && phone.go('home'), phone.add(85)), refresh: () => (phone.ask && phone.go('home'), phone.refresh()) })[b.dataset.do]();
  else {
    const k = b.dataset.set;
    for (const x of b.parentElement.children) x.setAttribute('aria-pressed', x === b);
    if (k === 'rate') LIVE.rate = +v;
    else if (k === 'calm') ((LIVE.calm = !!v), phone.el.classList.toggle('calm', !!v));
    else if (k === 'ok') ((set.ok = v), (phone.ok = !!v));
    else if (k === 'found') phone.found = set.found = v;
    else {
      set[k] = k === 'theme' || k === 'hour' ? v : !!v;
      if (k === 'theme') {
        document.body.dataset.theme = v;
        document.documentElement.classList.toggle('night', v === 'night');
      }
      build();
      freeze();
      choices();
      if (k !== 'theme') gallery();
    }
  }
});
$('#phone').addEventListener('click', () => mark(null));
document.fonts.ready.then(() => (build('user'), choices(), freeze(), gallery()));
addEventListener('resize', () => phone?.fit(width()));
