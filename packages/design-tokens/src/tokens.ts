// Reads the DTCG 2025.10 token files and resolves one theme: a surface in a
// mode. A theme stacks the four files the same way for every surface:
// primitive, shared semantic, the surface's semantic file for the mode, then
// the components, whose aliases resolve in that surface and mode.
import { readdirSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const SURFACES = ['customer', 'restaurant', 'captain', 'admin'] as const;
export const MODES = ['light', 'dark'] as const;
export type Surface = (typeof SURFACES)[number];
export type Mode = (typeof MODES)[number];

export const TOKENS_DIR = fileURLToPath(new URL('../tokens/', import.meta.url));

type Tree = { [key: string]: unknown };
export type Token = { path: string; type: string; value: unknown; description?: string };
export type Theme = { surface: Surface; mode: Mode; tokens: Map<string, Token> };

const readJson = (file: string) => JSON.parse(readFileSync(file, 'utf8')) as Tree;

export function loadTokenFiles(dir = TOKENS_DIR) {
  const semanticDir = path.join(dir, 'semantic');
  const semantic: Record<string, Tree> = {};
  for (const file of readdirSync(semanticDir).sort()) {
    const name = file.replace(/\.tokens\.json$/, '');
    if (name !== 'shared') semantic[name] = readJson(path.join(semanticDir, file));
  }
  return {
    primitive: readJson(path.join(dir, 'primitive.tokens.json')),
    shared: readJson(path.join(semanticDir, 'shared.tokens.json')),
    component: readJson(path.join(dir, 'component.tokens.json')),
    semantic,
  };
}

/** Every token of a tree by its dotted path; `$type` is inherited from the groups. */
export function flatten(tree: Tree, prefix = '', inherited?: string): Map<string, Token> {
  const out = new Map<string, Token>();
  const groupType = typeof tree.$type === 'string' ? tree.$type : inherited;
  for (const [key, child] of Object.entries(tree)) {
    if (key.startsWith('$') || typeof child !== 'object' || child === null) continue;
    const node = child as Tree;
    const tokenPath = prefix ? `${prefix}.${key}` : key;
    if ('$value' in node) {
      const type = typeof node.$type === 'string' ? node.$type : groupType;
      if (!type) throw new Error(`${tokenPath} has no $type`);
      const token: Token = { path: tokenPath, type, value: node.$value };
      if (typeof node.$description === 'string') token.description = node.$description;
      out.set(tokenPath, token);
    } else {
      for (const [p, t] of flatten(node, tokenPath, groupType)) out.set(p, t);
    }
  }
  return out;
}

const ALIAS = /^\{([^{}]+)\}$/;

/** The flat tokens of one theme, every alias replaced by the value it names. */
export function resolveTheme(surface: Surface, mode: Mode, files = loadTokenFiles()) {
  const semantic = files.semantic[`${surface}.${mode}`];
  if (!semantic) throw new Error(`no semantic file for ${surface}.${mode}`);
  const raw = new Map<string, Token>();
  for (const tree of [files.primitive, files.shared, semantic, files.component])
    for (const [p, token] of flatten(tree)) {
      if (raw.has(p)) throw new Error(`${p} is defined twice in ${surface}.${mode}`);
      raw.set(p, token);
    }

  const resolved = new Map<string, Token>();
  const resolveValue = (value: unknown, from: string, seen: string[]): unknown => {
    if (typeof value === 'string') {
      const match = ALIAS.exec(value);
      if (!match) return value;
      return resolveToken(match[1]!, from, seen).value;
    }
    if (Array.isArray(value)) return value.map((each) => resolveValue(each, from, seen));
    if (typeof value === 'object' && value !== null)
      return Object.fromEntries(
        Object.entries(value).map(([k, v]) => [k, resolveValue(v, from, seen)]),
      );
    return value;
  };
  const resolveToken = (target: string, from: string, seen: string[]): Token => {
    const done = resolved.get(target);
    if (done) return done;
    if (seen.includes(target)) throw new Error(`alias cycle: ${[...seen, target].join(' -> ')}`);
    const token = raw.get(target);
    if (!token) throw new Error(`${from} points to ${target}, which does not exist`);
    const value = resolveValue(token.value, target, [...seen, target]);
    const result = { ...token, value };
    resolved.set(target, result);
    return result;
  };

  for (const [p, token] of raw) {
    const match = typeof token.value === 'string' ? ALIAS.exec(token.value) : null;
    if (match) {
      const target = resolveToken(match[1]!, p, [p]);
      if (target.type !== token.type)
        throw new Error(`${p} (${token.type}) points to ${target.path} (${target.type})`);
    }
    resolveToken(p, p, []);
  }
  return resolved;
}
