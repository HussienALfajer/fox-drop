import { createReadStream } from 'node:fs';
import { readdir, readFile, stat } from 'node:fs/promises';
import { extname, join, relative, sep } from 'node:path';
import { PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { PUBLIC_MAPS_BUCKET } from './storage-setup.js';

// A style names the map's public address as {{MAPS_URL}} (infra/maps/
// style*.json); publishing writes the environment's in its place.
const MAPS_URL_PLACEHOLDER = '{{MAPS_URL}}';
const STYLE = /^style[a-z-]*\.json$/;

const CONTENT_TYPES: Record<string, string> = {
  '.json': 'application/json',
  '.pbf': 'application/x-protobuf',
  '.png': 'image/png',
  '.pmtiles': 'application/vnd.pmtiles',
};

// Everything but the styles sits under its build's folder and never changes,
// so the phones keep it a year; the styles name the newest build and change
// with each one.
const IMMUTABLE = 'public, max-age=31536000, immutable';
const STYLE_CACHE = 'public, max-age=300';

export interface MapsPublishOptions {
  // The folder infra/maps/build.sh filled: the styles and the build's folder.
  dir: string;
  // The map's public address, such as https://<api host>/maps.
  mapsUrl: string;
  storageUrl: string;
  keyId: string;
  secret: string;
}

// Uploads a map build to public-maps (architecture §7.2): each file of the
// build's folder, then the styles with the environment's address, last, so
// they never name a file that is not there yet. Older builds stay; they are a few
// megabytes. Run by `run --rm maps-publish` (infra/server/maps-build.sh).
export async function publishMaps(options: MapsPublishOptions): Promise<number> {
  const mapsUrl = new URL(options.mapsUrl).href.replace(/\/+$/, '');
  const all = await filesUnder(options.dir);
  const styles: { name: string; body: string }[] = [];
  for (const name of all.filter((file) => STYLE.test(file))) {
    const text = await readFile(join(options.dir, name), 'utf8');
    const body = text.replaceAll(MAPS_URL_PLACEHOLDER, mapsUrl);
    if (body.includes('{{')) throw new Error(`${name} has a placeholder left`);
    styles.push({ name, body });
  }
  const files = all.filter((file) => !STYLE.test(file));
  if (files.length === 0 || styles.length === 0) throw new Error(`no map build in ${options.dir}`);

  const s3 = new S3Client({
    endpoint: options.storageUrl,
    region: 'garage',
    forcePathStyle: true,
    credentials: { accessKeyId: options.keyId, secretAccessKey: options.secret },
  });
  try {
    for (const file of files) {
      const contentType = CONTENT_TYPES[extname(file)];
      if (!contentType) throw new Error(`unexpected file in the map build: ${file}`);
      const path = join(options.dir, file);
      await s3.send(
        new PutObjectCommand({
          Bucket: PUBLIC_MAPS_BUCKET,
          Key: file,
          Body: createReadStream(path),
          ContentLength: (await stat(path)).size,
          ContentType: contentType,
          CacheControl: IMMUTABLE,
        }),
      );
    }
    for (const { name, body } of styles) {
      await s3.send(
        new PutObjectCommand({
          Bucket: PUBLIC_MAPS_BUCKET,
          Key: name,
          Body: body,
          ContentType: CONTENT_TYPES['.json'],
          CacheControl: STYLE_CACHE,
        }),
      );
    }
  } finally {
    s3.destroy();
  }
  return files.length + styles.length;
}

// The files under [dir] as keys: relative, with forward slashes.
async function filesUnder(dir: string): Promise<string[]> {
  const entries = await readdir(dir, { recursive: true, withFileTypes: true });
  return entries
    .filter((entry) => entry.isFile())
    .map((entry) => relative(dir, join(entry.parentPath, entry.name)).split(sep).join('/'))
    .sort();
}

// The options from the environment: MAPS_DIR, MAPS_URL, STORAGE_URL and the
// server's key (STORAGE_KEY_ID, STORAGE_SECRET).
export function mapsPublishFromEnvironment(env: NodeJS.ProcessEnv = process.env) {
  const value = (name: string) => {
    const found = env[name];
    if (!found) throw new Error(`${name} is not set`);
    return found;
  };
  return {
    dir: value('MAPS_DIR'),
    mapsUrl: value('MAPS_URL'),
    storageUrl: value('STORAGE_URL'),
    keyId: value('STORAGE_KEY_ID'),
    secret: value('STORAGE_SECRET'),
  } satisfies MapsPublishOptions;
}
