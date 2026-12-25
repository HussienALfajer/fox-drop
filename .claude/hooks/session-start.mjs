#!/usr/bin/env node
// SessionStart: puts the pinned Dart and Flutter (`.fvm/flutter_sdk`, the main checkout's in a
// worktree) first on PATH for every later Bash command of the session, through the file Claude
// Code names in CLAUDE_ENV_FILE (it runs that file before each Bash command). PowerShell commands
// never get it: Claude Code passes no PATH-like value to them on Windows, so the shell guard
// asks them for the prefix instead (lib/policy.mjs, checkPinnedSdk). Never blocks.
//
// A cloud session has its tools in one folder (`scripts/cloud-setup.sh`), and a fresh checkout there
// has no link to them yet: the hook sends Claude to `foxdrop-start`, which makes it.
import { appendFileSync, existsSync } from 'node:fs';

import { pinnedFlutterBin } from '../../scripts/verify-support.mjs';
import { projectDir, readEvent } from './lib/io.mjs';
import { cloudPathExport, pathExport } from './lib/sdk.mjs';

const event = await readEvent();
const root = projectDir(event);
const bin = pinnedFlutterBin(root);
const tools = process.env.FOXDROP_TOOLS ?? '/opt/foxdrop'; // named by the hook's test only
const cloud = existsSync(tools);
if (!bin) {
  process.stdout.write(
    JSON.stringify({
      hookSpecificOutput: {
        hookEventName: 'SessionStart',
        additionalContext: cloud
          ? 'This is a cloud session and its checkout is not ready: run `foxdrop-start` once before any other command. It links the pinned Flutter, starts Docker and installs the dependencies.'
          : 'The pinned Flutter (.fvmrc, linked at .fvm/flutter_sdk) is missing: dart and flutter commands would use the PATH one, another version. Tell the owner; `fvm install` in the main checkout installs it.',
      },
    }),
  );
}
if (process.env.CLAUDE_ENV_FILE && (bin || cloud))
  appendFileSync(process.env.CLAUDE_ENV_FILE, cloud ? cloudPathExport(tools) : pathExport(bin));
