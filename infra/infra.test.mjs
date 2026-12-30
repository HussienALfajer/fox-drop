// The deployment rules a machine can check (architecture §15.5, §17.2).
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { test } from 'node:test';
import { parse } from 'yaml';
import { ratio } from '@fox-drop/tokens/values';
import { LOOKS, SIGNS, sprite } from './maps/signs.mjs';
import { colours, mapStyle, orderStyle, STYLES } from './maps/style.mjs';

const read = (path) => readFileSync(new URL(path, import.meta.url), 'utf8');
// An nginx file without its comments.
const directives = (path) => read(path).replace(/#.*$/gm, '');
const compose = parse(read('compose.yaml'), { merge: true });
const osrm = parse(read('osrm/compose.yaml'), { merge: true });
const services = [compose, osrm].flatMap((file) => Object.entries(file.services));

test('every published port listens on 127.0.0.1 only', () => {
  // Docker bypasses the host firewall: a port on 0.0.0.0 is public.
  for (const [name, service] of services) {
    for (const port of service.ports ?? []) {
      assert.match(String(port), /^127\.0\.0\.1:/, `${name} publishes ${port}`);
    }
  }
});

test('every container has a memory limit', () => {
  // The server is shared with other sites (architecture §22 item 10).
  for (const [name, service] of services) {
    assert.ok(service.mem_limit, `${name} has no mem_limit`);
  }
});

test('the database image is the one development and the tests use', () => {
  const development = parse(read('../compose.yaml'));
  assert.equal(compose.services.postgres.image, development.services.postgres.image);
});

test('OSRM runs the image development uses, for every vehicle', () => {
  const development = parse(read('../compose.yaml'), { merge: true });
  const routed = ['osrm-car', 'osrm-motorbike', 'osrm-bicycle', 'osrm-walking'];
  for (const name of [...routed, 'build']) {
    assert.equal(osrm.services[name].image, development.services['osrm-car'].image, name);
  }
  // The server's OSRM_<VEHICLE>_URL names a routed service, which joins
  // every environment's own network to OSRM (§17.2: staging never reaches
  // production's containers).
  const environment = compose['x-server-environment'];
  const environments = readdirSync(new URL('environments/', import.meta.url)).map((file) =>
    file.replace(/\.env$/, ''),
  );
  for (const name of routed) {
    const vehicle = name.replace('osrm-', '').toUpperCase();
    assert.equal(environment[`OSRM_${vehicle}_URL`], `http://${name}:5000`);
    assert.deepEqual(osrm.services[name].networks.toSorted(), environments.toSorted(), name);
  }
  for (const env of environments) {
    assert.deepEqual(osrm.networks[env], { name: `foxdrop-osrm-${env}`, external: true });
  }
  // Frozen: Compose refuses an existing network whose declaration changed.
  assert.deepEqual(compose.networks.osrm, { name: 'foxdrop-osrm-${FOXDROP_ENV:?}' });
});

test("Centrifugo runs development's image and calls this environment's API", () => {
  const development = parse(read('../compose.yaml'), { merge: true });
  const centrifugo = compose.services.centrifugo;
  assert.equal(centrifugo.image, development.services.centrifugo.image);
  // The proxies reach the API on the environment's own network, and the
  // server publishes to this Centrifugo (§6.1).
  const proxies = JSON.parse(centrifugo.environment.CENTRIFUGO_PROXIES);
  assert.deepEqual(
    proxies.map((proxy) => [proxy.name, proxy.endpoint]),
    [
      ['merchant', 'http://api:3000/v1/merchant/realtime/subscribe'],
      ['customer', 'http://api:3000/v1/customer/realtime/subscribe'],
      ['captain', 'http://api:3000/v1/captain/realtime/subscribe'],
      ['admin', 'http://api:3000/v1/admin/realtime/subscribe'],
    ],
  );
  // Browsers connect only from the panel's and the portal's origins.
  assert.equal(
    centrifugo.environment.CENTRIFUGO_CLIENT_ALLOWED_ORIGINS,
    'https://${ADMIN_HOST:?} https://${PORTAL_HOST:?}',
  );
  // Only the API and the worker get its settings, and only the API the
  // token and proxy secrets.
  const realtime = (name) =>
    Object.keys(compose.services[name].environment)
      .filter((key) => key.startsWith('CENTRIFUGO_'))
      .toSorted();
  assert.deepEqual(realtime('api'), [
    'CENTRIFUGO_API_KEY',
    'CENTRIFUGO_API_URL',
    'CENTRIFUGO_PROXY_SECRET',
    'CENTRIFUGO_TOKEN_SECRET',
  ]);
  assert.deepEqual(realtime('worker'), ['CENTRIFUGO_API_KEY', 'CENTRIFUGO_API_URL']);
  for (const name of ['dispatcher', 'otp-sender']) assert.deepEqual(realtime(name), []);
  assert.equal(compose.services.api.environment.CENTRIFUGO_API_URL, 'http://centrifugo:8000/api');
});

test('nginx replaces X-Forwarded-For with the address it sees', () => {
  // The API believes the header from nginx, so only the address nginx saw may be in it.
  for (const file of readdirSync(new URL('nginx/', import.meta.url))) {
    assert.doesNotMatch(directives(`nginx/${file}`), /\$proxy_add_x_forwarded_for/, file);
  }
  assert.match(read('nginx/proxy.conf'), /^proxy_set_header X-Forwarded-For \$remote_addr;$/m);
});

test("Docker picks the gateways of the API's networks", () => {
  // The API trusts the first address of each of its networks as nginx's
  // (apps/server/src/http/trusted-proxies.ts), which a gateway set here may not be.
  assert.equal(compose.services.api.network_mode, undefined);
  for (const name of compose.services.api.networks) {
    assert.equal(compose.networks[name]?.ipam, undefined, name);
  }
});

test("no nginx log keeps a request's query string (§15.3)", () => {
  // The customer app sends its delivery point in the query, and a log line
  // holds the client's address.
  const format = directives('nginx/log-format.conf');
  const line = /log_format foxdrop ([^;]*);/.exec(format)[1];
  assert.deepEqual(
    [...line.matchAll(/\$\{?(\w+)/g)].map(([, name]) => name),
    [
      'remote_addr',
      'remote_user',
      'time_local',
      'request_method',
      'foxdrop_path',
      'server_protocol',
      'status',
      'body_bytes_sent',
      'http_user_agent',
    ],
  );
  assert.match(format, /map \$request_uri \$foxdrop_path \{\s*"~\^\(\?<(\w+)>\[\^\?\]\*\)" \$\1;/);
  for (const file of readdirSync(new URL('nginx/', import.meta.url))) {
    for (const [directive] of directives(`nginx/${file}`).matchAll(/\baccess_log [^;]*;/g)) {
      assert.match(directive, /^access_log (off|\S+ foxdrop);$/, `${file}: ${directive}`);
    }
  }
  // A server without an access_log takes the machine's own, in the default
  // format: each names ours, itself or through the shared snippet.
  assert.match(directives('nginx/server.conf.template'), /^access_log \S+ foxdrop;$/m);
  for (const file of ['nginx/site.conf.template', 'nginx/bootstrap.conf.template']) {
    const servers = [...directives(file).matchAll(/^server \{$([\s\S]*?)^\}$/gm)];
    assert.ok(servers.length > 0);
    for (const [, server] of servers) {
      assert.match(
        server,
        /^ {4}(access_log \S+ foxdrop|include snippets\/foxdrop-\$\{FOXDROP_ENV\}-server\.conf);$/m,
        file,
      );
    }
  }
  assert.match(directives('web/spa.conf'), /^access_log off;$/m);
});

test('a refused nginx configuration takes every file the provisioning installed back', () => {
  const provision = read('server/provision.sh');
  const [, saved] = /^nginx_files=\(\n([\s\S]*?)^\)$/m.exec(provision);
  const [, body] = /^apply_nginx\(\) \{\n([\s\S]*?)^\}$/m.exec(provision);
  const installed = [
    ...body.matchAll(/^ {2}(?:install -m 644|render) .*?"?(\/etc\/nginx\/[^"\s]+)"?$/gm),
  ].map(([, file]) => file);
  assert.ok(installed.includes('/etc/nginx/conf.d/foxdrop-log-format.conf'));
  const files = saved.split('\n').map((each) => each.trim().replaceAll('"', ''));
  for (const file of installed) assert.ok(files.includes(file), `${file} is not in nginx_files`);
});

test("a customer's point reaches no error log (§15.3)", () => {
  // nginx writes the whole request line in its error log, in a format nobody
  // can change, so the routes that carry a customer's point write none about a
  // request.
  const api = directives('nginx/api.conf.template');
  const customer = /^location \/v1\/customer\/ \{$([\s\S]*?)^\}$/m.exec(api)[1];
  assert.match(
    customer,
    /^ {4}error_log \/var\/log\/nginx\/foxdrop-\$\{FOXDROP_ENV\}\.error\.log emerg;$/m,
  );
  const everyFile = [
    api,
    ...['server', 'site'].map((name) => directives(`nginx/${name}.conf.template`)),
  ];
  // nginx gives its open log files to its worker user at each rotation: never
  // a device of the shared machine.
  assert.doesNotMatch(everyFile.join('\n'), /_log \/dev\//);
  // The locations nginx would choose over it: an exact one, a longer prefix,
  // any regular expression.
  const rivals = [...everyFile.join('\n').matchAll(/\blocation (?:(=|\^~|~\*?) )?"?(\S+?)"? \{/g)]
    .map(([, kind = '', target]) => ({ kind, target }))
    .filter(({ kind, target }) => kind !== '' || target.startsWith('/v1/customer/'))
    .filter(({ target }) => target !== '/v1/customer/');
  const wins = ({ kind, target }, path) => {
    if (kind === '=') return path === target;
    if (kind.startsWith('~')) return new RegExp(target, kind === '~*' ? 'i' : '').test(path);
    return path.startsWith(target);
  };
  assert.ok(rivals.some((rival) => wins(rival, '/v1/customer/auth/code')));
  const { paths } = JSON.parse(read('../packages/api-schema/openapi.json'));
  const withPoint = Object.entries(paths)
    .filter(([, methods]) =>
      Object.values(methods).some((route) =>
        route.parameters?.some(({ in: where, name }) => where === 'query' && name === 'latitude'),
      ),
    )
    .map(([path]) => path);
  assert.ok(withPoint.includes('/v1/customer/location'));
  for (const path of withPoint) {
    // The panel's fee preview: a point the operator picks, no customer's.
    if (path === '/v1/admin/delivery-fees/preview') continue;
    assert.ok(path.startsWith('/v1/customer/'), `${path} takes a point outside /v1/customer/`);
    for (const rival of rivals) {
      assert.ok(!wins(rival, path), `location ${rival.kind} ${rival.target} takes ${path}`);
    }
  }
});

test('OSRM does not log its requests, whose path is the two points', () => {
  for (const name of ['osrm-car', 'osrm-motorbike', 'osrm-bicycle', 'osrm-walking']) {
    const { command } = osrm.services[name];
    assert.equal(command[command.indexOf('--verbosity') + 1], 'ERROR', name);
  }
});

test('every environment names the settings compose.yaml and nginx need', () => {
  const needed = [
    'FOXDROP_ENV',
    'ADMIN_HOST',
    'PORTAL_HOST',
    'API_HOST',
    'API_PORT',
    'ADMIN_PORT',
    'PORTAL_PORT',
    'CENTRIFUGO_PORT',
    // The object storage and imgproxy, behind nginx (architecture §5.8).
    'STORAGE_PORT',
    'IMGPROXY_PORT',
    // The storage's website endpoint behind /maps/ (architecture §7.2).
    'MAPS_PORT',
    // The otp-sender's reply (architecture §8.3.3 item 9); may be empty.
    'SUPPORT_WHATSAPP_NUMBER',
    // The apps' support call button (AP §9.13 contact info); may be empty.
    'SUPPORT_PHONE_NUMBER',
    // App Check (architecture §8.3.3 item 1); may be empty.
    'FIREBASE_PROJECT_NUMBER',
    // The staging APKs' Firebase project (the deploy skill); may be empty.
    'FIREBASE_PROJECT_ID',
  ];
  for (const file of readdirSync(new URL('environments/', import.meta.url))) {
    const keys = read(`environments/${file}`)
      .split('\n')
      .filter((line) => /^[A-Z_]+=/.test(line))
      .map((line) => line.split('=')[0]);
    assert.deepEqual(keys.toSorted(), needed.toSorted(), file);
  }
});

test("the storage and imgproxy run development's images and configuration", () => {
  const development = parse(read('../compose.yaml'), { merge: true });
  for (const name of ['storage', 'imgproxy']) {
    assert.equal(compose.services[name].image, development.services[name].image, name);
  }
  assert.ok(compose.services.storage.volumes.includes('./storage/garage.toml:/etc/garage.toml:ro'));
  assert.ok(
    development.services.storage.volumes.includes(
      '${GARAGE_CONFIG:-./infra/storage/garage.toml}:/etc/garage.toml:ro',
    ),
  );
  assert.equal(compose.services.imgproxy.env_file, './imgproxy/imgproxy.env');
  assert.equal(development.services.imgproxy.env_file, 'infra/imgproxy/imgproxy.env');
});

test("the storage's keys reach only the processes that use them (§15)", () => {
  const holders = (variable) =>
    Object.entries(compose.services)
      .filter(([, service]) =>
        Object.values(service.environment ?? {}).some((value) =>
          String(value).includes(`\${${variable}:`),
        ),
      )
      .map(([name]) => name)
      .toSorted();
  // The server's key reads and writes: the API signs and checks uploads and
  // signs the exports' downloads; the worker writes and removes the exports.
  // maps-publish writes the map to public-maps (§7.2).
  assert.deepEqual(holders('STORAGE_SECRET'), ['api', 'maps-publish', 'storage-setup', 'worker']);
  // The reader key: imgproxy.
  assert.deepEqual(holders('STORAGE_READER_SECRET'), ['imgproxy', 'storage-setup']);
  // The nightly copy's key reads private-docs: no container holds it; the
  // copy reads it from the environment file on the server (slice 2.34a).
  assert.deepEqual(holders('STORAGE_BACKUP_SECRET'), ['storage-setup']);
  assert.deepEqual(holders('GARAGE_ADMIN_TOKEN'), ['storage', 'storage-setup']);
});

test("nginx serves /media/ for exactly the files module's public folders", () => {
  const service = read('../apps/server/src/modules/files/files.service.ts');
  const folders = /const folders[^{]*\{([^}]*)\}/.exec(service)[1];
  const privatePurposes = /PRIVATE_PURPOSES[^=]*=\s*\[([^\]]*)\]/.exec(service)[1];
  const published = [...folders.matchAll(/(\w+): '([^']+)'/g)]
    .filter(([, purpose]) => !privatePurposes.includes(`'${purpose}'`))
    .map(([, , folder]) => folder)
    .sort();
  const served = /\/plain\/\(([^)]*)\)\//.exec(read('nginx/api.conf.template'))[1];
  assert.deepEqual(served.split('|').sort(), published);
});

test("imgproxy's widths are the ones the panel and the customer app ask for", () => {
  const presets = /^IMGPROXY_PRESETS=(.*)$/m.exec(read('imgproxy/imgproxy.env'))[1];
  const widths = presets.split(',').map((preset) => {
    const [name, options] = preset.split('=');
    const width = Number(/width:(\d+)/.exec(options)[1]);
    assert.equal(name, `w${width}`);
    return width;
  });
  const list = (text) => JSON.parse(`[${/\[(\d+(?:, \d+)*)\]/.exec(text)[1]}]`);
  assert.deepEqual(list(read('../apps/admin/src/media.ts')), widths);
  assert.deepEqual(list(read('../apps/customer/lib/src/media.dart')), widths);
});

test('the map style is the one maps/style.mjs writes, on our own storage only', () => {
  // Run `pnpm --filter @fox-drop/infra maps:style` after updating
  // @protomaps/basemaps (architecture §7.2).
  const style = JSON.parse(read('maps/style.json'));
  assert.deepEqual(style, mapStyle());
  // No outside host at run time: the source, the glyphs and the sprite are
  // under the environment's /maps/ (maps-publish fills {{MAPS_URL}}).
  const urls = [style.glyphs, style.sprite, ...Object.values(style.sources).map((s) => s.url)];
  for (const url of urls) {
    assert.match(url, /^(pmtiles:\/\/)?\{\{MAPS_URL\}\}\/\{\{BUILD\}\}\//, url);
  }
  // Arabic labels first (AP §4.7).
  assert.match(JSON.stringify(style.layers), /"name:ar"/);
});

test('the customer app has the map in its own colours, by day and by night', () => {
  for (const look of LOOKS) {
    // Run `pnpm --filter @fox-drop/infra maps:style` after a change to the
    // design values or to maps/style.mjs.
    const style = JSON.parse(read(`maps/style-${look}.json`));
    assert.deepEqual(style, orderStyle(look), look);
    const urls = [style.glyphs, style.sprite, ...Object.values(style.sources).map((s) => s.url)];
    for (const url of urls) {
      assert.match(url, /^(pmtiles:\/\/)?\{\{MAPS_URL\}\}\/\{\{BUILD\}\}\//, url);
    }
    assert.equal(Object.values(style.sources)[0].attribution, '© OpenStreetMap');
    assert.match(JSON.stringify(style.layers), /"name:ar"/);
  }
});

test('the map build takes every style, and the fonts and signs it names', () => {
  const build = read('maps/build.sh');
  const image = read('maps/Dockerfile');
  assert.deepEqual(STYLES, ['style', 'style-day', 'style-night']);
  // A glob in both, so that a style added later is not forgotten.
  assert.match(image, /^COPY build\.sh style\*\.json \/maps\/$/m);
  assert.match(image, /^COPY sprites \/maps\/sprites$/m);
  assert.match(build, /grep -oh '"Noto Sans\[\^"\]\*"' \/maps\/style\*\.json/);
  assert.match(build, /cp \/maps\/sprites\/\* "\$out\/sprites\/"/);
  for (const look of LOOKS) {
    const style = orderStyle(look);
    assert.ok(style.sprite.endsWith(`/sprites/${look}`));
    const signs = JSON.parse(read(`maps/sprites/${look}.json`));
    const layers = style.layers.filter((layer) => layer.type === 'symbol');
    for (const { layout } of layers) {
      // The brand's typeface is licensed: its glyphs never lie in a public bucket.
      for (const font of layout['text-font'] ?? []) assert.match(font, /^Noto Sans /);
    }
    const named = JSON.stringify(layers.map(({ layout }) => layout['icon-image'] ?? ''));
    for (const sign of Object.keys(SIGNS)) {
      assert.ok(signs[sign], sign);
      assert.ok(named.includes(`"${sign}"`), `no layer shows ${sign}`);
    }
  }
});

test('the signs on the map are the ones maps/signs.mjs draws', () => {
  for (const look of LOOKS) {
    for (const [scale, suffix] of [
      [1, ''],
      [2, '@2x'],
    ]) {
      const { index, png } = sprite(look, scale);
      const file = `maps/sprites/${look}${suffix}`;
      assert.deepEqual(JSON.parse(read(`${file}.json`)), index, file);
      assert.ok(png.equals(readFileSync(new URL(`${file}.png`, import.meta.url))), file);
    }
  }
});

test('the way and the names are read on every ground of the map', () => {
  for (const look of LOOKS) {
    const { grounds, roads, line, name, sign, tree } = colours(look);
    for (const [ground, colour] of Object.entries({ ...grounds, roads })) {
      const where = `${look}, ${ground}`;
      assert.ok(ratio(line, colour) >= 3, `the way: ${where}`);
      assert.ok(ratio(name, colour) >= 4.5, `a name: ${where}`);
      assert.ok(ratio(sign, colour) >= 3, `a sign: ${where}`);
    }
    assert.ok(ratio(tree, grounds.green) >= 3, `the tree: ${look}`);
  }
});

test('the map covers the region OSRM routes over', () => {
  const region = (text) => /^region=(.*)$/m.exec(text)[1];
  assert.equal(region(read('maps/build.sh')), region(read('osrm/cut.sh')));
});

test('nginx serves /maps/ from public-maps only, for reads', () => {
  const maps = /^location \/maps\/ \{$([\s\S]*?)^\}$/m.exec(read('nginx/api.conf.template'))[1];
  assert.match(maps, /limit_except GET \{ deny all; \}/);
  assert.match(maps, /proxy_pass http:\/\/127\.0\.0\.1:\$\{MAPS_PORT\}\/;/);
  assert.match(maps, /proxy_set_header Host public-maps;/);
  // Its own rate limit, so the map never uses up the API's (limits.conf).
  assert.match(maps, /limit_req zone=foxdrop_\$\{FOXDROP_ENV\}_maps /);
  assert.match(read('nginx/limits.conf.template'), /zone=foxdrop_\$\{FOXDROP_ENV\}_maps:/);
  // The build downloads from outside: never on the environment's network.
  assert.deepEqual(compose.services['maps-build'].networks, ['maps-build']);
  assert.ok(compose.services.storage.ports.includes('127.0.0.1:${MAPS_PORT:?}:3902'));
  const development = parse(read('../compose.yaml'));
  assert.match(development.configs['maps-nginx'].content, /proxy_set_header Host public-maps;/);
  assert.match(read('storage/garage.toml'), /^\[s3_web\]$/m);
});

test("nginx serves the portal's Excel files for reads only, from private-docs' exports/", () => {
  const site = read('nginx/site.conf.template');
  const portal = /server_name \$\{PORTAL_HOST\};([\s\S]*?)\n\}\n/.exec(site)[1];
  const exports = /location \/private-docs\/exports\/ \{([\s\S]*?)\n {4}\}/.exec(portal)[1];
  assert.match(exports, /limit_except GET \{ deny all; \}/);
  assert.match(exports, /proxy_pass http:\/\/127\.0\.0\.1:\$\{STORAGE_PORT\};/);
  assert.match(exports, /proxy_set_header Cookie "";/);
});

test("nginx serves the Windows downloads for reads only, from the publish script's folder", () => {
  const downloads = /^location \/downloads\/windows\/ \{$([\s\S]*?)^\}$/m.exec(
    read('nginx/api.conf.template'),
  )[1];
  assert.match(downloads, /limit_except GET \{ deny all; \}/);
  assert.match(downloads, /alias \/var\/www\/foxdrop-\$\{FOXDROP_ENV\}-downloads\/windows\/;/);
  const publish = read('server/windows-publish.sh');
  assert.match(publish, /^target=\/var\/www\/foxdrop-\$environment-downloads\/windows$/m);
  // The deploy key reaches it with one exact request, through its own sudo rule.
  const ssh = read('server/deploy-ssh.sh');
  assert.match(ssh, /\^\(staging\)\\ windows\$/);
  assert.match(
    read('server/provision.sh'),
    /NOPASSWD: \/usr\/local\/bin\/foxdrop-windows-publish staging" >>"\$sudoers"/,
  );
  // A PC's registration is limited like a code request.
  assert.match(
    read('nginx/api.conf.template'),
    /auth\/\(sign-in\|code\|setup\/\|windows-registration\|portal\/\(sign-in\|code\)\)/,
  );
});
