/* The colours of the owner's Figma file «Fox Drop · Tokens», read on 2026-12-23: values and roles only, no layout.
   One direction, by day and by night: a restaurant's light colour comes from its main cuisine, and orange is for actions only.
   Loaded after mix.js; its two entries replace those. */
/* global window, D, art, first, mixHome, mixStage, shared */

/* The scooter's seat, handlebar and tyres are nearly black: on the dark plate they take the secondary text colour. */
const nightArt = (k) => (k === 'scooter' ? art(k).replaceAll('#14221e', '#b8b2a6') : art(k));

/* The order screen takes the restaurant's colour, and turns to the colour of success at the end. */
const figmaStage = (bits, draw) => mixStage((r) => `var(--t-${r.tone})`, 'var(--ok-bg)', bits, draw);
const figmaBase = { ...shared, sample: ['sh', { s1: 1, s2: 1 }], home: mixHome(false), rest: first.rest };
D.splice(
  0,
  D.length,
  { ...figmaBase, name: 'ألوان فيجما، نهار', key: 'figma-day', cls: 'd1 mx fg', stage: figmaStage(['#ff6e31', '#03428e', '#5cc98a']) },
  { ...figmaBase, name: 'ألوان فيجما، ليل', key: 'figma-night', cls: 'd1 mx fg fg-n', stage: figmaStage(['#ff6e31', '#fffaed', '#5cc98a'], nightArt) },
);
window.MIX_NOTES = D.map(() => ({ pg: '#fffaed', ink: '#03428e', sw: [], idea: '', move: '', weak: '' }));
