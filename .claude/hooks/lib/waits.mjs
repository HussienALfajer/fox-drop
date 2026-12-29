// How long a shell command may hold the session up. Between 2026-12-19 and 2026-12-29 the sessions
// spent 14 hours in loops that asked every few seconds whether something had ended, though a
// command in the background tells it by itself. A short retry is fine, so what counts is the
// longest a command could wait, not that it waits.
import { stripPayload } from './policy.mjs';

/** The longest wait, in seconds, that a command may do in front of the session. */
const LIMIT = 30;
/** What the shell tools stop a command after when it sets no `timeout`. */
const TOOL_TIMEOUT_MS = 120_000;
/** For a list whose length the command does not show (`$(ls)`, `*.png`, `while read`). */
const UNKNOWN_TURNS = 10;

const UNITS = { m: 60, h: 3600, d: 86_400 };
const PAUSE = /(?<![\w./$-])sleep\s+(Infinity|\d*\.?\d+)([smhd]?)(?![\w.])/g;

/** Every pause of a command without loops, one after another. */
const sum = (text) =>
  [...text.matchAll(PAUSE)].reduce((all, [, n, unit]) => all + Number(n) * (UNITS[unit] ?? 1), 0);

const pause = (seconds) => ` sleep ${seconds} `;
const repeated = (turns, body) => pause(sum(body) && turns * sum(body));

const range = (from, to) => Math.abs(to - from) + 1;

/** How many words a `for` goes through. */
function listed(list) {
  let turns = 0;
  const rest = list
    .replace(/(?:\$\(|`)\s*seq\s+(\d+)(?:\s+(\d+))?\s*[)`]/g, (_, from, to) => {
      turns += to ? range(from, to) : Number(from);
      return ' ';
    })
    .replace(/\{(\d+)\.\.(\d+)\}/g, (_, from, to) => {
      turns += range(from, to);
      return ' ';
    })
    .replace(/\$\([^)]*\)|`[^`]*`/g, ' * ');
  for (const word of rest.split(/\s+/).filter(Boolean))
    turns += /[$*?]/.test(word) ? UNKNOWN_TURNS : 1;
  return turns;
}

/** Whether a loop adds to this variable at each turn: `n++`, `n+=1`, `n=$((n+1))`, `n=$(expr …)`. */
const counts = (text, name) =>
  new RegExp(
    String.raw`\b${name}(?:\+\+|\s*\+=|=\$\(\(\s*\$?\{?${name}\}?\s*\+|=(?:\$\(|${'`'})\s*expr\b[^)\n]*\+)|\+\+${name}\b`,
  ).test(text);

/**
 * How often a loop that ends on a condition can turn: up to the number it counts to. A number
 * that what it asks for is compared with (`"$(gh run list | wc -l)" -ge 1`) sets no end.
 */
function until(text) {
  const limits = [
    ...text.matchAll(/\$(?:\(\()?\{?(\w+)(?:\+\+)?[)}"']*\s+-(?:ge|gt|le|lt|eq)\s+(\d+)/gi),
    ...text.matchAll(/\b(\w+)(?:\+\+)?\s*[<>]=?\s*(\d+)/g),
  ].flatMap(([, name, n]) => (counts(text, name) ? Number(n) : []));
  if (limits.length > 0) return Math.max(...limits);
  return /^\s*while\s+(?:IFS=\S*\s+)?read\b/.test(text) ? UNKNOWN_TURNS : Infinity;
}

// Each finds a loop that holds no other loop, and says how long it may take.
const LOOPS = [
  // Bash.
  [
    /\bfor\s*\(\(([\s\S]*?)\)\)[;\s]*do\b((?:(?!\b(?:do|done)\b)[\s\S])*)\bdone\b/,
    (_, head, body) => repeated(until(`((${head}`), body),
  ],
  [
    /\bfor\s+\w+\s+in\b([^;\n]*)[;\s]+do\b((?:(?!\b(?:do|done)\b)[\s\S])*)\bdone\b/,
    (_, list, body) => repeated(listed(list), body),
  ],
  [
    /\b(?:while|until)\b(?:(?!\b(?:do|done)\b)[\s\S])*[;\n]\s*do\b(?:(?!\b(?:do|done)\b)[\s\S])*\bdone\b/,
    (loop) => repeated(until(loop), loop),
  ],
  // PowerShell.
  [
    /(\d+)\.\.(\d+)\s*\|\s*(?:ForEach-Object|foreach|%)\s*\{([^{}]*)\}/i,
    (_, from, to, body) => repeated(range(from, to), body),
  ],
  [
    /\bforeach\s*\(([^{}]*?)\)\s*\{([^{}]*)\}/i,
    (_, list, body) => {
      const counted = /(\d+)\.\.(\d+)/.exec(list);
      return repeated(counted ? range(counted[1], counted[2]) : UNKNOWN_TURNS, body);
    },
  ],
  [/\bdo\s*\{[^{}]*\}\s*(?:while|until)\b[^;\n]*/i, (loop) => repeated(until(loop), loop)],
  [/\b(?:while|for)\s*\([^{}]*?\)\s*\{[^{}]*\}/i, (loop) => repeated(until(loop), loop)],
  // Any other block, once nothing in it is a loop.
  [/\{([^{}]*)\}/, (_, body) => ` ${body} `],
];

// What goes on until something else ends: a program with its words, and what makes it follow.
const FOLLOWER =
  /(?<![\w./$-])(?:tail|Get-Content|gc|docker(?:-compose)?|gh)(?=[^\S\n])[^;&|\n(){}]*/gi;
const FOLLOWS = [
  /^tail\s(?:.*\s)?(?:-[a-z0-9]*f|--follow\S*)(?=\s|$)/i,
  /^(?:Get-Content|gc)\s.*\s-Wait\b/i,
  /^docker\S*(?:\s.*)?\slogs\s(?:.*\s)?(?:-f|--follow)(?=\s|$)/,
  /^gh\s+run\s+watch\b|^gh\s.*\s--watch\b/,
];

const SHELL = /\b(?:bash|sh|zsh|pwsh|powershell)(?:\.exe)?\s[^;&|\n"']*$/i;

/** The longest a command could wait, in seconds: Infinity when nothing in it sets an end. */
export function longestWait(command) {
  let text = stripPayload(command)
    // A quoted text is no command, unless a shell is started with it.
    .replace(/"[^"]*"|'[^']*'/g, (quoted, at, whole) => {
      if (SHELL.test(whole.slice(Math.max(0, at - 200), at)))
        return pause(longestWait(quoted.slice(1, -1)));
      return /[\s;&|`(]/.test(quoted) ? 'Q' : quoted;
    })
    // The word anywhere but where a command starts, as in `grep -q done x.log`, ends no loop.
    .replace(/\bdone\b(?<!(?:^|[;\n&|)}]|\b(?:fi|done|esac)\s)\s*done)/g, 'Q')
    .replace(/\d*>&\d|&>/g, '>')
    .replace(/\bStart-Sleep\s+(?:-(\w+)\s+)?(\d*\.?\d+)/gi, (_, unit, n) =>
      pause(/^m/i.test(unit ?? '') ? n / 1000 : Number(n)),
    )
    .replace(/(?<![\w./$-])sleep\s+["']?\$\S+/g, pause(1))
    .replace(FOLLOWER, (run) => (FOLLOWS.some((each) => each.test(run)) ? pause(Infinity) : run))
    .replace(/\btimeout\s+(?:-\S+\s+)*(\d*\.?\d+)([smhd]?)\s+([^;&|\n]*)/g, (_, n, unit, rest) =>
      pause(Math.min(n * (UNITS[unit] ?? 1), sum(rest))),
    )
    // What runs beside the rest.
    .replace(/\([^()]*\)\s*&(?!&)/g, ' ')
    .replace(/(?<![\w./$-])sleep\s+\S+\s*&(?!&)/g, ' ');
  for (let found = true; found;) {
    found = false;
    for (const [loop, wait] of LOOPS) {
      if (!loop.test(text)) continue;
      text = text.replace(loop, wait);
      found = true;
      break;
    }
  }
  return sum(text);
}

/** @returns {string | null} why a call of a shell tool waits too long in front of the session */
export function checkWait({ command, run_in_background: beside, timeout = TOOL_TIMEOUT_MS }) {
  if (beside) return null;
  const wait = Math.min(longestWait(command), timeout / 1000);
  if (wait <= LIMIT) return null;
  return (
    `This may wait ${Math.round(wait)} s in front of the session (${LIMIT} s at most), and nothing else is done meanwhile. ` +
    'Start the slow command itself with run_in_background: true, without a loop: you are told when it ends. ' +
    'For something no command of yours ends (a server that starts, a run on GitHub), send this same line with run_in_background: true. ' +
    'Then go on with other work.'
  );
}
