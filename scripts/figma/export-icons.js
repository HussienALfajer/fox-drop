/* global fox, figma */
// The line icons of «Fox Drop · Components» (docs/design/06-icons.md), for packages/design-tokens.
// Read-only. Run after prelude.js, in «Fox Drop · Components»:
//
//   return await fox.exportIcons();
//
// Each `Icon/<name>` component gives the SVG path data of its `glyph` and `ember` layers in the
// 24 grid: a layer's path data is in its own frame, so every point is moved by the layer's
// transform here, and the result needs no transform. Save the result as it is in one JSON file of
// a folder outside the repository, with the token results or apart, then run
// `node scripts/figma/save-tokens.mjs <folder>`: it writes packages/design-tokens/tokens/icons.json.

fox.exportIcons = async function () {
  const page = figma.root.children.find((each) => each.name === 'Icons');
  if (!page) return { pageNotFound: 'Icons' };
  await figma.setCurrentPageAsync(page);

  const round = (n) => Math.round(n * 1000) / 1000;
  // `M 0 1 L 16 1` in the layer's frame -> the same commands in the component's frame.
  const moved = (data, [[a, c, e], [b, d, f]]) => {
    const tokens = data.trim().split(/[\s,]+/);
    const out = [];
    let i = 0;
    while (i < tokens.length) {
      const command = tokens[i++];
      if (!/^[MLCQZ]$/.test(command)) return { error: `unknown command ${command}` };
      out.push(command);
      const points = { M: 1, L: 1, C: 3, Q: 2, Z: 0 }[command];
      for (let p = 0; p < points; p++) {
        const x = Number(tokens[i++]);
        const y = Number(tokens[i++]);
        out.push(String(round(a * x + c * y + e)), String(round(b * x + d * y + f)));
      }
    }
    return out.join(' ');
  };

  const icons = [];
  const problems = [];
  for (const component of page.findAll(
    (node) => node.type === 'COMPONENT' && node.name.startsWith('Icon/'),
  )) {
    const name = component.name.slice('Icon/'.length);
    if (component.width !== 24 || component.height !== 24) problems.push(`${name}: not 24 × 24`);
    const layers = {};
    for (const child of component.children) {
      if (child.type !== 'VECTOR') {
        problems.push(`${name}/${child.name}: a ${child.type}, not a vector`);
        continue;
      }
      if (child.fills.length > 0) problems.push(`${name}/${child.name}: has a fill`);
      const paths = child.vectorPaths.map((path) => moved(path.data, child.relativeTransform));
      const bad = paths.find((path) => typeof path !== 'string');
      if (bad) problems.push(`${name}/${child.name}: ${bad.error}`);
      else layers[child.name] = paths.join(' ');
    }
    const names = Object.keys(layers).sort().join(',');
    if (names !== 'ember,glyph') problems.push(`${name}: layers ${names}, not ember and glyph`);
    icons.push({ name, glyph: layers.glyph, ember: layers.ember });
  }
  return fox.pack({ icons, problems });
};
