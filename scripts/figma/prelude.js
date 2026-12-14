// Prelude of the Figma scripts (docs/design/README.md, "Method"). The scripts in this folder are
// not run by Node: their text is passed to the Figma connector's `use_figma` tool, which runs it
// in the file through the Plugin API. One call is this prelude, then one script, then one line:
//
//   <prelude.js> <lint.js>      return await fox.lint('<page id>');
//   <prelude.js> <lint.js>      return await fox.lintVariables([<variable names used>]);
//   <prelude.js> <registry.js>  return await fox.registry('<page id>');
//   <prelude.js> <registry.js>  return await fox.registryTokens();
//   <prelude.js> <registry.js>  return await fox.usage('<page id>', '<app>');   in an app's file
//   <prelude.js> <export-tokens.js>  return await fox.exportTokens();   then each collection
//
// One page per call (the connector loads one page at a time). Every script only reads Figma.

const fox = {
  files: {
    tokens: 'LCy5hh5ij5U7tRqkfbOXRz', // «Fox Drop · Tokens»
    components: 'vKMlX1o9BY9AF6Rc4AKvKT', // «Fox Drop · Components»
    brand: 'Sk9IduuewVM04FOhupuHzn', // «Fox Drop · Brand»
  },
  // The mode ids of the collection `Color`.
  modes: { light: '58:1', dark: '58:2' },
  // How many node ids one check returns; its count is always complete.
  cap: 25,
};

// A checksum of a result, so that a copy of it on disk can be proved whole
// (scripts/figma/build-registry.mjs).
fox.pack = function (data) {
  const text = JSON.stringify(data);
  let sum = 5381;
  for (let i = 0; i < text.length; i++) sum = (sum * 33 + text.charCodeAt(i)) % 4294967296;
  return { sum, data };
};
