#!/usr/bin/env node
// Generates everything that is derived from devices.json, brand/icon-1024.png and fixtures/*.json:
//   resources/drawables/launcher_icon.png      the fallback launcher icon (largest size)
//   resources-icons/icon-<n>/...               one launcher icon per size the supported watches ask for
//   store/icon-500.png                         the Connect IQ Store listing icon
//   monkey.jungle, monkey.test.jungle, monkey.demo.jungle   map every device to the icon folder of its size
//   manifest.xml                               the <iq:products> list (between the markers)
//   tests/Fixtures.mc, demo/DemoFixture.mc     the api contract's example answers as Monkey C dictionaries
// Zero dependencies (Node 18+, built-in zlib only). Run: node scripts/generate.mjs
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { inflateSync, deflateSync, crc32 } from 'node:zlib';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const devices = JSON.parse(readFileSync(join(root, 'devices.json'), 'utf8'));

/** Decodes an 8-bit, non-interlaced PNG (palette, RGB or RGBA) to straight RGBA. */
function decodePng(buffer) {
  let offset = 8;
  let header = null;
  let palette = null;
  let transparency = null;
  const data = [];
  while (offset < buffer.length) {
    const length = buffer.readUInt32BE(offset);
    const type = buffer.toString('latin1', offset + 4, offset + 8);
    const body = buffer.subarray(offset + 8, offset + 8 + length);
    if (type === 'IHDR') {
      header = { width: body.readUInt32BE(0), height: body.readUInt32BE(4), depth: body[8], color: body[9], interlace: body[12] };
    } else if (type === 'PLTE') palette = body;
    else if (type === 'tRNS') transparency = body;
    else if (type === 'IDAT') data.push(body);
    offset += 12 + length;
  }
  const channels = { 2: 3, 3: 1, 6: 4 }[header.color];
  if (header.depth !== 8 || header.interlace !== 0 || !channels) throw new Error('Unsupported PNG: need 8-bit, non-interlaced, palette/RGB/RGBA');
  const { width, height } = header;
  const raw = inflateSync(Buffer.concat(data));
  const stride = width * channels;
  const pixels = Buffer.alloc(stride * height);
  for (let y = 0; y < height; y++) {
    const filter = raw[y * (stride + 1)];
    for (let x = 0; x < stride; x++) {
      const value = raw[y * (stride + 1) + 1 + x];
      const left = x >= channels ? pixels[y * stride + x - channels] : 0;
      const up = y > 0 ? pixels[(y - 1) * stride + x] : 0;
      const upLeft = x >= channels && y > 0 ? pixels[(y - 1) * stride + x - channels] : 0;
      let predicted = 0;
      if (filter === 1) predicted = left;
      else if (filter === 2) predicted = up;
      else if (filter === 3) predicted = (left + up) >> 1;
      else if (filter === 4) {
        const p = left + up - upLeft;
        const pa = Math.abs(p - left);
        const pb = Math.abs(p - up);
        const pc = Math.abs(p - upLeft);
        predicted = pa <= pb && pa <= pc ? left : pb <= pc ? up : upLeft;
      }
      pixels[y * stride + x] = (value + predicted) & 255;
    }
  }
  const rgba = Buffer.alloc(width * height * 4);
  for (let i = 0; i < width * height; i++) {
    if (channels === 1) {
      const index = pixels[i];
      rgba[i * 4] = palette[index * 3];
      rgba[i * 4 + 1] = palette[index * 3 + 1];
      rgba[i * 4 + 2] = palette[index * 3 + 2];
      rgba[i * 4 + 3] = transparency && index < transparency.length ? transparency[index] : 255;
    } else {
      rgba[i * 4] = pixels[i * channels];
      rgba[i * 4 + 1] = pixels[i * channels + 1];
      rgba[i * 4 + 2] = pixels[i * channels + 2];
      rgba[i * 4 + 3] = channels === 4 ? pixels[i * channels + 3] : 255;
    }
  }
  return { width, height, rgba };
}

/** Area-average downscale to size x size, on premultiplied alpha so transparent corners do not darken the edge. */
function resize(image, size) {
  const out = Buffer.alloc(size * size * 4);
  const scale = image.width / size;
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const x0 = x * scale, x1 = (x + 1) * scale, y0 = y * scale, y1 = (y + 1) * scale;
      let r = 0, g = 0, b = 0, a = 0, area = 0;
      for (let sy = Math.floor(y0); sy < Math.ceil(y1); sy++) {
        const wy = Math.min(sy + 1, y1) - Math.max(sy, y0);
        for (let sx = Math.floor(x0); sx < Math.ceil(x1); sx++) {
          const weight = wy * (Math.min(sx + 1, x1) - Math.max(sx, x0));
          const i = (sy * image.width + sx) * 4;
          const alpha = image.rgba[i + 3] / 255;
          r += image.rgba[i] * alpha * weight;
          g += image.rgba[i + 1] * alpha * weight;
          b += image.rgba[i + 2] * alpha * weight;
          a += alpha * weight;
          area += weight;
        }
      }
      const o = (y * size + x) * 4;
      out[o] = a > 0 ? Math.round(r / a) : 0;
      out[o + 1] = a > 0 ? Math.round(g / a) : 0;
      out[o + 2] = a > 0 ? Math.round(b / a) : 0;
      out[o + 3] = Math.round((a / area) * 255);
    }
  }
  return { width: size, height: size, rgba: out };
}

function chunk(type, body) {
  const head = Buffer.alloc(8);
  head.writeUInt32BE(body.length, 0);
  head.write(type, 4, 'latin1');
  const tail = Buffer.alloc(4);
  tail.writeUInt32BE(crc32(Buffer.concat([head.subarray(4), body])) >>> 0, 0);
  return Buffer.concat([head, body, tail]);
}

function encodePng(image) {
  const header = Buffer.alloc(13);
  header.writeUInt32BE(image.width, 0);
  header.writeUInt32BE(image.height, 4);
  header[8] = 8;
  header[9] = 6;
  const stride = image.width * 4;
  const raw = Buffer.alloc((stride + 1) * image.height);
  for (let y = 0; y < image.height; y++) image.rgba.copy(raw, y * (stride + 1) + 1, y * stride, (y + 1) * stride);
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', header),
    chunk('IDAT', deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

function write(path, content) {
  mkdirSync(dirname(join(root, path)), { recursive: true });
  writeFileSync(join(root, path), content);
}

// The Crossly Shop mark fills its square (a white and a green stroke crossing on near-black), so every size is a
// plain downscale of the one source image.
const original = decodePng(readFileSync(join(root, 'brand/icon-1024.png')));
const sizes = [...new Set(devices.map((device) => device.icon))].sort((a, b) => a - b);
const largest = sizes[sizes.length - 1];
const drawables = '<drawables>\n    <bitmap id="LauncherIcon" filename="launcher_icon.png" />\n</drawables>\n';

for (const size of sizes) {
  write(`resources-icons/icon-${size}/launcher_icon.png`, encodePng(resize(original, size)));
  write(`resources-icons/icon-${size}/drawables.xml`, drawables);
}
write('resources/drawables/launcher_icon.png', encodePng(resize(original, largest)));
write('resources/drawables/drawables.xml', drawables);
write('store/icon-500.png', encodePng(resize(original, 500)));

// --- fixtures: the api contract's example answers, as Monkey C dictionaries ---------------------------------------
// fixtures/*.json are the examples of the buyer glance contract, verbatim. The unit tests and the demo build read
// them through the generated files below, so the Monkey C copies cannot drift from the JSON.
function monkey(value, indent) {
  const pad = ' '.repeat(indent);
  if (value === null) return 'null';
  if (typeof value === 'boolean') return String(value);
  if (typeof value === 'number') {
    if (!Number.isInteger(value)) throw new Error(`fixtures hold whole numbers only, found ${value}`);
    return Math.abs(value) > 2147483647 ? `${value}l` : String(value);
  }
  if (typeof value === 'string') {
    if (!/^[\x20-\x7e]*$/.test(value)) throw new Error(`fixture text must be printable ASCII: ${value}`);
    return JSON.stringify(value);
  }
  if (Array.isArray(value)) {
    if (value.length === 0) return '([] as Array<Dictionary>)';
    return `([\n${value.map((item) => `${pad}    ${monkey(item, indent + 4)}`).join(',\n')}\n${pad}] as Array<Dictionary>)`;
  }
  const entries = Object.entries(value);
  if (entries.length === 0) return '({} as Dictionary)';
  return `({\n${entries.map(([key, item]) => `${pad}    ${JSON.stringify(key)} => ${monkey(item, indent + 4)}`).join(',\n')}\n${pad}} as Dictionary)`;
}

const fixtureFiles = [
  ['empty', 'empty.json', 'An empty account (signed in, nothing going on).'],
  ['busy', 'busy.json', 'A busy account, asked with orders=3&limit=2.'],
  ['ordersOnly', 'orders-only.json', 'A token that holds buyer:orders:read only, asked with orders=0.'],
  ['invalidToken', '401-invalid-token.json', 'The 401 body of an unknown, revoked or expired token.'],
  ['missingAuthorization', '401-missing-authorization.json', 'The 401 body of a request with no Authorization header.'],
  ['phoneDoorUnauthorized', '401-phone-door.json', "The phone-fed door's 401 body (same envelope, with a correlationId)."],
  ['insufficientScope', '403-insufficient-scope.json', 'The 403 body of a token that holds none of the four scopes.'],
  ['rateLimited', '429-rate-limiter.json', "The rate limiter's 429 body: `error` is a string there."],
];
const fixtures = Object.fromEntries(fixtureFiles.map(([name, file]) => [name, JSON.parse(readFileSync(join(root, 'fixtures', file), 'utf8'))]));
const generatedNote = '// Generated by scripts/generate.mjs from fixtures/*.json. Do not edit by hand.\n';

write('tests/Fixtures.mc', [
  generatedNote + "// The example answers of the buyer glance contract. Each call builds a new dictionary, so a test may change it.",
  'import Toybox.Lang;',
  '',
  'module Fixtures {',
  ...fixtureFiles.map(([name, file, note]) => `\n    //! ${note} (fixtures/${file})\n    function ${name}() as Dictionary {\n        return ${monkey(fixtures[name], 8)};\n    }`),
  '}',
  '',
].join('\n'));

// The demo build is what the store screenshots are taken from, and a store listing must not show other companies'
// product names. So the demo shows the contract's examples with the item titles of fixtures/demo-titles.json
// (brand name -> plain description). The unit tests keep reading the examples verbatim.
const demoTitles = Object.entries(JSON.parse(readFileSync(join(root, 'fixtures', 'demo-titles.json'), 'utf8')));
function neutral(value) {
  if (typeof value === 'string') return demoTitles.reduce((text, [from, to]) => text.split(from).join(to), value);
  if (Array.isArray(value)) return value.map(neutral);
  if (value && typeof value === 'object') return Object.fromEntries(Object.entries(value).map(([key, item]) => [key, neutral(item)]));
  return value;
}
const demoFixtures = { busy: neutral(fixtures.busy), ordersOnly: neutral(fixtures.ordersOnly), empty: fixtures.empty };

// The same reading of the busy example as Summary.fromBody.
const busy = demoFixtures.busy;
const demoSummary = {
  h: busy.headline.kind === 'none' ? '' : busy.headline.text,
  ra: busy.refreshAfterSeconds,
  o: busy.orders.count,
  f: busy.offers.awaitingYou + busy.offers.toPay,
  p: busy.priceDrops.count,
  u: busy.unreadMessages,
};
write('demo/DemoFixture.mc', [
  generatedNote + '// Demo build only: the example answers the demo shows, and the summary of the busy one for the glance.',
  'import Toybox.Lang;',
  '',
  '(:demo, :glance)',
  'module DemoSummary {',
  '',
  '    function get() as Dictionary {',
  `        return ${monkey(demoSummary, 8)};`,
  '    }',
  '}',
  '',
  '(:demo)',
  'module DemoFixture {',
  ...['busy', 'ordersOnly', 'empty'].map((name) => `\n    function ${name}() as Dictionary {\n        return ${monkey(demoFixtures[name], 8)};\n    }`),
  '}',
  '',
].join('\n'));

function jungle(note, sourcePath, exclude) {
  return [
    '# Generated by scripts/generate.mjs from devices.json. Do not edit by hand.',
    `# ${note}`,
    'project.manifest = manifest.xml',
    '',
    `base.sourcePath = ${sourcePath}`,
    'base.resourcePath = resources',
    ...(exclude ? [`base.excludeAnnotations = ${exclude}`] : []),
    '',
    '# Each watch gets the launcher icon drawn at exactly the size it asks for.',
    ...devices.map((device) => `${device.id}.resourcePath = $(${device.id}.resourcePath);resources-icons/icon-${device.icon}`),
    '',
  ].join('\n');
}
write('monkey.jungle', jungle('The app as it ships.', 'source', null));
write('monkey.test.jungle', jungle('The app plus the unit tests (tests/). Build with monkeyc -t.', 'source;tests', null));
write('monkey.demo.jungle', jungle('Demo build: sample data instead of the network, for screenshots. Never ship this build.', 'source;demo', 'live'));

const manifestPath = join(root, 'manifest.xml');
const manifest = readFileSync(manifestPath, 'utf8');
const products = devices.map((device) => `            <iq:product id="${device.id}"/>`).join('\n');
const next = manifest.replace(/(<iq:products>)[\s\S]*?(\s*<\/iq:products>)/, `$1\n${products}$2`);
writeFileSync(manifestPath, next);

console.log(`icons: ${sizes.join(', ')} px; devices: ${devices.length}; fixtures: ${fixtureFiles.length}`);
