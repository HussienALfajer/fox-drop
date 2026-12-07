/* global fox, figma */
// The variables and text styles of «Fox Drop · Tokens», for packages/design-tokens. Read-only.
// Run after prelude.js, in «Fox Drop · Tokens», one call per line (one result is too big for the
// connector):
//
//   return await fox.exportTokens();              the collections' names and the text styles
//   return await fox.exportTokens('<collection>');  the variables of one collection
//
// Save each result as it is in one JSON file of a folder outside the repository, then run
// `node scripts/figma/save-tokens.mjs <folder>`: it checks every checksum, that every collection
// is there, and writes the DTCG files.

fox.exportTokens = async function (collectionName) {
  const collections = await figma.variables.getLocalVariableCollectionsAsync();
  const all = await figma.variables.getLocalVariablesAsync();
  const byId = new Map(all.map((v) => [v.id, v]));
  const nameOf = new Map(collections.map((c) => [c.id, c.name]));

  // A reference to another variable is kept as one: `<collection>/<name>`.
  const ref = (id) => {
    const target = byId.get(id);
    return target ? `${nameOf.get(target.variableCollectionId)}/${target.name}` : `missing:${id}`;
  };

  if (collectionName === undefined) {
    const textStyles = [];
    for (const style of await figma.getLocalTextStylesAsync()) {
      const bound = {};
      for (const [field, alias] of Object.entries(style.boundVariables ?? {})) {
        bound[field] = ref(alias.id);
      }
      textStyles.push({
        name: style.name,
        description: style.description,
        fontName: style.fontName,
        fontSize: style.fontSize,
        lineHeight: style.lineHeight,
        letterSpacing: style.letterSpacing,
        textDecoration: style.textDecoration,
        textDecorationOffset: style.textDecorationOffset ?? null,
        textDecorationThickness: style.textDecorationThickness ?? null,
        textDecorationSkipInk: style.textDecorationSkipInk ?? null,
        bound,
      });
    }
    return fox.pack({ collections: collections.map((c) => c.name), textStyles });
  }

  const collection = collections.find((c) => c.name === collectionName);
  if (!collection) return { collectionNotFound: collectionName };
  const modeName = new Map(collection.modes.map((mode) => [mode.modeId, mode.name]));
  const hex = (n) =>
    Math.round(n * 255)
      .toString(16)
      .padStart(2, '0');
  // An alias is `{ alias: '<collection>/<name>' }`; a colour is #RRGGBB (#RRGGBBAA below 1).
  const value = (raw) => {
    if (raw && typeof raw === 'object' && raw.type === 'VARIABLE_ALIAS')
      return { alias: ref(raw.id) };
    if (raw && typeof raw === 'object' && 'r' in raw) {
      const alpha = raw.a === undefined || raw.a === 1 ? '' : hex(raw.a);
      return `#${hex(raw.r)}${hex(raw.g)}${hex(raw.b)}${alpha}`.toUpperCase();
    }
    return raw;
  };

  const variables = [];
  for (const v of all) {
    if (v.variableCollectionId !== collection.id) continue;
    const values = {};
    for (const [modeId, raw] of Object.entries(v.valuesByMode)) {
      values[modeName.get(modeId)] = value(raw);
    }
    variables.push({
      name: v.name,
      type: v.resolvedType,
      scopes: [...v.scopes].sort(),
      codeSyntax: { ...v.codeSyntax },
      values,
    });
  }
  return fox.pack({
    collection: collection.name,
    modes: collection.modes.map((mode) => mode.name),
    variables,
  });
};
