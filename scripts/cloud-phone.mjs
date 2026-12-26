#!/usr/bin/env node
// Opens the customer app of this branch on a phone at GitHub (.github/workflows/phone.yml) and
// brings its pictures back, for a machine that has no such phone: a Claude session in the cloud,
// or this computer for an iPhone. It needs `gh` signed in, as a cloud session is.
//
//   node scripts/cloud-phone.mjs [android|ios|both] [<flow file>]
//
// The flow (default apps/customer/flows/sign-in.yaml) and the code must be pushed first: the
// phone runs what GitHub has. Pictures and logs go to `<git dir>/cloud-phone/<run>/`.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readdirSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';

const say = (text) => process.stdout.write(`${text}\n`);
const git = (...args) => execFileSync('git', args, { encoding: 'utf8' }).trim();
const [, repository] = /([^/:]+\/[^/]+?)(\.git)?$/.exec(git('remote', 'get-url', 'origin'));
// Only the REST API: GitHub's proxy in a cloud session refuses what `gh run` and `gh pr` use.
const api = (route, args = [], options = {}) =>
  execFileSync('gh', ['api', `repos/${repository}/${route}`, ...args], {
    encoding: 'utf8',
    maxBuffer: 256 * 1024 * 1024,
    ...options,
  });
const json = (route, args) => JSON.parse(api(route, args));

async function main([platform = 'android', flow = 'apps/customer/flows/sign-in.yaml']) {
  assert.ok(['android', 'ios', 'both'].includes(platform), 'the phone is android, ios or both');
  assert.ok(existsSync(flow), `no flow at ${flow}`);
  const branch = git('branch', '--show-current');
  assert.notEqual(branch, 'main', 'run it from another branch: phone.yml says why');
  const pushed = git('ls-remote', 'origin', `refs/heads/${branch}`).split('\t')[0];
  assert.ok(
    branch && pushed === git('rev-parse', 'HEAD') && !git('status', '--porcelain'),
    'commit and push first: the phone runs what GitHub has',
  );

  const run = json('actions/workflows/phone.yml/dispatches', [
    '--method=POST',
    `--raw-field=ref=${branch}`,
    `--raw-field=inputs[platform]=${platform}`,
    `--raw-field=inputs[flow]=${flow}`,
    '--field=return_run_details=true',
  ]).workflow_run_id;
  say(`started: https://github.com/${repository}/actions/runs/${run}`);

  let status;
  let unanswered = 0;
  do {
    await sleep(20_000);
    try {
      status = json(`actions/runs/${run}`);
      unanswered = 0;
    } catch (error) {
      unanswered += 1; // a run lasts half an hour: a minute without an answer does not lose it
      if (unanswered === 3) throw error;
    }
  } while (status?.status !== 'completed');
  for (const job of json(`actions/runs/${run}/jobs`).jobs) {
    const good = ['success', 'skipped'];
    const stopped = job.steps.find(({ conclusion }) => !good.includes(conclusion));
    const where = stopped ? ` at «${stopped.name}»` : '';
    say(
      job.conclusion === 'success'
        ? `${job.name}: reached the end of the flow`
        : `${job.name}: ${job.conclusion}${where}, ${job.html_url}`,
    );
  }

  const folder = path.join(
    git('rev-parse', '--path-format=absolute', '--git-common-dir'),
    'cloud-phone',
    String(run),
  );
  for (const { id, name } of json(`actions/runs/${run}/artifacts`).artifacts) {
    const into = path.join(folder, name);
    mkdirSync(into, { recursive: true });
    const zip = path.join(folder, `${name}.zip`);
    writeFileSync(zip, api(`actions/artifacts/${id}/zip`, [], { encoding: 'buffer' }));
    // Windows' own tar reads a zip; Linux has unzip.
    if (process.platform === 'win32')
      execFileSync('C:\\Windows\\System32\\tar.exe', ['-xf', zip, '-C', into]);
    else execFileSync('unzip', ['-q', '-o', zip, '-d', into]);
    const pictures = readdirSync(into, { recursive: true }).filter((file) => file.endsWith('.png'));
    for (const picture of pictures.sort()) say(path.join(into, picture));
  }
  assert.equal(status.conclusion, 'success', 'the phone did not reach the end of the flow');
}

try {
  await main(process.argv.slice(2));
} catch (error) {
  process.stderr.write(`\ncloud-phone failed: ${error.message}\n`);
  process.exit(1);
}
