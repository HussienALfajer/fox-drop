import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  symlinkSync,
  writeFileSync,
} from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';

import { recordGreen, treeState } from '../../scripts/green-tree.mjs';
import {
  checkBash,
  checkEdit,
  checkFvmInWorktree,
  checkPinnedSdk,
  stripPayload,
  toRepoPath,
} from './lib/policy.mjs';
import { bashPath, dartOf, pathExport } from './lib/sdk.mjs';
import { longestWait } from './lib/waits.mjs';
import {
  clearEdits,
  cut,
  editedFiles,
  editsFile,
  MAX_FILES,
  needsReminder,
  planChecks,
  recordEdit,
  shouldCheck,
  summary,
} from './stop-check.mjs';

const hooks = path.dirname(fileURLToPath(import.meta.url));
const scratch = mkdtempSync(path.join(os.tmpdir(), 'hooks-test-'));
after(() => rmSync(scratch, { recursive: true, force: true }));

const branchOnly = { onMain: false, lockedTests: [] };
const merged = { onMain: true, lockedTests: [] };

describe('toRepoPath', () => {
  it('strips the project root on Windows and POSIX, case-insensitively', () => {
    assert.equal(
      toRepoPath('D:\\fox-drop\\apps\\server\\x.ts', 'D:\\fox-drop'),
      'apps/server/x.ts',
    );
    assert.equal(toRepoPath('d:/Fox-Drop/apps/x.ts', 'D:\\fox-drop\\'), 'apps/x.ts');
    assert.equal(toRepoPath('/home/u/fox-drop/a.ts', '/home/u/fox-drop'), 'a.ts');
  });

  it('resolves .. and a leading ./', () => {
    assert.equal(
      toRepoPath('D:\\fox-drop\\apps\\..\\docs\\slices\\x.md', 'D:\\fox-drop'),
      'docs/slices/x.md',
    );
    assert.equal(toRepoPath('./apps/admin/a.test.ts', 'D:\\fox-drop'), 'apps/admin/a.test.ts');
  });

  it('leaves paths outside the project unchanged', () => {
    assert.equal(toRepoPath('/tmp/other.ts', '/home/u/fox-drop'), '/tmp/other.ts');
  });
});

describe('checkEdit', () => {
  it('allows secret files (owner decision 2026-11-23)', () => {
    for (const p of ['.env', '.env.local', 'apps/server/.env.production', 'infra/key.pem'])
      assert.equal(checkEdit(p, branchOnly), null);
  });

  it('allows ordinary source, new files and hand-written parts of generated packages', () => {
    assert.equal(checkEdit('apps/server/src/modules/ledger/ledger.ts', merged), null);
    assert.equal(checkEdit('apps/server/migrations/0152_new.sql', branchOnly), null);
    assert.equal(checkEdit('packages/core_api/pubspec.yaml', merged), null);
    assert.equal(checkEdit('packages/core_api/test/client_test.dart', merged), null);
    assert.equal(checkEdit('packages/api-schema/src/index.ts', merged), null);
    assert.equal(checkEdit('packages/core_l10n/lib/src/arb/app_ar.arb', merged), null);
    assert.equal(checkEdit('docs/slices/1.14-walking-skeleton.md', merged), null);
    assert.equal(checkEdit('docs/backlog.md', merged), null);
  });

  it('refuses generated files and the lockfiles', () => {
    for (const p of [
      'packages/core_api/lib/core_api.dart',
      'packages/core_api/lib/src/model/order.dart',
      'packages/api-schema/openapi.json',
      'packages/api-schema/src/schema.ts',
      'apps/server/src/generated/routes.ts',
      'packages/core_l10n/lib/src/generated/app_localizations.dart',
      'packages/core_api/lib/src/serializers.g.dart',
      'apps/customer/lib/x.freezed.dart',
      'apps/customer/test/x.mocks.dart',
      'pnpm-lock.yaml',
      'pubspec.lock',
      'apps/server/migrations/meta/_journal.json',
      'apps/server/migrations/meta/0150_snapshot.json',
    ])
      assert.match(checkEdit(p, branchOnly) ?? '', /generated/, p);
  });

  it('protects merged migrations but not ones still on the branch', () => {
    assert.match(checkEdit('apps/server/migrations/0001_audit_events.sql', merged), /merged/);
    assert.equal(checkEdit('apps/server/migrations/0001_audit_events.sql', branchOnly), null);
  });

  it('refuses locked tests only', () => {
    const ctx = { onMain: false, lockedTests: ['apps/server/src/a.test.ts'] };
    assert.match(checkEdit('apps/server/src/a.test.ts', ctx), /locked/);
    assert.match(checkEdit('Apps/Server/src/a.test.ts', ctx), /locked/);
    assert.equal(checkEdit('apps/server/src/b.test.ts', ctx), null);
  });
});

describe('stripPayload', () => {
  it('drops heredoc bodies but keeps the first line', () => {
    const cmd = "cat <<'EOF' > /tmp/x\nsee > apps/admin\nEOF";
    assert.equal(stripPayload(cmd).includes('apps/admin'), false);
    assert.match(stripPayload('cat <<EOF > packages/x.ts\nbody\nEOF'), /> packages\/x\.ts/);
  });

  it('empties message, body and title values', () => {
    assert.equal(stripPayload('git commit -m "move -> apps/admin"'), 'git commit -m ""');
    assert.equal(
      stripPayload("gh pr create --body '> apps/admin' --title 'x'"),
      'gh pr create --body "" --title ""',
    );
  });
});

describe('checkBash', () => {
  const refused = [
    // shell writes into source folders
    'echo x > packages/core_auth/lib/a.dart',
    'cat <<EOF >> scripts/verify.mjs',
    'printf x | tee apps/server/src/x.ts',
    "sed -i 's/a/b/' packages/core_time/lib/clock.dart",
    "perl -pi -e 's/a/b/' infra/nginx/headers.conf",
    'Set-Content -Path packages/x/a.ts -Value 1',
    'echo hi > ./.claude/settings.json',
    'echo x > D:/fox-drop/apps/admin/x.ts',
    'echo x > /d/fox-drop/apps/admin/x.ts',
    'echo x > "$CLAUDE_PROJECT_DIR/apps/admin/x.ts"',
    'Set-Content -Path apps\\admin\\x.ts -Value 1',
    'Set-Content -Path D:\\fox-drop\\apps\\admin\\x.ts -Value 1',
    '"x" | Out-File apps\\admin\\x.ts',
    '"x" > apps\\admin\\x.ts',
    'sc apps/admin/x.ts 1',
    'Add-Content scripts/x.mjs 1',
    // git and permissions
    'git commit --no-verify -m x',
    'git push --force origin feature',
    'git push --force-with-lease',
    'git push -f',
    'git push origin +feature',
    'git push origin main',
    'git push origin HEAD:main',
    'git push origin refs/heads/main',
    'claude --dangerously-skip-permissions',
    'claude --permission-mode bypassPermissions',
    'claude --permission-mode=bypassPermissions',
    'claude --permission-mode "bypassPermissions"',
    'git commit -n -m x',
    'git commit -nm x',
    'git push -fu origin feat/x',
    'git push -uf origin feat/x',
    'git push --force=feat/x origin feat/x',
    'git -C . push --force origin feat/x',
    'git -c a=b push -f origin feat/x',
    'git push origin "main"',
    "git push origin HEAD:'main'",
    'git push origin :main',
    'git push --mirror origin',
    'git push --all origin',
    'git -C D:/fox-drop push origin main',
    // a shell started with a command string
    'bash -c "npx -y foo"',
    "sh -c 'git push -f'",
    'powershell -Command "npm install x"',
    'pwsh -NoProfile -c "Set-Content apps/admin/x.ts 1"',
    'cmd /c npx -y foo',
    // more fetches and install aliases
    'npm create vite@latest',
    'pnpm create vite',
    'yarn create react-app x',
    'npm init react-app x',
    'npx create-react-app x',
    'npx @scope/pkg',
    'npx github:user/repo',
    'npx https://example.com/x.tgz',
    'npx -pfoo foo',
    'npm it',
    'npm install-test',
    'npm install-ci-test',
    // a worktree's own source folders still count
    'echo x > D:/fox-drop/.claude/worktrees/w/apps/admin/x.ts',
    'echo x > .claude/settings.json',
    // run-time fetches
    'npx skills@latest add vercel-labs/ui --skill react',
    'npx -y skills add x',
    'npx --yes skills@1.2.3 add x',
    'npx shadcn@latest add button',
    'npx --package=skills skills add x',
    'npx -p skills skills add x',
    'npx.cmd skills',
    'npm exec skills add x',
    'npm x -- skills',
    'pnpm dlx skills add x',
    'yarn dlx skills',
    'bunx skills add x',
    'pnpx skills add x',
    'pnpm exec npx -y skills',
    'yarn exec npx skills@latest',
    'pnpm --filter ui exec npx -y x',
    'pnpm -r exec npx --yes x',
    'bun x npx -y skills',
    'corepack pnpm dlx skills',
    // installs outside pnpm
    'npm i -D vitest',
    'npm install',
    'npm add react',
    'npm ci',
    'cd apps/admin && npm install left-pad',
    'npm --prefix apps/admin install left-pad',
    'npm.cmd install',
    '/usr/bin/npm install',
    'sudo npm install -g x',
    'yarn',
    'yarn add react',
    'bun add react',
    'bun install',
    'corepack npm install x',
    'corepack yarn add react',
    // the unpinned Flutter, named explicitly
    'C:\\flutter\\bin\\flutter.bat test',
    'c:/flutter/bin/dart analyze',
    '/c/flutter/bin/dart format x.dart',
    'export PATH=/c/flutter/bin:$PATH && dart --version',
    'export PATH="$PATH:/c/flutter/bin"',
    '& "C:\\flutter\\bin\\dart.bat" --version',
    // a worktree removed before its SDK link (2026-11-25: it emptied the shared SDK)
    'git worktree remove .claude/worktrees/agent-x',
    'git worktree remove --force D:/fox-drop/.claude/worktrees/agent-x',
    'git -C D:/fox-drop worktree remove .claude/worktrees/agent-x',
    'rm -rf .claude/worktrees/agent-x',
    'rm -fr "D:/fox-drop/.claude/worktrees/agent-x/"',
    'rm -r --force /d/fox-drop/.claude/worktrees',
    'Remove-Item -Recurse -Force D:\\fox-drop\\.claude\\worktrees\\agent-x',
    'cmd /c rd /s /q D:\\fox-drop\\.claude\\worktrees\\agent-x',
    'git worktree remove .claude/worktrees/a && rm -f .claude/worktrees/a/.fvm/flutter_sdk',
    'rm -rf .claude/worktrees/a/.fvm/flutter_sdk/ && git worktree remove .claude/worktrees/a',
    'Remove-Item .claude\\worktrees\\a\\.fvm\\flutter_sdk; git worktree remove .claude/worktrees/a',
    // uncommitted work thrown away
    'git reset --hard',
    'git reset -q --hard origin/main',
    'git -C D:/fox-drop reset --hard HEAD~1',
    'git -c a=b reset HEAD --hard',
    'git.exe reset --hard',
    'cd apps && git reset --hard',
    'timeout 60 git reset --hard',
    'bash -c "git reset --hard"',
    'if ($?) { git reset --hard }',
    'if true; then git reset --hard; fi',
    'for d in a b; do git -C $d reset --hard; done',
    '(cd apps && git reset --hard)',
    'git clean -fd',
    'git clean -fdxq -- packages/x',
    'git clean -d --force',
    'git clean -fdx packages/core_api',
    'git clean -fd packages/core_api apps/admin',
    'git clean -fd packages/core_api/../../apps',
    'git -c clean.requireForce=false clean -d',
    'git checkout .',
    'git checkout -- .',
    'git checkout HEAD -- .',
    'git checkout -- ./',
    'git checkout -- :/',
    'git checkout -- "*"',
    'git checkout -f main',
    'git checkout --force main',
    'git switch --discard-changes main',
    'git switch -f main',
    'git restore .',
    'git restore --staged --worktree .',
    'git restore -SW .',
    'git restore --source=HEAD~1 :/',
    'git stash drop',
    'git stash drop stash@{0}',
    'git stash clear',
    'rm -rf .git',
    'rm -r D:/fox-drop/.git/',
    'Remove-Item -Recurse -Force .git',
    'Remove-Item .git -Recurse',
    'cmd /c rd /s /q .git',
    // GitHub's own protection, and what GitHub does not give back
    'gh pr merge 1 --admin --squash',
    'gh pr merge --squash --admin 1',
    'gh repo delete o/r --yes',
    'gh -R o/r secret delete X',
    'gh secret remove X',
    'gh release delete v1 --yes',
    'gh api -X DELETE repos/o/r/branches/main/protection',
    'gh api --method=DELETE repos/o/r/git/refs/heads/x',
    'gh api -XDELETE repos/o/r/environments/staging',
    'gh api --method delete repos/o/r',
    'gh api -X PUT repos/o/r/branches/main/protection --input -',
    'gh api repos/o/r/branches/main/protection/required_status_checks -X PATCH --input x.json',
    'gh api repos/o/r/rulesets -f name=x',
    'gh api -X PUT "repos/o/r/rulesets/1" --input x.json',
    // the volumes and containers of every project on this machine
    'docker volume rm fox-drop_postgres-data',
    'docker volume prune -f',
    'docker system prune -af --volumes',
    'docker compose down -v',
    'docker compose --profile osrm down --volumes',
    'docker compose -f compose.yaml down --remove-orphans -v',
    'docker-compose down -v',
    'docker --context default volume rm x',
    // a server reached from inside another shell, where the ask rule of settings.json cannot see it
    'bash -c "ssh vertex ls"',
    "powershell -Command 'ssh vertex ls'",
    'cmd /c scp x vertex:/tmp',
    'cmd //c "ssh vertex ls"',
    'bash --login -c "ssh vertex ls"',
    'powershell -NoProfile -ExecutionPolicy Bypass -Command "ssh vertex ls"',
    'eval "ssh vertex ls"',
    // spellings of ssh the ask rule does not match
    'ssh.exe vertex ls',
    '/usr/bin/ssh vertex ls',
    'C:/Windows/System32/OpenSSH/ssh.exe vertex ls',
    '& "C:\\Windows\\System32\\OpenSSH\\ssh.exe" vertex ls',
    'env ssh vertex ls',
    'winpty ssh vertex ls',
    'wsl ssh vertex ls',
    'FOO=1 ssh vertex ls',
    'echo a | xargs -n 1 ssh vertex',
    // short quoted words around a command do not hide it (reviews of 2026-12-23)
    'cd "D:/fox-drop" && git reset --hard && echo "done"',
    'git status; echo "---"; git clean -fd; echo "---"',
    'git -C "D:/fox-drop" reset --hard "origin/main"',
    'cd "D:/fox-drop" && docker compose down -v && echo "done"',
    'cd "D:/fox-drop" && gh pr merge 1 --admin && echo "ok"',
    'cd "D:/fox-drop" && npm install && echo "ok"',
    "echo \"it's\"; git reset --hard; echo 'x y'",
    // a command written over several lines
    'git reset \\\n --hard origin/main',
    'gh pr merge 5 \\\n  --squash \\\n  --admin',
    'gh api \\\n  --method DELETE \\\n  -H "Accept: application/json" \\\n  /repos/o/r/branches/main/protection',
    'docker compose down \\\r\n  -v',
    'gh api `\n -X DELETE `\n repos/o/r/rulesets/1',
    // blocks without spaces, and inner shells with options
    'if ($?) {git reset --hard}',
    'try {git clean -fd} catch {}',
    'if($?){git reset --hard}',
    'if ($LASTEXITCODE -eq 0){git reset --hard}',
    '1..2 | %{git reset --hard}',
    '&{git clean -fd}',
    // a Windows path's last backslash does not join the next line
    'cd D:\\fox-drop\\\nnpm install',
    'Get-ChildItem D:\\fox-drop\\\r\nnpx -y x',
    'cd D:\\fox-drop\\\ngit reset --hard',
    'gh api -X PUT "repos/$REPO/pulls/$PR/merge"',
    'git reset HEAD@{1} --hard',
    'cmd //c "rd /s /q .git"',
    'powershell -ExecutionPolicy Bypass -Command "git reset --hard"',
    // more ways to lose uncommitted work
    'git worktree remove --force .claude/worktrees/agent-x',
    'rm -f .claude/worktrees/a/.fvm/flutter_sdk && git worktree remove --force .claude/worktrees/a',
    'rm -f .claude/worktrees/a/.fvm/flutter_sdk && git worktree remove -f .claude/worktrees/a',
    'git clean -fd -enode_modules',
    'git checkout -- ..',
    'git restore ../..',
    'git rm -rf .',
    'git reset --merge',
    'rm -rf .git/*',
    // more of what guards the repository on GitHub
    'gh pr merge 1 --admin=true',
    'gh api --method="DELETE" repos/o/r',
    'gh api -X PUT repos/o/r/pulls/1/merge -f merge_method=squash',
    'gh api graphql -f query="mutation { deleteBranchProtectionRule(input: {}) { x } }"',
    'gh api -X PUT repos/o/r/actions/permissions -F enabled=false',
    'gh api -X PUT repos/o/r/environments/production --input x.json',
    'gh workflow disable ci.yml',
    'gh variable delete X',
    'gh run delete 1',
    'gh issue delete 1 --yes',
    'gh release delete-asset v1 x',
    'docker compose down --volumes=true',
    'docker --log-level debug volume rm x',
  ];
  for (const cmd of refused) it(`refuses: ${cmd}`, () => assert.notEqual(checkBash(cmd), null));

  const allowed = [
    'pnpm verify',
    'node scripts/verify.mjs --changed',
    'git push -u origin chore/shifa-workflow',
    'git push',
    'git status --short',
    'git log --oneline main',
    'git push --follow-tags origin feat/x',
    'git -C . push -u origin feat/x',
    'git commit --amend --no-edit',
    'git fetch origin main',
    'npm init',
    'bash -c "pnpm verify"',
    "sh -c 'echo x > /tmp/y'",
    'bash scripts/x.sh',
    'rg -n sc apps/server',
    "Set-Content x.txt 'a' && ls apps/",
    'git push origin feat/x\ngit switch main',
    'node x.mjs > D:/fox-drop/.claude/worktrees/w/out.log',
    'echo 1 > .claude/state/red-phase',
    // reading is allowed again, secrets included
    'cat CLAUDE.md',
    "sed -n '1,40p' scripts/verify.mjs",
    'head -n 3 apps/server/.env',
    'cat .env',
    'Get-Content apps/server/.env.local',
    // writes outside source folders
    'node scripts/verify.mjs > /dev/null 2>&1',
    'echo done > /tmp/out.txt',
    "sed -i 's/a/b/' docs/myapps/x.md",
    'echo x > docs/notes.md',
    'touch .claude/state/red-phase',
    'rm .claude/state/red-phase',
    // payload text is not a command
    'git commit -m "refactor: move helpers -> apps/admin"',
    'git commit -m "docs: explain --no-verify is refused"',
    "gh pr create --title 'x' --body '> packages/core_auth changed'",
    "cat <<'EOF' > /tmp/notes.md\nwrites go > apps/admin via Edit\nEOF",
    'git commit -m "docs: never run npx skills add or npm install"',
    'grep -rn bypassPermissions .claude/',
    "grep -rn 'npm install' docs",
    "grep -rn 'mainly' docs",
    'echo use npm ci',
    // pnpm and local bins
    'pnpm install --frozen-lockfile',
    'pnpm --filter @fox-drop/server add -D vitest',
    'pnpm exec playwright install chromium',
    'pnpm exec tsc',
    'pnpm exec npx tsc -p tsconfig.json',
    'npx tsc -p tsconfig.json',
    'npx vitest run',
    'npm view prettier version',
    'npm run build',
    'corepack enable',
    'corepack pnpm install',
    `npx ${'--- '.repeat(40)}tsc`,
    // the pinned Flutter, and folders that only look like the unpinned one
    'D:/fox-drop/.fvm/flutter_sdk/bin/flutter test',
    'dart format x.dart',
    'ls C:/flutter-old',
    'ls D:/flutter',
    // a worktree's SDK link removed first, and deletes inside a worktree
    'rm -f .claude/worktrees/a/.fvm/flutter_sdk && git worktree remove .claude/worktrees/a',
    'rm -f "D:/fox-drop/.claude/worktrees/a/.fvm/flutter_sdk"; git worktree remove D:/fox-drop/.claude/worktrees/a',
    'unlink .claude/worktrees/a/.fvm/flutter_sdk && rm -rf .claude/worktrees/a',
    'cmd /c rmdir "D:\\fox-drop\\.claude\\worktrees\\a\\.fvm\\flutter_sdk"; git worktree remove D:/fox-drop/.claude/worktrees/a',
    'rm -rf .claude/worktrees/a/node_modules/.cache',
    'git worktree list',
    'git worktree prune',
    'git worktree add .claude/worktrees/b -b feat/b',
    // the everyday neighbours of the commands that cannot be undone
    'git reset',
    'git reset --soft HEAD~1',
    'git reset --keep origin/main',
    'git reset HEAD apps/admin/src/api.ts',
    'git clean -n',
    'git clean -ndx',
    'git clean --dry-run -d',
    'git clean -fdq packages/core_api',
    'git clean -fd -- packages/core_api/',
    'git checkout -- packages/core_api',
    'git checkout -- .fvmrc .gitignore',
    'git checkout origin/main -- docs/roadmap.md',
    'git checkout main',
    'git checkout -b fix/x',
    'git switch main',
    'git switch -c feat/force',
    'git restore apps/admin/src/api.ts',
    'git restore --staged .',
    'git restore -S .',
    'git stash',
    'git stash -u',
    'git stash pop',
    'git stash list',
    'git branch -D feat/x',
    'rm -rf dist',
    'rm -rf .github/x',
    'rm -f .git/index.lock',
    'ls .git',
    'gh pr merge 1 --auto --squash --delete-branch',
    'gh pr view 1 --json state',
    'gh secret list',
    'gh api repos/o/r/branches/main/protection',
    'gh api repos/o/r/rulesets',
    'gh api -X POST repos/o/r/issues/1/comments -f body=x',
    'docker compose down',
    'docker compose up --detach',
    'docker compose run --rm osrm-build',
    'docker run -v x:/data busybox ls',
    'docker volume ls -q',
    'docker rm -f x',
    'grep -rn "git reset --hard" docs',
    "rg 'docker volume prune' .claude",
    'git log --grep "git clean -fd"',
    'git commit -m "docs: git reset --hard is refused"',
    'ssh vertex ls', // the ask rule of settings.json stops it, not the guard
    'git archive "$commit" infra | ssh vertex "rm -rf /root/x && mkdir /root/x"',
    'if true; then ssh vertex ls; fi',
    'xargs grep -l ssh',
    'timeout 5 grep ssh docs/README.md',
    'which ssh',
    'eval "$(fnm env --shell bash)"',
    'git clean -fd packages/core_api/lib',
    'git clean -fd D:/fox-drop/packages/core_api',
    'rm -rf /tmp/clone/.git',
    'git rm --cached -r .',
    'git stash push -m "a" && git switch main && echo "ok"',
    'cd "D:/fox-drop" && echo "git reset --hard is refused" && echo "ok"',
    'gh api graphql -f query="query { repository { id } }"',
    'gh pr edit 1 --remove-label x',
    'find . -name x -exec echo {} +',
    'ls ~/.ssh',
    'bash -c "ls ~/.ssh"',
  ];
  for (const cmd of allowed) it(`allows: ${cmd}`, () => assert.equal(checkBash(cmd), null));
});

// Runs a hook script with an event on stdin.
const runScript = (name, event, env = {}) =>
  spawnSync(process.execPath, [path.join(hooks, name)], {
    input: typeof event === 'string' ? event : JSON.stringify(event),
    encoding: 'utf8',
    env: { ...process.env, ...env },
  });

describe('longestWait', () => {
  const waits = (cases) => {
    for (const [seconds, command] of cases) assert.equal(longestWait(command), seconds, command);
  };

  it('adds the pauses that come one after another', () => {
    waits([
      [0, 'ls'],
      [2, 'kill 1; sleep 2; ls'],
      [35, 'sleep 5 && curl x && sleep 0.5m'],
      [45, 'Start-Sleep 5; Start-Sleep -Seconds 40'],
      [1.5, 'Start-Sleep -Milliseconds 1500'],
    ]);
  });

  it('counts the turns of a loop', () => {
    waits([
      [9, 'for i in 1 2 3; do curl -f x && break; sleep 3; done'],
      [150, 'for i in $(seq 1 30); do grep ok log && break; sleep 5; done'],
      [20, 'for i in {1..20}; do\n  curl -f x && break\n  sleep 1\ndone'],
      [60, 'for ((i=0; i<30; i++)); do sleep 2; done'],
      [10, 'n=0; until curl -f x; do n=$((n+1)); [ $n -ge 5 ] && break; sleep 2; done'],
      [40, 'for i in 1 2; do for j in 1 2 3 4; do sleep 5; done; done'],
      [Infinity, 'until grep -q ok log; do sleep 3; done; cat log'],
      [Infinity, 'while true; do ls; sleep 1; done'],
      [Infinity, 'while (-not (Test-Path x)) { Start-Sleep 2 }'],
      [Infinity, 'do { Start-Sleep -Seconds 5 } until (Test-Path x)'],
      [60, 'foreach ($i in 1..12) { if (Test-Path x) { break }; Start-Sleep 5 }'],
      [60, '1..12 | ForEach-Object { Start-Sleep 5 }'],
      [0, 'while read -r f; do wc -l "$f"; done < list'],
      [20, 'i=0; while [ "$i" -lt 10 ]; do sleep 2; ((i++)); done'],
      [10, '$i = 0; while ($i -lt 5) { Start-Sleep 2; $i++ }'],
    ]);
  });

  it('takes a number for the end of a loop only when the loop counts to it', () => {
    waits([
      [Infinity, 'until [ "$(gh run view 1 | grep -c completed)" -ge 1 ]; do sleep 20; done'],
      [Infinity, 'while [ "$(docker ps -q | wc -l)" -eq 0 ]; do sleep 20; done'],
      [Infinity, 'while [ $(grep -c done x.log) -lt 1 ]; do sleep 10; done'],
      [Infinity, 'until grep -q done x.log; do sleep 5; done'],
      [Infinity, 'until grep -q "^done" x.log\ndo\n  sleep 5\ndone'],
      [Infinity, 'until [ -f /tmp/build.done ]; do sleep 5; done'],
      [Infinity, 'while [ ! -f out/done ]; do sleep 5; done'],
      [Infinity, 'n=100; while [ $n -gt 0 ]; do sleep 5; n=$((n-1)); done'],
      [10, 'until curl x || (( i++ >= 5 )); do sleep 2; done'],
      [10, 'until curl x || [ $((i++)) -ge 5 ]; do sleep 2; done'],
      [6, 'for i in 1 2; do if a; then b; fi done; for i in 1 2 3; do { sleep 2; } done'],
      [40, 'for i in $(seq 1 20); do if grep -q done x.log; then break; fi; sleep 2; done'],
      [Infinity, 'while ((gh run list | Measure-Object).Count -gt 0) { Start-Sleep 20 }'],
      [Infinity, 'n=0; while [ $n -lt 1 ]; do sleep 10; n=$(grep -c done x.log); done'],
    ]);
  });

  it('sees what follows a file or a run until it ends', () => {
    waits([
      [Infinity, 'tail -f x.log'],
      [Infinity, 'tail -n 5 -F x.log | grep ok'],
      [Infinity, 'Get-Content x.log -Wait'],
      [Infinity, 'docker compose logs --follow server'],
      [Infinity, 'gh run watch 12 --exit-status'],
      [Infinity, 'gh pr checks 12 --watch'],
      [0, 'tail -n 5 x.log; gh run view 12; docker logs x'],
      [Infinity, 'if true; then tail -f x.log; fi'],
      [0, 'tail -5 a.log\nrm -rf build'],
      [0, 'git log | tail -3\ngit commit -F msg.txt'],
      [0, 'docker compose -f compose.yaml logs server'],
    ]);
  });

  it('is quick on a long command', () => {
    for (const word of ['docker logs ', 'tail -n ', 'gh run ', 'until x; do ', 'if (a) { b } ']) {
      const began = performance.now();
      longestWait(word.repeat(2000));
      assert.ok(performance.now() - began < 2000, word);
    }
  });

  it('ends with the time limit over it, and looks inside another shell', () => {
    waits([
      [20, 'timeout 20 tail -f x.log'],
      [25, "timeout 25 bash -c 'until curl -f x; do sleep 1; done'"],
      [Infinity, "bash -c 'until curl -f x; do sleep 1; done'"],
      [120, 'timeout 2m gh run watch 12'],
    ]);
  });

  it('leaves text and what runs beside alone', () => {
    waits([
      [0, 'grep -rn "sleep 90" docs; echo "until x; do sleep 9; done"'],
      [0, 'git commit -m "$(cat <<\'EOF\'\nwhile true; do sleep 60; done\nEOF\n)"'],
      [0, '(sleep 60; kill 1) & ls'],
    ]);
  });
});

describe('the permission rules', () => {
  const { permissions } = JSON.parse(readFileSync(path.join(hooks, '..', 'settings.json'), 'utf8'));

  it('ask the owner before a server is reached, in both shells', () => {
    for (const tool of ['Bash', 'PowerShell'])
      for (const program of ['ssh', 'scp', 'sftp', 'rsync'])
        assert.ok(permissions.ask.includes(`${tool}(${program} *)`), `${tool} ${program}`);
  });
});

describe('the guard scripts', () => {
  it('refuse an unreadable event (fail closed)', () => {
    assert.equal(runScript('guard-bash.mjs', '{not json').status, 2);
    assert.equal(runScript('guard-edits.mjs', '{not json').status, 2);
  });

  it('pass the policy through with exit 2 and the reason', () => {
    const bash = runScript('guard-bash.mjs', { tool_input: { command: 'git push -f' } });
    assert.equal(bash.status, 2);
    assert.match(bash.stderr, /Force-pushing/);
    assert.equal(runScript('guard-bash.mjs', { tool_input: { command: 'ls' } }).status, 0);
    const edit = runScript(
      'guard-edits.mjs',
      { tool_input: { file_path: path.join(scratch, 'pnpm-lock.yaml') } },
      { CLAUDE_PROJECT_DIR: scratch },
    );
    assert.equal(edit.status, 2);
    assert.match(edit.stderr, /generated/);
  });

  it('refuse a long wait, but not in the background nor under a short limit', () => {
    const run = (input) => runScript('guard-bash.mjs', { tool_name: 'Bash', tool_input: input });
    const command = 'until grep -q ok log; do sleep 3; done';
    const refused = run({ command });
    assert.equal(refused.status, 2);
    assert.match(refused.stderr, /run_in_background/);
    assert.equal(run({ command, run_in_background: true }).status, 0);
    assert.equal(run({ command, timeout: 30_000 }).status, 0);
    assert.equal(run({ command, timeout: 600_000 }).status, 2);
    assert.equal(run({ command: 'sleep 30' }).status, 0);
    assert.equal(run({ command: 'sleep 31' }).status, 2);
  });

  it('ask the owner before an edit outside the project folder, and only there', () => {
    const root = path.join(scratch, 'project');
    mkdirSync(root, { recursive: true });
    const edit = (file) =>
      runScript(
        'guard-edits.mjs',
        { tool_name: 'Write', cwd: root, tool_input: { file_path: file } },
        { CLAUDE_PROJECT_DIR: root },
      );
    // a sibling whose name only starts like the project's is outside too
    for (const file of [path.join(scratch, 'x.md'), `${root}-old/x.md`, '../x.md']) {
      const { status, stdout } = edit(file);
      assert.equal(status, 0, file);
      assert.equal(JSON.parse(stdout).hookSpecificOutput.permissionDecision, 'allow', file);
    }
    for (const file of [path.join(root, 'docs/x.md'), 'docs/x.md'])
      assert.equal(edit(file).stdout, '', file);

    // a link inside the project that leads out of it
    const shared = path.join(scratch, 'shared-sdk');
    mkdirSync(shared);
    symlinkSync(shared, path.join(root, 'sdk'), 'junction');
    assert.match(edit(path.join(root, 'sdk', 'new', 'x.md')).stdout, /"allow"/);

    // a protected file is refused, never offered to the owner as only "outside"
    const lockfile = edit(path.join(scratch, 'pnpm-lock.yaml'));
    assert.equal(lockfile.status, 2);
    assert.equal(lockfile.stdout, '');
  });

  it('read the locked tests from .claude/state', () => {
    const root = path.join(scratch, 'locked');
    mkdirSync(path.join(root, '.claude', 'state'), { recursive: true });
    writeFileSync(
      path.join(root, '.claude', 'state', 'locked-tests.txt'),
      '# slice D.8\napps/x/a.test.ts\n',
    );
    const edit = (file) =>
      runScript(
        'guard-edits.mjs',
        { tool_name: 'Edit', tool_input: { file_path: path.join(root, file) } },
        { CLAUDE_PROJECT_DIR: root },
      );
    assert.equal(edit('apps/x/a.test.ts').status, 2);
    assert.equal(edit('apps/x/b.test.ts').status, 0);
  });

  it('take the root from the checkout the file is in, a worktree included', () => {
    const main = path.join(scratch, 'main-checkout');
    const tree = path.join(main, '.claude', 'worktrees', 'w');
    mkdirSync(tree, { recursive: true });
    spawnSync('git', ['init', '-q', main]);
    spawnSync('git', ['init', '-q', tree]);
    const edit = runScript(
      'guard-edits.mjs',
      {
        tool_name: 'Write',
        cwd: tree,
        tool_input: { file_path: path.join(tree, 'packages/core_api/lib/x.dart') },
      },
      { CLAUDE_PROJECT_DIR: main },
    );
    assert.equal(edit.status, 2);
    assert.match(edit.stderr, /is generated/);
  });
});

describe('the pinned Flutter', () => {
  it('finds dart.exe on Windows and dart elsewhere, never dart.bat', () => {
    assert.equal(
      dartOf('D:\\fox-drop\\.fvm\\flutter_sdk\\bin', 'win32'),
      'D:\\fox-drop\\.fvm\\flutter_sdk\\bin\\cache\\dart-sdk\\bin\\dart.exe',
    );
    assert.equal(
      dartOf('/r/.fvm/flutter_sdk/bin', 'linux'),
      '/r/.fvm/flutter_sdk/bin/cache/dart-sdk/bin/dart',
    );
  });

  it('puts the pinned Dart and Flutter first on PATH, in Git Bash paths', () => {
    assert.equal(bashPath('D:\\fox-drop\\.fvm', 'win32'), '/d/fox-drop/.fvm');
    assert.equal(bashPath('/home/u/x', 'linux'), '/home/u/x');
    assert.equal(
      pathExport('D:\\fox-drop\\.fvm\\flutter_sdk\\bin', 'win32'),
      'export PATH="/d/fox-drop/.fvm/flutter_sdk/bin/cache/dart-sdk/bin:/d/fox-drop/.fvm/flutter_sdk/bin:$PATH"\n',
    );
    assert.equal(
      pathExport('/a $b/bin', 'linux'),
      'export PATH="/a \\$b/bin/cache/dart-sdk/bin:/a \\$b/bin:$PATH"\n',
    );
  });

  it('asks PowerShell for the prefix before a bare dart or flutter', () => {
    const ctx = { tool: 'PowerShell', prefix: '$env:PATH = "x;$env:PATH"; ' };
    for (const cmd of [
      'flutter test',
      'cd apps/customer; flutter test',
      'dart run melos run analyze',
      'dart.bat format x.dart',
      'pnpm install; dart pub get',
    ])
      assert.match(checkPinnedSdk(cmd, ctx) ?? '', /Start the command with: \$env:PATH/, cmd);
    for (const cmd of [
      '$env:PATH = "D:\\fox-drop\\.fvm\\flutter_sdk\\bin;$env:PATH"; flutter test',
      '& D:\\fox-drop\\.fvm\\flutter_sdk\\bin\\flutter.bat test',
      'fvm flutter test',
      'rg dart apps/customer',
      'git commit -m "flutter test passes"',
      'pnpm verify',
    ])
      assert.equal(checkPinnedSdk(cmd, ctx), null, cmd);
    assert.equal(checkPinnedSdk('flutter test', { ...ctx, tool: 'Bash' }), null);
  });

  it('writes the PATH line at session start, or tells Claude the pinned Flutter is missing', () => {
    const noTools = path.join(scratch, 'no-tools'); // a cloud session has the real folder
    const repo = path.join(scratch, 'session-start');
    mkdirSync(path.join(repo, '.fvm', 'flutter_sdk', 'bin'), { recursive: true });
    spawnSync('git', ['init', '--quiet'], { cwd: repo });
    const envFile = path.join(scratch, 'session-start.env');
    const started = runScript(
      'session-start.mjs',
      { cwd: repo, source: 'startup' },
      { CLAUDE_PROJECT_DIR: repo, CLAUDE_ENV_FILE: envFile, FOXDROP_TOOLS: noTools },
    );
    assert.equal(started.status, 0, started.stderr);
    assert.match(
      readFileSync(envFile, 'utf8'),
      /^export PATH=".*\.fvm\/flutter_sdk\/bin\/cache\/dart-sdk\/bin:.*\.fvm\/flutter_sdk\/bin:\$PATH"\n$/,
    );
    const bare = path.join(scratch, 'session-start-bare');
    mkdirSync(bare, { recursive: true });
    spawnSync('git', ['init', '--quiet'], { cwd: bare });
    const missing = runScript(
      'session-start.mjs',
      { cwd: bare, source: 'startup' },
      {
        CLAUDE_PROJECT_DIR: bare,
        CLAUDE_ENV_FILE: path.join(scratch, 'bare.env'),
        FOXDROP_TOOLS: noTools,
      },
    );
    assert.equal(missing.status, 0);
    assert.match(JSON.parse(missing.stdout).hookSpecificOutput.additionalContext, /missing/);
    assert.ok(!existsSync(path.join(scratch, 'bare.env')));
  });

  it('sends a cloud session to foxdrop-start, with the environment’s tools on PATH', () => {
    const tools = path.join(scratch, 'opt-foxdrop');
    mkdirSync(path.join(tools, 'flutter', 'bin'), { recursive: true });
    const repo = path.join(scratch, 'session-start-cloud');
    mkdirSync(repo, { recursive: true });
    spawnSync('git', ['init', '--quiet'], { cwd: repo });
    const envFile = path.join(scratch, 'cloud.env');
    const start = () => {
      const started = runScript(
        'session-start.mjs',
        { cwd: repo, source: 'startup' },
        { CLAUDE_PROJECT_DIR: repo, CLAUDE_ENV_FILE: envFile, FOXDROP_TOOLS: tools },
      );
      assert.equal(started.status, 0, started.stderr);
      return started.stdout;
    };
    const { additionalContext } = JSON.parse(start()).hookSpecificOutput;
    assert.match(additionalContext, /`foxdrop-start`/);
    assert.doesNotMatch(additionalContext, /fvm install/);
    const line = readFileSync(envFile, 'utf8');
    assert.match(line, /opt-foxdrop\/node\/bin:/);
    assert.match(line, /opt-foxdrop\/flutter\/bin:/);
    // Once foxdrop-start has linked Flutter there is nothing left to say.
    mkdirSync(path.join(repo, '.fvm', 'flutter_sdk', 'bin'), { recursive: true });
    assert.equal(start(), '');
  });

  it('refuses fvm install and fvm use inside a worktree only', () => {
    const tree = 'D:\\fox-drop\\.claude\\worktrees\\agent-x';
    assert.match(checkFvmInWorktree('fvm install', tree) ?? '', /main checkout/);
    assert.match(checkFvmInWorktree('cd apps; fvm use 3.47.9', `${tree}\\apps`) ?? '', /main/);
    assert.equal(checkFvmInWorktree('fvm install', 'D:\\fox-drop'), null);
    assert.equal(checkFvmInWorktree('fvm list', tree), null);
    assert.equal(checkFvmInWorktree('fvm install', undefined), null);
  });
});

describe('the light check at the end of a turn', () => {
  it('checks only a session that edited files, never in the red phase or on its retry', () => {
    const dir = path.join(scratch, 'edits');
    const root = path.join(scratch, 'root');
    assert.equal(shouldCheck({ session_id: 'watcher' }, root, dir), false);
    recordEdit('author', 'apps/server/src/app.ts', dir);
    assert.equal(shouldCheck({ session_id: 'author' }, root, dir), true);
    assert.equal(shouldCheck({ session_id: 'watcher' }, root, dir), false);
    assert.equal(shouldCheck({ session_id: 'author', stop_hook_active: true }, root, dir), false);
    mkdirSync(path.join(root, '.claude', 'state'), { recursive: true });
    writeFileSync(path.join(root, '.claude', 'state', 'red-phase'), '');
    assert.equal(shouldCheck({ session_id: 'author' }, root, dir), false);
  });

  // Runs the hook in a new repository whose node_modules links to this checkout's (Prettier and
  // ESLint), with a one-rule ESLint config; `files` are written uncommitted, `edited` of them
  // recorded as this session's edits. The hook's temp folder is under the scratch folder.
  const modules = path.resolve(hooks, '..', '..', 'node_modules');
  const runHook = (
    name,
    { files = {}, edited = Object.keys(files), green = false, event } = {},
  ) => {
    const repo = path.join(scratch, name);
    const tmp = path.join(repo, 'tmp');
    mkdirSync(repo, { recursive: true });
    const git = (...args) => spawnSync('git', args, { cwd: repo });
    git('init', '--quiet');
    writeFileSync(path.join(repo, '.gitignore'), 'tmp/\nnode_modules\n.claude/state/\n');
    writeFileSync(
      path.join(repo, 'eslint.config.mjs'),
      "export default [{ rules: { 'no-unused-vars': 'error' } }];\n",
    );
    git('add', '.');
    git('-c', 'user.name=t', '-c', 'user.email=t@t', 'commit', '--quiet', '-m', 'init');
    if (!existsSync(path.join(repo, 'node_modules')))
      symlinkSync(modules, path.join(repo, 'node_modules'), 'junction');
    for (const [file, text] of Object.entries(files)) {
      mkdirSync(path.dirname(path.join(repo, file)), { recursive: true });
      writeFileSync(path.join(repo, file), text);
    }
    if (green) recordGreen(repo, treeState(repo).fingerprint);
    const dir = path.join(tmp, 'claude-stop-check');
    for (const file of edited) recordEdit(name, path.join(repo, file), dir);
    const result = runScript('stop-check.mjs', event ?? { session_id: name, cwd: repo }, {
      CLAUDE_PROJECT_DIR: repo,
      TMP: tmp,
      TEMP: tmp,
      TMPDIR: tmp,
    });
    const message = result.stdout ? JSON.parse(result.stdout).systemMessage : '';
    return { ...result, message, edits: editsFile(name, dir), repo, dir };
  };
  const clean = { 'src/a.mjs': 'export const a = 1;\n', 'notes.md': '# Notes\n' };

  it('passes clean edits in one line, forgets them and reminds once per tree', () => {
    const result = runHook('clean', { files: clean });
    assert.equal(result.status, 0, result.stderr);
    assert.match(
      result.message,
      /^Light check of 2 edited files \(Prettier 2, ESLint 1\): passed in \d+\.\d s\.\nThe full check has not run on this tree: node scripts\/verify\.mjs --changed/,
    );
    assert.ok(!existsSync(result.edits));
    recordEdit('clean', path.join(result.repo, 'src/a.mjs'), result.dir);
    const tmp = path.join(result.repo, 'tmp');
    const again = runScript(
      'stop-check.mjs',
      { session_id: 'clean', cwd: result.repo },
      { CLAUDE_PROJECT_DIR: result.repo, TMP: tmp, TEMP: tmp, TMPDIR: tmp },
    );
    assert.doesNotMatch(JSON.parse(again.stdout).systemMessage, /full check/);
  });

  it('does not remind on a tree the last passing verify recorded', () => {
    const result = runHook('green', { files: clean, green: true });
    assert.equal(result.status, 0, result.stderr);
    assert.match(result.message, /passed/);
    assert.doesNotMatch(result.message, /full check/);
  });

  it('hands a mis-formatted file back to Claude and keeps the edits', () => {
    const result = runHook('format', { files: { 'src/a.mjs': 'export const   a=1\n' } });
    assert.equal(result.status, 2);
    assert.match(result.stderr, /Light check of 1 edited file .*failed \(Prettier\)/);
    assert.match(result.stderr, /=== Prettier[\s\S]*src\/a\.mjs/);
    assert.ok(existsSync(result.edits));
  });

  it('hands an ESLint error back, linted from the folder of its config', () => {
    const files = { 'src/b.mjs': 'const unused = 1;\n' };
    const result = runHook('lint', { files });
    assert.equal(result.status, 2);
    assert.match(result.stderr, /failed \(ESLint \.\)[\s\S]*no-unused-vars/);
  });

  it('never starts for an untracked file the session did not edit', () => {
    const files = { '.claude/launch.json': '{  "x":1}\n' };
    const result = runHook('untracked', { files, edited: [] });
    assert.equal(result.status, 0);
    assert.equal(result.stdout + result.stderr, '');
  });

  it('is off in the red phase and on its own retry, and says so in the red phase', () => {
    const files = { 'src/a.mjs': 'export const   a=1\n', '.claude/state/red-phase': '' };
    const red = runHook('red', { files });
    assert.equal(red.status, 0);
    assert.match(red.message, /light check is off: \.claude\/state\/red-phase/);
    const retry = runHook('retry', {
      files: { 'src/a.mjs': 'export const   a=1\n' },
      event: { session_id: 'retry', cwd: path.join(scratch, 'retry'), stop_hook_active: true },
    });
    assert.equal(retry.status, 0);
    assert.equal(retry.stdout + retry.stderr, '');
  });

  it('keeps only existing files of this checkout, once each, outside worktrees', () => {
    const root = path.resolve('/repo');
    const exists = (full) => !full.includes('gone');
    const recorded = [
      path.join(root, 'apps/a.ts'),
      path.join(root, 'apps/a.ts'),
      'docs/b.md',
      path.join(root, 'gone.ts'),
      path.join(root, '.claude/worktrees/w/apps/c.ts'),
      path.resolve('/elsewhere/d.ts'),
      '',
    ].join('\n');
    assert.deepEqual(editedFiles(recorded, root, exists), ['apps/a.ts', 'docs/b.md']);
  });

  it('plans Prettier, the pinned dart format and ESLint per package config', () => {
    const configs = new Set(['', 'apps/server', 'apps/admin']);
    const plan = planChecks(
      [
        'apps/server/src/a.ts',
        'apps/server/test/b.test.ts',
        'apps/admin/src/c.tsx',
        'scripts/d.mjs',
        'packages/core_auth/lib/e.dart',
        'docs/f.md',
      ],
      (dir) => configs.has(dir),
    );
    assert.deepEqual(plan.dart, ['packages/core_auth/lib/e.dart']);
    assert.equal(plan.prettier.length, 5);
    assert.deepEqual(Object.fromEntries(plan.eslint), {
      'apps/server': ['src/a.ts', 'test/b.test.ts'],
      'apps/admin': ['src/c.tsx'],
      '': ['scripts/d.mjs'],
    });
    assert.equal(planChecks(['a.ts'], () => false).eslint.size, 0);
  });

  it('says in one line what it checked, and reminds once per unverified code tree', () => {
    const counts = { Prettier: 3, 'dart format': 0, ESLint: 1 };
    assert.equal(
      summary({ files: 3, counts, failed: [], seconds: 2.345 }),
      'Light check of 3 edited files (Prettier 3, ESLint 1): passed in 2.3 s.',
    );
    assert.equal(
      summary({ files: 1, counts: {}, failed: ['Prettier'], seconds: 1, notes: ['x.'] }),
      'Light check of 1 edited file (nothing to check): failed (Prettier) in 1.0 s. x.',
    );
    const tree = { code: true, green: false, fingerprint: 'f', reminded: '' };
    assert.equal(needsReminder(tree), true);
    assert.equal(needsReminder({ ...tree, reminded: 'f' }), false);
    assert.equal(needsReminder({ ...tree, green: true }), false);
    assert.equal(needsReminder({ ...tree, code: false }), false);
    assert.equal(needsReminder({ ...tree, fingerprint: undefined }), false);
    assert.ok(MAX_FILES >= 10);
  });

  it('keeps edits recorded while the check ran for the next turn', () => {
    const dir = path.join(scratch, 'clear');
    const root = path.join(scratch, 'clear-root');
    recordEdit('s', 'a.ts', dir);
    const seen = readFileSync(editsFile('s', dir), 'utf8');
    recordEdit('s', 'b.ts', dir);
    clearEdits('s', seen, dir);
    assert.equal(shouldCheck({ session_id: 's' }, root, dir), true);
    clearEdits('s', readFileSync(editsFile('s', dir), 'utf8'), dir);
    assert.equal(shouldCheck({ session_id: 's' }, root, dir), false);
  });

  it('cuts a long step to its failures and its end, never the server log', () => {
    const lines = Array.from({ length: 400 }, (_, i) => `line ${i}`);
    lines[50] = ' FAIL src/a.test.ts > adds';
    lines[100] = '[WebServer] http proxy error: ECONNREFUSED';
    const out = cut(lines.join('\n'), 'C:/out.log');
    assert.match(out, /FAIL src\/a\.test\.ts/);
    assert.match(out, /line 399/);
    assert.doesNotMatch(out, /line 200\n/);
    assert.doesNotMatch(out, /WebServer/);
    assert.match(out, /whole output is in C:\/out\.log/);
    assert.equal(cut('short\noutput', 'x'), 'short\noutput');
  });
});

describe('session end', () => {
  it('warns about uncommitted work and never blocks', () => {
    const repo = path.join(scratch, 'end');
    mkdirSync(repo, { recursive: true });
    spawnSync('git', ['init', '--quiet'], { cwd: repo });
    writeFileSync(path.join(repo, 'a.txt'), 'x');
    const result = runScript('session-end.mjs', { cwd: repo }, { CLAUDE_PROJECT_DIR: repo });
    assert.equal(result.status, 0);
    assert.match(result.stderr, /1 uncommitted change/);
  });

  it('warns about a left red phase or locked tests, not about an emptied list', () => {
    const repo = path.join(scratch, 'end-state');
    const state = path.join(repo, '.claude', 'state');
    mkdirSync(state, { recursive: true });
    spawnSync('git', ['init', '--quiet'], { cwd: repo });
    const run = () =>
      runScript('session-end.mjs', { cwd: repo }, { CLAUDE_PROJECT_DIR: repo }).stderr;

    writeFileSync(path.join(state, 'locked-tests.txt'), '\n');
    assert.doesNotMatch(run(), /locked-tests/);
    writeFileSync(path.join(state, 'locked-tests.txt'), 'apps/server/a.test.ts\n');
    assert.match(run(), /locked-tests\.txt is still there/);
    writeFileSync(path.join(state, 'red-phase'), '');
    assert.match(run(), /red-phase is still there/);
  });
});
