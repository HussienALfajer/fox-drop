/* global fox, figma */
// The data of docs/design/registry.json, read from Figma. Read-only. Run after prelude.js:
//
//   return await fox.registry('<page id>');   in «Fox Drop · Components», one page per call
//   return await fox.registryTokens();        in «Fox Drop · Tokens»
//   return await fox.usage('<page id>', '<app>');  in an app's file, one screen page per call
//
// Save each result as it is in one JSON file of a folder outside the repository, then run
// `node scripts/figma/build-registry.mjs <folder>`: it checks every file's checksum and writes
// the registry. Nothing in the registry is typed by hand but `status` and `code`.

fox.registry = async function (pageId) {
  figma.skipInvisibleInstanceChildren = false;
  const page = await figma.getNodeByIdAsync(pageId);
  if (!page || page.type !== 'PAGE') return { pageNotFound: pageId };
  await figma.setCurrentPageAsync(page);

  const components = [];
  for (const node of page.findAllWithCriteria({ types: ['COMPONENT_SET', 'COMPONENT'] })) {
    if (node.parent.type === 'COMPONENT_SET') continue;

    const properties = {};
    for (const [key, def] of Object.entries(node.componentPropertyDefinitions)) {
      const name = key.split('#')[0];
      properties[name] = def.type === 'VARIANT' ? def.variantOptions : def.type.toLowerCase();
    }

    // The components nested directly in this one, and whether it draws anything of its own:
    // a block is made of other components' instances only (an icon or a placeholder alone does not
    // make one). A painted frame is a drawing too, the root's included: a block's surface is an
    // instance of a card (rules.md, owner, 2026-12-12).
    const nested = new Set();
    let drawn = false;
    const painted = (layer, k) =>
      k in layer && (layer[k] === figma.mixed || layer[k].some((paint) => paint.visible !== false));
    const visit = async (layer) => {
      if (layer.type === 'INSTANCE') {
        const main = await layer.getMainComponentAsync();
        if (!main) return;
        const owner = main.parent && main.parent.type === 'COMPONENT_SET' ? main.parent : main;
        if (owner.id !== node.id) nested.add(owner.name);
        return;
      }
      // A component set's own frame is the canvas that holds its variants, not a drawing.
      if (!('children' in layer)) drawn = true;
      else if (
        layer.type !== 'COMPONENT_SET' &&
        (painted(layer, 'fills') || painted(layer, 'strokes'))
      )
        drawn = true;
      if ('children' in layer) for (const child of layer.children) await visit(child);
    };
    await visit(node);

    // An icon or a brand placeholder picture is artwork, not a component the block is made of.
    // A block's own private parts count: a block may be made of them alone (Bottom bar).
    const composed = [...nested].some(
      (n) => !n.startsWith('Icon/') && !n.startsWith('Placeholder / '),
    );
    components.push({
      name: node.name,
      kind: node.name.startsWith('_') ? 'private' : composed && !drawn ? 'block' : 'core',
      page: page.name,
      id: node.id,
      key: node.key,
      variants: node.type === 'COMPONENT_SET' ? node.children.length : 1,
      properties,
      nested: [...nested].sort(),
    });
  }
  return fox.pack({ components });
};

// The library components placed directly on one screen page of an app's file (the customer
// app's file, one page per screen): the source of each component's `usedIn` in the registry.
// A component nested inside another counts for its owner only.
fox.usage = async function (pageId, app) {
  figma.skipInvisibleInstanceChildren = false;
  const page = await figma.getNodeByIdAsync(pageId);
  if (!page || page.type !== 'PAGE') return { pageNotFound: pageId };
  await figma.setCurrentPageAsync(page);

  const used = new Set();
  const visit = async (layer) => {
    if (layer.type === 'INSTANCE') {
      const main = await layer.getMainComponentAsync();
      if (main)
        used.add(
          main.parent && main.parent.type === 'COMPONENT_SET' ? main.parent.name : main.name,
        );
      return;
    }
    if ('children' in layer) for (const child of layer.children) await visit(child);
  };
  for (const child of page.children) await visit(child);
  return fox.pack({ usage: { screen: `${app}/${page.name}`, components: [...used].sort() } });
};

fox.registryTokens = async function () {
  const collections = {};
  const all = await figma.variables.getLocalVariablesAsync();
  for (const collection of await figma.variables.getLocalVariableCollectionsAsync()) {
    const variables = {};
    for (const v of all) if (v.variableCollectionId === collection.id) variables[v.name] = v.key;
    collections[collection.name] = {
      key: collection.key,
      modes: collection.modes.map((mode) => mode.name),
      variables,
    };
  }
  const textStyles = {};
  for (const style of await figma.getLocalTextStylesAsync()) textStyles[style.name] = style.key;
  return fox.pack({ collections, textStyles });
};
