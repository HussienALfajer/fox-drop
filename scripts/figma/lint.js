/* global fox, figma */
// The Figma lint (docs/design/README.md, "Method"; the rules are in docs/design/rules.md).
// Read-only. Run after prelude.js, one page per call:
//
//   return await fox.lint('<page id>');
//   return await fox.lintVariables([<the usedVars of every page of «Components»>]);  (in «Tokens»)
//
// A result holds, per check, a complete count and the first node ids. `found` must be empty;
// `allowed` counts what the written allowlist below let through, by reason.

// [check, where, why, note]: `check` and `where` are patterns; `where` is tested against the layer
// path ("Set > Variant > layer > layer") and the optional `note` against the finding's note.
// Adding a line is a design decision: it goes through docs/design/rules.md.
fox.allow = [
  [
    /^(paint-unbound|paint-not-solid|loose-vector|size-unbound|no-auto-layout|board-missing-dark)$/,
    /(^|> )(Fox|Sticker) \/ /,
    'the fox library is traced artwork: raw colours and free shapes, one look in both modes',
  ],
  [/./, /_Slot/, 'a slot is a free content area'],
  [
    /^paint-not-solid$/,
    /> (photo[^>]*|placeholder image|cover|thumb|banner · [^>]+)$/,
    'a photo slot holds the photo of a restaurant, a dish or an ad, set by the restaurant or the admins',
    /^IMAGE$/,
  ],
  [
    /^paint-not-solid$/,
    /> \d+ · time-of-day section$/,
    'the time-of-day section fades its soft colour down into the canvas: the one gradient (owner, 2026-12-08)',
    /^GRADIENT_LINEAR$/,
  ],
  [/^(radius-unbound|size-unbound)$/, /> caret$/, 'the text caret is a drawing detail'],
  [
    /^absolute$/,
    /> (focus ring|ember|marker|loading indicator|pressed highlight|selected mark)$/,
    'drawn over the layout by design',
  ],
  [
    /^opacity$/,
    /State=loading > (label|amount|label group)$/,
    'hidden by opacity so that a loading button keeps its width',
  ],
  [
    /^(no-auto-layout|size-unbound)$/,
    /^(Meter|Timer bar) > /,
    'a bar is drawn at a sample value: the width of its fill is set in code',
    /^$|^width=/,
  ],
  [
    /^(no-auto-layout|size-unbound|loose-vector)$/,
    /^Divider > /,
    'a divider is one line: its stroke is its height',
  ],
  [
    /^(ring-shape|ring-offset)$/,
    /^Link > /,
    'the ring of a link hugs its line of text, as approved (owner)',
  ],
  [
    /^(no-auto-layout|loose-vector|size-unbound|opacity)$/,
    /^Loading indicator > /,
    'the drop is the logo artwork: the faded drop is its track and the level is clipped at a sample height, animated in code (owner, 2026-12-09)',
  ],
  [
    /^(absolute|opacity|size-unbound)$/,
    /^Stage bar > /,
    'the current stage fills over time, its level and marker set in code; the stages to come are faint on the order card (owner, 2026-12-09)',
  ],
  [
    /^(absolute|no-auto-layout|size-unbound)$/,
    /^Countdown button > .* > level/,
    'the level fills over five seconds, set in code; the drawing shows it at a sample level',
  ],
  [
    /^radius-shape$/,
    /(^|> )Ribbon$/,
    'the ribbon takes the corner of its photo: square on the edges it meets, round on its one free corner (owner, 2026-12-09)',
  ],
  [
    /^absolute$/,
    /^_Item tile content > Kind=[^>]+ > photo > (add button|quantity stepper)$/,
    'the add control floats 8 px from the bottom and end edges of the photo (owner, 2026-12-09)',
  ],
  [
    /^absolute$/,
    /^_Banner content > Kind=[^>]+ > photo > (tag|action)$/,
    'the tag lies flush in the top start corner of the banner picture and the action twelve in from its bottom end corner: what is read at the start, what acts at the end (owner, 2026-12-14)',
  ],
  [
    /^opacity$/,
    /^(_Item tile content > Kind=unavailable > .*thumb|_Item row content > Kind=unavailable > .*thumb|_Cart line content > Kind=unavailable > .*thumb|Basics · in use( · dark)? > row · thumb > .* > Thumb)$/,
    'an unavailable dish fades its photo (owner, 2026-12-09), in the menu and in the cart, as the Basics board shows it',
  ],
  [
    /^radius-shape$/,
    /^(Dock|Sheet > State=[^>]+)$/,
    'a sheet and a dock rise from the bottom edge of the screen: round top corners, square bottom ones (owner, 2026-12-09)',
  ],
  [
    /^size-unbound$/,
    /^Sheet > State=[^>]+ > handle$/,
    "the sheet's handle is a thin bar, as approved",
  ],
  [
    /^opacity$/,
    /(> scrim|(^|> )Scrim)$/,
    'the dim behind an open sheet is bg/scrim, black with transparency in both modes (owner, 2026-12-09)',
  ],
  [
    /^(loose-vector|no-auto-layout)$/,
    /^Logo > /,
    'the logo is artwork: the drop and its fox drawn as shapes, one colour per tone',
  ],
  [
    /^absolute$/,
    /> placeholder image$/,
    'the two placeholder pictures of a thumb lie on top of each other, filling it',
  ],
  [
    /^paint-not-solid$/,
    /(^|> )Band( > Tone=[^>]+)?$/,
    'the band of the time-of-day section fades its soft colour down into the canvas: the one gradient (owner, 2026-12-08), its stops bound to bg/meal-* and bg/canvas so dark mode fades from a warm dark (owner, 2026-12-10)',
    /^GRADIENT_LINEAR$/,
  ],
  [
    /^(absolute|size-unbound)$/,
    /^_Home header content > State=[^>]+ > ((header > bell|row > button) > Count badge|Fox \/ scene \/ [^>]+|scene > room for the fox)$/,
    'the count sits on the bell corner, and the fox of the time of day stands at the end, clear of the greeting that starts at the right, and steps out of the orange below it, so the text keeps a fixed room beside it (owner, 2026-12-10)',
  ],
  [
    /^absolute$/,
    /^Active-order card > Stage=[^>]+ > fox$/,
    'the fox stands at the end of the card, clear of the text that starts at the right, and rises above its top edge, outside the card that clips its content (owner, 2026-12-14)',
  ],
  [
    /^absolute$/,
    /^_Restaurant card content > Status=[^>]+ > (photo > (cover|favourite|tag|state)|logo)$/,
    'the cover fills the photo, the heart lies on its top end corner and the one badge flush in its top start corner (closed and no-delivery centred, owner, 2026-12-14), and the logo tile sits across the photo edge at the start (owner, 2026-12-14)',
  ],
  [
    /^absolute$/,
    /^Restaurant header > State=[^>]+ > (back|heart|logo)$/,
    'back and the heart float on the top corners of the cover, and the logo sits across its bottom edge at the start, as on the restaurant card (owner, 2026-12-15)',
  ],
  [
    /^(absolute|size-unbound|stroke-unbound)$/,
    /^Coupon > State=[^>]+ > perforation > (notch top|notch bottom|dash)$/,
    'the ticket perforation: two notches cut into the edges and a dashed hairline between them (owner, 2026-12-15)',
  ],
  [
    /^absolute$/,
    /^Coupon > State=focused > focus ring$/,
    'the focus ring lies round the ticket, outside its edges, as on every pressable card',
  ],
  [
    /^block-drawn$/,
    /^Restaurant top bar > State=[^>]+$/,
    'the bar stays pinned while the menu scrolls under it, so it lies on the canvas colour to hide what passes beneath (owner, 2026-12-15)',
  ],
  [
    /^icon-pair$/,
    /^Restaurant header > State=[^>]+ > .* > rating( > [^>]+)* > icon$/,
    'the rating shows Icon/star-filled, a signature icon of two filled layers (06-icons.md)',
  ],
  [
    /^size-jump$/,
    /^Restaurant header > /,
    'busy mode adds its warning line and a blocked restaurant its state card under the name',
  ],
  [
    /^absolute$/,
    /^Bottom bar > Chosen=[^>]+ > wave$/,
    'the wave lies under the five tabs and moves with none of them (owner, 2026-12-14)',
  ],
  [
    /^radius-shape$/,
    /^Hero > Top=[^>]+$/,
    'the orange top of Home is square on the screen edges and rounds one bottom corner, as approved (owner, 2026-12-08)',
  ],
  [
    /^radius-shape$/,
    /^Band > Tone=[^>]+$/,
    'the band rounds its top and fades square into the canvas below, as approved (owner, 2026-12-08)',
  ],
  [
    /^size-unbound$/,
    /^Skeleton > Shape=[^>]+$/,
    'a loading placeholder takes the shape of the part it stands for and each instance is resized to that part: the set draws a sample size (owner, 2026-12-13)',
  ],
  [/^size-unbound$/, /^Scrim$/, 'the scrim is resized to the screen it dims'],
  [
    /^space-unbound$/,
    /^Status strip > [^>]*Placement=top[^>]*$/,
    'at the top of the screen the strip runs up under the phone status bar, which is 28 high',
    /^paddingTop=28$/,
  ],
  [/^prop-unused$/, /^_Home header content > Show count$/, 'a guest has no notifications to count'],
  [
    /^prop-unused$/,
    /^_Restaurant card content > (Show tag|Show rating|Few ratings)$/,
    'the discount tag shows only on an open restaurant, since every other status shows its state badge; a new restaurant always shows «جديد» in the corner and in the rating place, so it has no rating to switch (owner, 2026-12-14)',
  ],
  [
    /^size-jump$/,
    /^(Address capsule|_Address capsule content) > /,
    'the capsule hugs what it says: each kind has its own width',
  ],
  [
    /^size-jump$/,
    /^(Home header|_Home header content) > /,
    'an offer grows the top of Home and the collapsed top keeps only the search and the categories',
  ],
  [
    /^(loose-vector|board-loose-shape|no-auto-layout|size-unbound|stroke-unbound)$/,
    /(^_Bottom bar wave( > (halo|body))?|> underline)$/,
    "drawn shapes of the approved study: the bottom bar's wave around each tab and the hand-drawn line under a time-of-day title (owner, 2026-12-10)",
  ],
  [
    /^size-jump$/,
    /^(Cart layer|_Cart layer content) > /,
    'the meter shows only while a goal is open',
  ],
  [/^size-jump$/, /^(Cart line|_Cart line content) > /, 'a problem adds its row under the line'],
  [/^size-jump$/, /^Home section > /, 'a failed section shows one strip in place of its row'],
  [/^size-jump$/, /^Restaurant list > /, 'an empty list shows one message in place of its cards'],
  [
    /^prop-unused$/,
    /^Full-page message > (Show button|Show link|Scene)$/,
    'the loading message has only its scene and line, and the compact one only its text and link',
  ],
  [
    /^states-missing$/,
    /^Cart line/,
    'a line is never disabled: an item that cannot be sent is the unavailable problem',
  ],
  [/^matrix-gap$/, /^Status badge$/, 'solid exists for danger and neutral only'],
  [
    /^matrix-gap$/,
    /^Active-order card$/,
    'a rating step lies still on the card: it is not pressed or focused, its buttons are (owner, 2026-12-14)',
  ],
  [
    /^matrix-gap$/,
    /^Carousel dots$/,
    'the current dot is one of the dots: Active never passes Count',
  ],
  [
    /^matrix-gap$/,
    /^(Heading|Title)$/,
    'on-brand starts at sixteen: white on orange is kept to bold text of sixteen or larger',
  ],
  [/^prop-unused$/, /^Link > Show chevron$/, 'only a standalone link has an arrow'],
  [/^prop-unused$/, /^Status strip > Icon$/, 'the success strip always shows a check'],
  [
    /^prop-unused$/,
    /^Text field > Show chevron$/,
    'a picker is one line only: the multi-line field has no chevron (owner, 2026-12-15)',
  ],
  [
    /^states-missing$/,
    /^Coupon$/,
    'a coupon is shown only while its code applies, and a press always copies it: it is never disabled',
    /^disabled$/,
  ],
  [
    /^prop-unused$/,
    /^Status strip > Show action$/,
    'a pressed, focused or retrying link is always shown: those states exist only with the link',
  ],
  [
    /^states-missing$/,
    /^Restaurant card$/,
    'a restaurant card is never disabled: a press always opens the restaurant, closed or not, and its menu shows what can be ordered (owner, 2026-12-14)',
    /^disabled$/,
  ],
  [
    /^states-missing$/,
    /^Active-order card$/,
    'the card always opens tracking: it is never disabled',
    /^disabled$/,
  ],
  [
    /^states-missing$/,
    /^_Bottom bar tab$/,
    'a tab of the bottom bar is always there to press',
    /^disabled$/,
  ],
  [
    /^states-missing$/,
    /^Status strip$/,
    'the link is never disabled: a strip that cannot act shows no link',
    /^disabled$/,
  ],
  [
    /^states-missing$/,
    /^Category tile$/,
    'a category tile has no disabled state: the row lists only the categories it offers',
    /^disabled$/,
  ],
  [
    /^states-missing$/,
    /^Order-again card$/,
    'an order-again card is never disabled: a press always opens the past order (owner, 2026-12-14); a closed restaurant disables only its button',
    /^disabled$/,
  ],
  [
    /^states-missing$/,
    /^Banner$/,
    'a banner is never disabled: a press always opens its offer, and an ended offer is taken off the carousel',
    /^disabled$/,
  ],
  [
    /^states-missing$/,
    /^(Capsule|Address capsule)$/,
    'a capsule is never disabled: it always opens its picker (owner, Blocks review)',
    /^disabled$/,
  ],
  [
    /^opacity$/,
    /^Status strip > [^>]*State=retrying > action > label$/,
    'the hidden word keeps the width of the link while the drop turns in its place',
  ],
  [
    /^prop-unused$/,
    /^Status badge > Icon$/,
    'only the icon leading shows an icon: the dot and none have none',
  ],
  [
    /^prop-unused$/,
    /^Quantity stepper > Quantity$/,
    'at the minimum the quantity is always 1: those states show it fixed (owner, 2026-12-09)',
  ],
  [
    /^prop-unused$/,
    /^(Text|Amount) field > (Error|Helper|Show helper)$/,
    'the error message exists only in the error state, in the place of the helper',
  ],
  [/^size-jump$/, /^Text field > /, 'the error message adds its line under the field'],
  [
    /^prop-unused$/,
    /^(Search|Text|Amount) field > (Text|Value|Amount|Placeholder)$/,
    'an empty field shows its placeholder and a filled one its value: each state shows one of the two (owner, 2026-12-12)',
  ],
  [/^states-missing$/, /field$/, 'a press focuses a field: it has no pressed state', /^pressed$/],
  [/^name-left-right$/, /(chevron|arrow)-(left|right)/, 'the name of a directional glyph'],
  [
    /^(icon-anatomy|icon-pair)$/,
    /Icon\/(star|heart)-filled$/,
    'a signature icon is two filled layers in the drop style, not strokes (06-icons.md)',
  ],
  [/^paint-not-role$/, /^0\d /, 'the specimen shows the palette itself'],
  [
    /^(paint-unbound|text-no-style|stroke-unbound)$/,
    /^0\d /,
    'the specimen is documentation: its captions and frames have a neutral style of their own',
  ],
  [/^prop-unused$/, /^Step badge > Number$/, 'a done step shows a check, not its number'],
  [
    /^prop-unused$/,
    /^Card > Show action$/,
    'a selectable card has no action in its header (rules.md, owner, 2026-12-12)',
  ],
  [/^var-orphan$/, /^space\/0$/, 'the zero of the scale, kept so that no gap is a named step'],
  [
    /^var-orphan$/,
    /^color\/bg\/scrim$/,
    'the dim behind an open sheet is the Scrim component, laid by the screens behind the sheet (owner, 2026-12-10)',
  ],
  [
    /^opacity$/,
    /^0\d .* > color\/bg\/scrim > swatch$/,
    'the specimen shows the scrim role, whose own transparency Figma draws as the opacity of the paint (owner, 2026-12-09)',
  ],
  [
    /^(var-copied-value|var-scope)$/,
    /^color\/is-dark( Light| Dark)?$/,
    'the one boolean role shows a picture drawn for one mode (owner, 2026-12-09): a boolean cannot alias a palette colour, and Figma takes no scopes on a boolean',
  ],
  [
    /^radius-shape$/,
    /^Quantity stepper > .* > (decrease|remove)$/,
    'the minus of the stepper is round on four corners (owner)',
  ],
  [
    /^target-small$/,
    /^(Button|Outline button|Text button|Icon button|Link|Chip|Quantity stepper|Capsule|Address capsule)$/,
    'a control under 48 gets a 48 touch area in code',
  ],
];

// [what, ground, where, why]: a pair below its contrast threshold that the owner accepted
// (docs/design/06-tokens.md, "Contrast"). `what` is tested against "<kind> <role>", `where`
// against the name of the component the layer belongs to.
fox.contrastAllow = [
  [
    /^outline color\/text\/on-brand$/,
    /bg\/brand$/,
    /^Coupon$/,
    'the dashed perforation of the ticket is a decoration in white on the orange, as approved (owner, 2026-12-15)',
  ],
  [
    /^outline color\/text\/on-brand$/,
    /bg\/brand$/,
    /^Carousel dots$/,
    'on the orange top the dots are white, a pill and rings, in light and dark alike (owner, 2026-12-08)',
  ],
  [
    /^outline color\/text\/on-brand$/,
    /bg\/canvas$/,
    /^Carousel dots$/,
    'the white tone is made for the orange top: the set shows it on the canvas, and its board shows it on orange',
  ],
  [
    /^outline color\/border\/selected$/,
    /bg\/canvas$/,
    /^Text button$/,
    'the light tone sits on a photo, which the lint does not see, so its ring is measured on the dark canvas of the dark board',
  ],
  [
    /^outline color\/text\/on-selected$/,
    /bg\/canvas$/,
    /^Text button$/,
    'the surface tone is made for a bg/selected card: the set shows it on the canvas, and its board shows its ring on the card',
  ],
  [
    /^outline color\/bg\/brand$/,
    /^/,
    /^Countdown button$/,
    'the orange outline carries a label that reads: it marks the action, as approved (owner, 2026-12-09)',
  ],
  [
    /^(text-bold|text-large|icon) color\/text\/on-brand$/,
    /bg\/brand$/,
    /^/,
    'white on orange: a bold label of 16 or larger, or an icon',
  ],
  [
    /^(text|text-bold|text-large) color\/text\/on-(selected|brand)$/,
    /bg\/canvas$/,
    /^(Heading|Title|Label|Body|Numeral)$/,
    'the on-colour tones of the text styles are made for the dark card and the orange ground a block gives; the boards show them on their own tiles',
  ],
  [
    /^text color\/text\/on-brand$/,
    /bg\/brand$/,
    /^(Count badge|Step badge)$/,
    'white on orange: a number of one or two digits, or «99+» (owner, 2026-12-12)',
  ],
  [/^icon color\/icon\/brand$/, /^/, /^/, 'the ember is decoration: the glyph alone reads'],
  [
    /^text color\/text\/on-selected$/,
    /bg\/canvas$/,
    /^$/,
    "a state's name written over the Stage bar's own bg/selected ground, which the lint does not see under page text",
  ],
  [
    /^outline color\/border\/(default|divider)$/,
    /^/,
    /^/,
    'card and field outlines are decorative: the fill separates the surface',
  ],
  [/^/, /^/, /^_Slot$/, 'a slot shows placeholder content'],
  [
    /^outline color\/text\/on-selected$/,
    /bg\/canvas$/,
    /^Focus ring$/,
    'the on-selected ring is for a canvas circle that sits on the selected colour: it is read against the selected ground around it (owner, 2026-12-14)',
  ],
  [
    /^icon color\/text\/on-selected$/,
    /bg\/canvas$/,
    /^_Active-order card content$/,
    'the content of the active-order card lies on the dark card, which the lint does not see under the private part',
  ],
  [
    /color\/text\/on-selected$/,
    /^/,
    /^(Bottom bar|_Bottom bar tab)$/,
    "the chosen tab's name sits on the bar's blue body, drawn by the private wave the lint does not see under it",
  ],
  [
    /^outline color\/bg\/(surface|canvas)$/,
    /bg\/(surface|canvas)$/,
    /^/,
    'a ring in the colour of its ground cuts a logo out of the photo it overlaps',
  ],
];

fox.lint = async function (pageId) {
  figma.skipInvisibleInstanceChildren = false;
  const page = await figma.getNodeByIdAsync(pageId);
  if (!page || page.type !== 'PAGE') return { pageNotFound: pageId };
  await figma.setCurrentPageAsync(page);

  const specimen = figma.fileKey === fox.files.tokens;
  // An app's file (any file but the libraries) holds screens: it builds from the published
  // libraries, and the checks of a screen's text and icons apply there.
  fox.screens = !Object.values(fox.files).includes(figma.fileKey);
  // Blocks live on their own pages, named «Blocks» or «Blocks · <role>».
  const blockPage = !specimen && /^Blocks( · |$)/.test(page.name);
  const found = {};
  const allowed = {};
  const used = new Set();
  const vars = new Map();
  const pairs = new Map();
  const bare = [];
  const darkSeen = new Set();
  const owners = page
    .findAllWithCriteria({ types: ['COMPONENT_SET', 'COMPONENT'] })
    .filter((n) => n.parent.type !== 'COMPONENT_SET');
  const names = new Set(owners.map((n) => n.name));

  const hit = (check, node, note, path) => {
    const rule = fox.allow.find(
      (a) => a[0].test(check) && a[1].test(path) && (!a[3] || a[3].test(note)),
    );
    if (rule) {
      const key = check + ': ' + rule[2];
      allowed[key] = (allowed[key] || 0) + 1;
      return;
    }
    const bag = found[check] || (found[check] = { n: 0, ids: [] });
    bag.n++;
    if (bag.ids.length < fox.cap) bag.ids.push(note ? node.id + ' ' + note : node.id);
  };

  const variable = async (alias) => {
    if (!alias || !alias.id) return null;
    if (!vars.has(alias.id))
      vars.set(alias.id, await figma.variables.getVariableByIdAsync(alias.id));
    const v = vars.get(alias.id);
    if (v) used.add(v.name);
    return v;
  };

  const lum = (c) => {
    const f = (x) => (x <= 0.03928 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4);
    return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
  };
  const pair = (kind, fg, ground, node, ctx) => {
    if (!ground) return bare.push([kind, fg, node, ctx]);
    const mode = ctx.dark ? 'dark' : 'light';
    const key = [kind, fg.name, ground.name, mode, ctx.owner || ''].join(' | ');
    const [hi, lo] = [lum(fg.rgb), lum(ground.rgb)].sort((a, b) => b - a);
    const entry = pairs.get(key);
    if (entry) entry.n++;
    else pairs.set(key, { r: (hi + 0.05) / (lo + 0.05), n: 1, id: node.id });
  };

  // The role of the first visible paint, with its colour resolved for this node's mode.
  const paints = async (node, key, path, report) => {
    const list = node[key];
    if (list === figma.mixed) {
      if (report) hit('paint-mixed', node, key, path);
      return null;
    }
    let first = null;
    for (const p of list || []) {
      if (p.visible === false) continue;
      if (p.type !== 'SOLID') {
        if (report) hit('paint-not-solid', node, p.type, path);
        continue;
      }
      const v = await variable(p.boundVariables && p.boundVariables.color);
      if (!v) {
        if (report) hit('paint-unbound', node, key, path);
        continue;
      }
      const rgb = v.resolveForConsumer(node).value;
      if (report) {
        if (p.opacity !== undefined && p.opacity < 1) hit('opacity', node, key, path);
        if (!v.name.startsWith('color/')) hit('paint-not-role', node, v.name, path);
        if (['r', 'g', 'b'].some((ch) => Math.abs(rgb[ch] - p.color[ch]) > 0.004))
          hit('paint-fallback', node, v.name, path);
      }
      first = first || { name: v.name, rgb };
    }
    return first;
  };

  const DEFAULT =
    /^(Frame|Rectangle|Ellipse|Group|Vector|Line|Polygon|Star|Union|Subtract|Intersect|Exclude|Text|Component|Instance)( \d+)?$/;
  const SHAPES = ['VECTOR', 'LINE', 'STAR', 'POLYGON', 'BOOLEAN_OPERATION'];
  const CORNERS = ['topLeftRadius', 'topRightRadius', 'bottomRightRadius', 'bottomLeftRadius'];
  const SPACES = [
    'paddingLeft',
    'paddingRight',
    'paddingTop',
    'paddingBottom',
    'itemSpacing',
    'counterAxisSpacing',
  ];
  const BOARD = ['FRAME', 'INSTANCE', 'TEXT', 'SECTION', 'COMPONENT_SET', 'COMPONENT'];
  const round = (x) => Math.round(x * 100) / 100;

  // Boxes are sm/sm/sm/none, pressed xs/xs/xs/none, the focus ring md/md/md/none; pills and
  // circles are full, and a pill that says "you are here" is full/full/full/none. The square
  // corner is the bottom end one: the bottom left. The ember of a card is a quarter circle.
  const radius = async (node, bv, path) => {
    if (CORNERS.every((k) => !node[k])) return;
    const got = [];
    for (const k of CORNERS) {
      const v = await variable(bv[k]);
      got.push(v ? v.name.replace('radius/', '') : null);
    }
    if (got.includes(null))
      return hit('radius-unbound', node, CORNERS.map((k) => node[k]).join('/'), path);
    const [tl, tr, br, bl] = got;
    const even = tl === tr && tr === br;
    const pill = even && br === bl && (tl === 'full' || tl === 'none');
    const box = even && bl === 'none' && ['xs', 'sm', 'md', 'full'].includes(tl);
    const quarter = node.name === 'ember' && got.join('/') === 'none/full/none/none';
    if (!pill && !box && !quarter) hit('radius-shape', node, got.join('/'), path);
    else if (node.name === 'focus ring' && tl !== 'md' && tl !== 'full')
      hit('ring-shape', node, got.join('/'), path);
  };

  const size = async (node, bv, path, icon, root) => {
    if (node.type === 'TEXT' || SHAPES.includes(node.type)) return;
    if (node.type === 'INSTANCE' && !icon) return;
    if (node.layoutPositioning === 'ABSOLUTE' && node.name !== 'ember') return;
    for (const dim of ['width', 'height']) {
      const sizing = dim === 'width' ? node.layoutSizingHorizontal : node.layoutSizingVertical;
      if (sizing !== 'FIXED') continue;
      // A component is drawn at a sample width, set where it is used; a square one is a size.
      if (root && dim === 'width' && round(node.width) !== round(node.height)) continue;
      const v = await variable(bv[dim]);
      const note = dim + '=' + round(node[dim]) + (root ? ' root' : '');
      if (!v) hit('size-unbound', node, note, path);
      else if (!v.name.startsWith('size/')) hit('size-not-size-token', node, v.name, path);
      else if (node.name === 'ember' && v.name !== 'size/20') hit('ember-size', node, v.name, path);
    }
  };

  // The focus ring sits 4 px outside the shape it surrounds.
  const ring = (node, path) => {
    const p = node.parent;
    const off = [node.x, node.y, p.width - node.x - node.width, p.height - node.y - node.height];
    if (off.some((x) => round(x) !== -4)) hit('ring-offset', node, off.map(round).join('/'), path);
  };

  const strokeRole = async (layer) => {
    const p = layer && layer.strokes !== figma.mixed && layer.strokes[0];
    const v = p && (await variable(p.boundVariables && p.boundVariables.color));
    return v ? v.name.replace('color/', '') : null;
  };

  // An icon component is two stroked layers, `glyph` and `ember`, in the quiet pair.
  const iconAnatomy = async (node, path) => {
    const bad = [];
    if (node.width !== 24 || node.height !== 24) bad.push('grid');
    for (const want of ['glyph', 'ember'])
      if (!node.children.some((c) => c.name === want)) bad.push('no ' + want);
    for (const c of node.children) {
      if (c.type !== 'VECTOR' || (c.name !== 'glyph' && c.name !== 'ember')) {
        bad.push('layer ' + c.name);
        continue;
      }
      const weight = await variable((c.boundVariables || {}).strokeWeight);
      if (!weight || weight.name !== 'stroke/medium') bad.push(c.name + ' stroke');
      // Round caps and joins: a butt cap squares the ends and hides a dot drawn as a short stroke.
      if (c.strokeCap !== 'ROUND' || c.strokeJoin !== 'ROUND') bad.push(c.name + ' caps');
      const want = c.name === 'glyph' ? 'icon/default' : 'icon/brand';
      if ((await strokeRole(c)) !== want) bad.push(c.name + ' colour');
      if (c.fills !== figma.mixed && c.fills.some((f) => f.visible !== false))
        bad.push(c.name + ' fill');
    }
    if (bad.length) hit('icon-anatomy', node, bad.join(', '), path);
  };

  // The pair of an icon instance (docs/design/06-icons.md): the ember is `icon/brand`, the
  // glyph's own colour on an orange or a danger surface or when disabled, `text/primary` beside a status.
  const iconPair = async (node, path) => {
    const glyph = await strokeRole(node.children.find((c) => c.name === 'glyph'));
    const ember = await strokeRole(node.children.find((c) => c.name === 'ember'));
    let want = 'icon/brand';
    if (/^text\/(danger|warning|success)$/.test(glyph)) want = 'text/primary';
    else if (/^text\/(on-brand|on-danger|secondary)$/.test(glyph)) want = glyph;
    if (ember !== want) hit('icon-pair', node, glyph + ' + ' + ember, path);
    // In a screen the quiet pair is not used: a swapped icon keeps it by mistake (owner, 2026-12-10).
    // The library's components are what the screens are made of, so it is checked there too; only
    // the icon components themselves, on «Icons», carry it as their default (owner, 2026-12-15).
    if ((fox.screens || figma.currentPage.name !== 'Icons') && glyph === 'icon/default')
      hit('icon-quiet', node, '', path);
  };

  const walk = async (node, ctx) => {
    const path = ctx.path ? ctx.path + ' > ' + node.name : node.name;
    const refs = node.componentPropertyReferences || {};
    if (!node.visible) {
      // A layer may also show by a variable (color/is-dark), not only by a property.
      const wired = refs.visible || (node.boundVariables && node.boundVariables.visible);
      if (ctx.comp && !ctx.inst && !wired) hit('hidden-unwired', node, '', path);
      return;
    }
    const next = { ...ctx, path };
    const modes = Object.values(node.explicitVariableModes || {});
    if (modes.includes(fox.modes.dark)) next.dark = next.onDark = true;
    else if (modes.includes(fox.modes.light)) next.dark = false;

    const root = node.type === 'COMPONENT';
    if (node.type === 'COMPONENT_SET' || (root && !ctx.owner)) next.owner = node.name;
    if (root) {
      next.comp = node;
      next.iconComp = node.name.startsWith('Icon/');
      next.icon = next.iconComp;
      next.disabled = /State=disabled/.test(node.name);
      if (next.iconComp) await iconAnatomy(node, path);
    }
    // A layer the component itself defines, the root of a nested instance included.
    const own = next.comp && !ctx.inst;
    // Inside an instance only what the instance overrides is reported: the rest is its main's.
    const report = !ctx.inst || ctx.over.has(node.id);

    if (node.type === 'INSTANCE') {
      const main = await node.getMainComponentAsync();
      if (!main) hit('instance-no-main', node, '', path);
      else {
        // A screen file builds from the published libraries, so its instances are remote.
        // «Fox Drop · Brand» is the one library a component may take from: the fox, the
        // stickers, the logo, the app icon and the placeholders (docs/design/rules.md).
        const brand = /^(Fox|Sticker|Logo|App icon|Placeholder) \/ /.test(main.name);
        if (main.remote && !fox.screens && !brand) hit('instance-foreign', node, main.name, path);
        // A copy pinned to the light mode inside the dark board (the `light` button tone)
        // still counts as drawn there.
        if (!ctx.comp && !ctx.inst && next.onDark) darkSeen.add(main.id);
        next.icon = main.name.startsWith('Icon/');
        if (!next.icon)
          // A remote main outside a set (a library illustration) has no parent here.
          next.owner =
            main.parent && main.parent.type === 'COMPONENT_SET' ? main.parent.name : main.name;
        if (/State=disabled/.test(main.name)) next.disabled = true;
        const touched = report || node.children.some((c) => ctx.over.has(c.id));
        if (next.icon && touched) await iconPair(node, path);
      }
      if (!ctx.inst) next.over = new Set(node.overrides.map((o) => o.id));
      next.inst = true;
    }

    const bv = node.boundVariables || {};
    for (const bound of Object.values(bv))
      for (const alias of Array.isArray(bound) ? bound : [bound]) await variable(alias);

    const fill = 'fills' in node ? await paints(node, 'fills', path, report) : null;
    const stroke = 'strokes' in node ? await paints(node, 'strokes', path, report) : null;
    if (stroke && report) {
      const weight = await variable(
        bv.strokeWeight || bv.strokeTopWeight || bv.strokeBottomWeight || bv.strokeLeftWeight,
      );
      if (!weight) hit('stroke-unbound', node, String(node.strokeWeight), path);
      else if (next.icon && weight.name !== 'stroke/medium')
        hit('icon-stroke', node, weight.name, path);
    }

    // Contrast: text, icon strokes and outlines against the nearest filled ancestor. A disabled
    // control is exempt (WCAG 1.4.3); the specimen is documentation.
    if (!next.disabled && !specimen) {
      const outside = node.layoutPositioning === 'ABSOLUTE' && node.x < 0;
      const ground = outside ? ctx.outer : ctx.ground;
      if (node.type === 'TEXT') {
        const px = typeof node.fontSize === 'number' ? node.fontSize : 0;
        const bold = node.fontWeight >= 700;
        const kind =
          px >= 24 || (bold && px >= 18.5) ? 'text-large' : bold && px >= 16 ? 'text-bold' : 'text';
        if (fill) pair(kind, fill, ground, node, next);
      } else if (next.icon && node.type === 'VECTOR') {
        if (stroke) pair('icon', stroke, ground, node, next);
      } else if (stroke && !SHAPES.includes(node.type)) {
        pair('outline', stroke, ground, node, next);
      }
    }
    if (fill && node.type !== 'TEXT' && 'children' in node) {
      next.outer = ctx.ground;
      next.ground = fill;
    }

    // A price never wraps away from its currency: a no-break space joins the amount and «ل.س»,
    // in the libraries' samples as on the screens (docs/design/rules.md). A time keeps its ص or م.
    if (node.type === 'TEXT' && /\d[ \t]ل\.س|\d:\d\d[ \t][صم](?=$|[\s.،])/.test(node.characters))
      hit('price-wrap', node, node.characters, path);
    // Nor a section code from its number («CU §8.1», a note card's source).
    if (fox.screens && node.type === 'TEXT' && /[A-Z]{2,}[ \t]§/.test(node.characters))
      hit('code-wrap', node, node.characters.slice(0, 40), path);

    if (!ctx.inst) {
      if (node.type === 'TEXT') {
        if (!node.textStyleId || node.textStyleId === figma.mixed)
          hit('text-no-style', node, '', path);
        if (
          !specimen &&
          node.textAlignHorizontal === 'LEFT' &&
          node.textAutoResize !== 'WIDTH_AND_HEIGHT'
        )
          hit('rtl-text-left', node, '', path);
      }
      if ('opacity' in node && node.opacity !== 1) hit('opacity', node, 'layer', path);
      if (node.effects && node.effects.length && !node.effectStyleId)
        hit('effect-no-style', node, '', path);
      if (/\b(left|right)\b/i.test(node.name)) hit('name-left-right', node, node.name, path);
      if (node.type === 'FRAME' && node.detachedInfo) hit('detached', node, '', path);
      if ((node.type === 'FRAME' || node.type === 'GROUP') && names.has(node.name))
        hit('frame-shadows-component', node, node.name, path);
      if (!next.comp && !specimen && !BOARD.includes(node.type))
        hit('board-loose-shape', node, node.type, path);
    }

    // A block draws nothing of its own: every layer it shows is an instance; a part unique to it
    // is a private `_` component, a free area the slot (owner, 2026-12-13). Its frames only lay
    // the instances out, so a painted frame is a drawing too. The root lays out as well: its
    // surface comes from Card or Pressable card (owner, 2026-12-12).
    if (blockPage && own && node.type !== 'INSTANCE' && !next.owner.startsWith('_')) {
      const painted = (k) =>
        k in node && (node[k] === figma.mixed || node[k].some((p) => p.visible !== false));
      if (!('children' in node)) hit('block-drawn', node, node.type, path);
      else if (painted('fills') || painted('strokes'))
        hit('block-drawn', node, node.type + (root ? ' root paint' : ' paint'), path);
    }

    if (own && !next.iconComp) {
      if (DEFAULT.test(node.name)) hit('name-default', node, node.name, path);
      if (SHAPES.includes(node.type)) hit('loose-vector', node, node.type, path);
      if (node.layoutPositioning === 'ABSOLUTE') hit('absolute', node, node.name, path);
      if (node.type !== 'INSTANCE' && 'layoutMode' in node) {
        if (node.layoutMode === 'NONE') {
          if (node.children.length) hit('no-auto-layout', node, '', path);
        } else {
          const between = node.primaryAxisAlignItems === 'SPACE_BETWEEN';
          for (const k of SPACES) {
            if (!node[k] || bv[k]) continue;
            if (k === 'itemSpacing' && (between || node.children.length < 2)) continue;
            if (k === 'counterAxisSpacing' && node.layoutWrap !== 'WRAP') continue;
            hit('space-unbound', node, k + '=' + node[k], path);
          }
          // A proxy for "the start is on the right": a row wider than its content that packs
          // its children to the left.
          if (
            node.layoutMode === 'HORIZONTAL' &&
            node.primaryAxisAlignItems === 'MIN' &&
            node.layoutSizingHorizontal !== 'HUG' &&
            node.children.length &&
            !node.children.some((c) => c.layoutGrow === 1)
          )
            hit('rtl-pack-left', node, '', path);
        }
      }
      if ('topLeftRadius' in node && node.type !== 'INSTANCE') await radius(node, bv, path);
      if (node.name === 'focus ring') ring(node, path);
      await size(node, bv, path, next.icon, root);
    }

    if ('children' in node) for (const child of node.children) await walk(child, next);
  };

  for (const child of page.children) await walk(child, { path: '', dark: false });

  // A state's note card sits above its screen with room for the screen's name between them,
  // and never overlaps another board (owner, 2026-12-10).
  const boards = page.children.filter((n) => n.type === 'FRAME');
  const meets = (a, b) =>
    a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
  for (const note of boards.filter((n) => n.name.startsWith('note · '))) {
    const path = note.name;
    const screen = boards.find(
      (s) =>
        s !== note && !s.name.startsWith('note · ') && Math.abs(s.x - note.x) < 1 && s.y > note.y,
    );
    if (!screen) hit('note-no-screen', note, '', path);
    else if (screen.y - (note.y + note.height) < 40)
      hit('note-gap', note, 'gap=' + round(screen.y - note.y - note.height), path);
    for (const other of boards)
      if (other !== note && meets(note, other)) hit('note-overlap', note, other.id, path);
  }

  // Meaning only: no pixel, hex, token value, date, TODO or PROPOSAL. A token's name, a quoted
  // label and the licence's name are not values.
  const describe = (node, path) => {
    const text = node.description || '';
    if (!text.trim()) {
      if (!node.name.startsWith('_')) hit('desc-missing', node, '', path);
      return;
    }
    const meaning = text
      .replace(/CC BY 4\.0/g, '')
      .replace(/«[^»]*»/g, '')
      .replace(/\b(color|space|radius|stroke|size|font)\/[\w/-]+/g, '');
    const bad = meaning.match(/\bpx\b|#[0-9a-f]{6}\b|&#?\w+;|TODO|PROPOSAL|\d+(\.\d+)?/i);
    if (bad) hit('desc-content', node, JSON.stringify(bad[0]), path);
  };

  const STATES = ['default', 'pressed', 'focused', 'disabled'];
  const SIZES = ['xs', 'sm', 'md', 'lg', 'xl'];
  const sorted = (name) => name.split(', ').sort().join(', ');

  for (const owner of owners) {
    const path = owner.name;
    describe(owner, path);
    if (owner.type === 'COMPONENT') {
      if (!owner.name.startsWith('_') && !darkSeen.has(owner.id))
        hit('board-missing-dark', owner, '', path);
      continue;
    }
    const defs = owner.componentPropertyDefinitions;
    const axes = Object.entries(defs)
      .filter(([, d]) => d.type === 'VARIANT')
      .map(([k, d]) => [k, d.variantOptions]);

    let combos = [[]];
    for (const [k, options] of axes)
      combos = combos.flatMap((c) => options.map((o) => [...c, k + '=' + o]));
    const have = new Set(owner.children.map((c) => sorted(c.name)));
    const gap = combos.map((c) => c.join(', ')).filter((n) => !have.has(sorted(n)));
    if (gap.length) hit('matrix-gap', owner, gap.length + ': ' + gap.slice(0, 6).join(' ; '), path);

    // One option order everywhere: sizes from small to large; the four shared states, then the
    // set's own.
    for (const [k, options] of axes) {
      const rank = k === 'State' ? STATES : k === 'Size' ? SIZES : null;
      if (!rank) continue;
      let ok = true;
      let last = -1;
      let ownOption = false;
      for (const option of options) {
        const i = rank.indexOf(option);
        if (i === -1) ownOption = true;
        else if (ownOption || i < last) ok = false;
        else last = i;
      }
      const numbers = options.map(Number);
      if (numbers.every((x) => !isNaN(x)) && numbers.some((x, i) => i && x < numbers[i - 1]))
        ok = false;
      if (!ok) hit('option-order', owner, k + ': ' + options.join('|'), path);
    }

    const states = (axes.find(([k]) => k === 'State') || [])[1] || [];
    const interactive = states.includes('pressed') || states.includes('focused');
    const lack = STATES.filter((s) => !states.includes(s));
    if (interactive && lack.length) hit('states-missing', owner, lack.join(','), path);

    // No size jump between the states of one variant.
    const groups = {};
    for (const c of owner.children) {
      const key = c.name
        .split(', ')
        .filter((p) => !p.startsWith('State='))
        .join(', ');
      (groups[key] || (groups[key] = [])).push(c);
    }
    for (const [key, list] of Object.entries(groups)) {
      const dims = new Set(list.map((c) => round(c.width) + 'x' + round(c.height)));
      if (dims.size > 1)
        hit('size-jump', list[0], key + ': ' + [...dims].join(' '), path + ' > ' + key);
    }

    // Every property is used in every variant.
    for (const [k, d] of Object.entries(defs)) {
      if (d.type === 'VARIANT') continue;
      const lost = owner.children.filter(
        (c) => !c.findOne((n) => Object.values(n.componentPropertyReferences || {}).includes(k)),
      );
      if (lost.length) {
        const label = k.split('#')[0];
        hit('prop-unused', owner, label + ' in ' + lost.length, path + ' > ' + label);
      }
    }

    // The stepper's plus sits at the end, the left in the drawing, where the add button sits
    // (rules.md, "Components").
    if (owner.name === 'Quantity stepper')
      for (const c of owner.children)
        if (c.children[0] && c.children[0].name !== 'increase')
          hit('stepper-order', c, c.children[0].name, path + ' > ' + c.name);

    const small = [];
    const undrawn = [];
    for (const c of owner.children) {
      // An error state always says its message, in `text/danger`.
      let said = !/State=error/.test(c.name);
      for (const text of said ? [] : c.findAllWithCriteria({ types: ['TEXT'] })) {
        const paint = text.visible && text.fills !== figma.mixed && text.fills[0];
        const v = paint && (await variable(paint.boundVariables && paint.boundVariables.color));
        if (v && v.name === 'color/text/danger') said = true;
      }
      if (!said) hit('error-no-message', c, '', path + ' > ' + c.name);
      if (interactive && Math.min(c.width, c.height) < 44) small.push(c.name);
      if (!darkSeen.has(c.id)) undrawn.push(c.name);
    }
    if (small.length) hit('target-small', owner, small.length + ' under 44', path);
    if (undrawn.length)
      hit(
        'board-missing-dark',
        owner,
        undrawn.length + ': ' + undrawn.slice(0, 4).join(' ; '),
        path,
      );
  }

  // A component on the bare page stands on the canvas.
  const canvas = [...vars.values()].find((v) => v && v.name === 'color/bg/canvas');
  for (const [kind, fg, node, ctx] of bare) {
    if (!canvas) {
      found['contrast-no-ground'] = { n: bare.length, ids: [] };
      break;
    }
    const rgb = canvas.resolveForConsumer(node).value;
    pair(kind, fg, { name: canvas.name, rgb }, node, ctx);
  }
  const THRESHOLD = { text: 4.5, 'text-bold': 4.5, 'text-large': 3, icon: 3, outline: 3 };
  for (const [key, entry] of pairs) {
    const [kind, fg, ground, , owner] = key.split(' | ');
    if (entry.r >= THRESHOLD[kind]) continue;
    const rule = fox.contrastAllow.find(
      (a) => a[0].test(kind + ' ' + fg) && a[1].test(ground) && a[2].test(owner),
    );
    if (rule) {
      const label = 'contrast: ' + rule[3];
      allowed[label] = (allowed[label] || 0) + entry.n;
      continue;
    }
    const bag = found.contrast || (found.contrast = { n: 0, ids: [] });
    bag.n++;
    bag.ids.push(entry.id + ' ' + key + ' = ' + entry.r.toFixed(2) + ' (' + entry.n + ')');
  }

  const total = Object.values(found).reduce((sum, bag) => sum + bag.n, 0);
  return { page: page.name, total, found, allowed, usedVars: [...used].sort() };
};

// The variables and text styles of «Fox Drop · Tokens». `used` is the union of the `usedVars`
// of every page of «Fox Drop · Components»: without it a colour or a scale step that no
// component uses cannot be told from one that is used.
fox.lintVariables = async function (used) {
  const found = {};
  const allowed = {};
  const hit = (check, note) => {
    const rule = fox.allow.find((a) => a[0].test(check) && a[1].test(note));
    if (rule) allowed[check + ': ' + rule[2]] = note;
    else (found[check] || (found[check] = [])).push(note);
  };
  const collections = await figma.variables.getLocalVariableCollectionsAsync();
  const all = await figma.variables.getLocalVariablesAsync();
  const byId = new Map(all.map((v) => [v.id, v]));
  const referenced = new Set();
  const values = new Map();

  for (const collection of collections) {
    for (const id of collection.variableIds) {
      const v = byId.get(id);
      for (const mode of collection.modes) {
        const value = v.valuesByMode[mode.modeId];
        if (value === undefined) hit('var-mode-missing', v.name + ' ' + mode.name);
        else if (value.type === 'VARIABLE_ALIAS') referenced.add(value.id);
        else if (collection.name === 'Color') hit('var-copied-value', v.name + ' ' + mode.name);
        else if (collection.name === 'Palette') {
          const key = JSON.stringify(value);
          if (values.has(key)) hit('var-duplicate', v.name + ' = ' + values.get(key));
          else values.set(key, v.name);
        }
      }
      // The palette is hidden from every picker; every other variable names its scopes.
      const scoped = v.scopes.length > 0 && !v.scopes.includes('ALL_SCOPES');
      if (collection.name === 'Palette' ? v.scopes.length > 0 : !scoped) hit('var-scope', v.name);
      for (const platform of ['WEB', 'ANDROID', 'iOS'])
        if (!v.codeSyntax[platform]) hit('var-code-syntax', v.name + ' ' + platform);
    }
  }

  for (const style of await figma.getLocalTextStylesAsync()) {
    const bound = style.boundVariables || {};
    for (const key of ['fontFamily', 'fontSize', 'lineHeight'])
      if (!bound[key]) hit('style-unbound', style.name + ' ' + key);
    if (!bound.fontWeight && !bound.fontStyle) hit('style-unbound', style.name + ' fontWeight');
    for (const alias of Object.values(bound)) if (alias && alias.id) referenced.add(alias.id);
  }

  const usedNames = new Set(used || []);
  for (const v of all) {
    if (referenced.has(v.id) || usedNames.has(v.name)) continue;
    if (used || v.name.startsWith('palette/') || v.name.startsWith('font/'))
      hit('var-orphan', v.name);
  }

  const total = Object.values(found).reduce((sum, list) => sum + list.length, 0);
  return { variables: all.length, total, found, allowed };
};
