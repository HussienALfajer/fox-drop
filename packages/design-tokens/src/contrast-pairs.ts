// Every text and ground pair the screens may use, checked in every theme
// (tokens.test.ts). A new text colour needs its pairs here, or that test fails.
// WCAG 2.2: 4.5:1 for text (1.4.3), 3:1 for control edges (1.4.11).
export type Pair = { fg: string; bg: string; min: 4.5 | 3 };

const TEXT = 4.5;
const UI = 3;
const GROUNDS = ['color.bg.canvas', 'color.bg.surface', 'color.bg.surface-subtle'];
// Green and amber text reach only 4.44:1 on the recessed ground #F5F1E6, so
// status text sits on the canvas, a surface or its own tint, never recessed.
const STATUS_GROUNDS = ['color.bg.canvas', 'color.bg.surface'];
const on = (fg: string, grounds: string[], min: Pair['min'] = TEXT) =>
  grounds.map((bg) => ({ fg, bg, min }));

export const CONTRAST_PAIRS: Pair[] = [
  ...on('color.text.primary', GROUNDS),
  ...on('color.text.secondary', GROUNDS),
  ...on('color.text.brand', GROUNDS),
  ...on('color.text.action', ['color.bg.canvas', 'color.bg.surface']),
  ...on('color.text.danger', STATUS_GROUNDS),
  ...on('color.text.success', [...STATUS_GROUNDS, 'color.bg.success-subtle']),
  ...on('color.text.warning', STATUS_GROUNDS),
  ...on('color.text.info', [...STATUS_GROUNDS, 'color.bg.info-subtle']),
  ...on('color.text.action-strong', ['color.bg.action-subtle']),
  ...on('color.text.on-chrome', ['color.bg.chrome']),
  ...on('color.text.on-brand', ['color.bg.brand']),
  ...on('color.text.on-brand-secondary', ['color.bg.brand']),
  ...on('color.text.on-accent', ['color.bg.accent']),
  ...on('color.text.on-action', ['color.bg.action']),
  ...on('color.text.on-status', [
    'color.stage.new',
    'color.stage.preparing',
    'color.stage.ready',
    'color.stage.with-captain',
    'color.stage.arrived',
    'color.stage.late',
    'color.severity.critical',
    'color.severity.warning',
  ]),
  ...on('color.border.strong', ['color.bg.canvas', 'color.bg.surface'], UI),
  // The customer's bead-chain navigation: icons, held to the text minimum.
  { fg: 'nav.bead-foreground', bg: 'nav.bead-background', min: TEXT },
  { fg: 'nav.bead-foreground-selected', bg: 'nav.bead-background-selected', min: TEXT },
  // The ivory beads are shapes on the blue chain, held to the control-edge minimum.
  { fg: 'nav.bead-background', bg: 'nav.chain-background', min: UI },
];

/**
 * The owner's orange exception (00-framing.md, 2026-12-05): the brand orange
 * #FF6E31 stays where the identity shows, white on it and it on light grounds,
 * with text at least 15 Bold and never the only sign of a state. A pair here
 * may fall below its minimum only where one side is that orange.
 */
export const ORANGE_EXCEPTION = [
  { fg: 'color.text.on-accent', bg: 'color.bg.accent' },
  { fg: 'color.text.on-action', bg: 'color.bg.action' },
  { fg: 'color.text.on-status', bg: 'color.stage.new' },
  { fg: 'color.text.action', bg: 'color.bg.canvas' },
  { fg: 'color.text.action', bg: 'color.bg.surface' },
  { fg: 'nav.bead-foreground-selected', bg: 'nav.bead-background-selected' },
];

/** The component type styles whose text may sit on orange: at least 15 Bold. */
export const ORANGE_TEXT_STYLES = ['button.main.text', 'stage-header.text'];

/** White on orange is 2.79:1 and orange on ivory 2.68:1; nothing may go lower. */
export const ORANGE_EXCEPTION_FLOOR = 2.6;
