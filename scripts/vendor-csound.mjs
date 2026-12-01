// Vendor the Csound engine (csound-wasm) into ./vendor/csound-wasm.
//
// csound-wasm (https://github.com/gogins/csound-wasm — Csound 7 for
// WebAssembly, LGPL-2.1+) isn't published to npm; its repo commits the built
// release under web/. The app needs exactly one file of it: the self-contained
// CsoundAudioProcessor.js (emscripten SINGLE_FILE build, wasm inlined), which
// src/dsp/csound-render.js loads in a worker. We pin a commit and verify the
// file's SHA-256 so a rebuilt upstream can't change the shipped engine behind
// our back. To update: bump COMMIT, run with --update to print the new hash,
// paste it into SHA256, re-run, test (`node scripts/test-csound.mjs`), commit.
//
// The download is cached in ./.cache (gitignored); ./vendor is committed, like
// the rest of the engine (see vendor-engine.mjs, which also runs this).

import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO = 'gogins/csound-wasm';
const COMMIT = 'a1a91d6f584fe3077596122d58bb631028e82b63';   // v4.1.2-beta, Csound 7.0
const FILES = {
  'web/CsoundAudioProcessor.js': { as: 'CsoundAudioProcessor.js', sha256: '11e65e805e0dab2370a4dbd84ed90b40fa8b385e5e036a4b7634ae9894fe6709' },
  'copyright.txt': { as: 'copyright.txt', sha256: '041166f6da720de4d2a1ee1cb81719c344ad3c9f2415c552ada32321e9a3aa39' },
};

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const cacheDir = join(root, '.cache', 'csound-wasm', COMMIT);
const outDir = join(root, 'vendor', 'csound-wasm');
const update = process.argv.includes('--update');

const sha = (buf) => createHash('sha256').update(buf).digest('hex');

export async function vendorCsound() {
  mkdirSync(cacheDir, { recursive: true });
  mkdirSync(outDir, { recursive: true });
  for (const [path, { as, sha256 }] of Object.entries(FILES)) {
    const cached = join(cacheDir, as);
    let buf = existsSync(cached) ? readFileSync(cached) : null;
    if (!buf || (!update && sha(buf) !== sha256)) {
      const url = `https://raw.githubusercontent.com/${REPO}/${COMMIT}/${path}`;
      const res = await fetch(url);
      if (!res.ok) throw new Error(`fetch ${url}: HTTP ${res.status}`);
      buf = Buffer.from(await res.arrayBuffer());
      writeFileSync(cached, buf);
    }
    const got = sha(buf);
    if (update) console.log(`${path}  sha256 ${got}`);
    else if (got !== sha256) throw new Error(`${path}: sha256 ${got} ≠ pinned ${sha256}`);
    writeFileSync(join(outDir, as), buf);
  }
  writeFileSync(join(outDir, 'package.json'), JSON.stringify({
    name: 'csound-wasm',
    version: '4.1.2-beta',
    description: 'Csound 7 for WebAssembly (CsoundAudioProcessor.js only), vendored from ' + `https://github.com/${REPO}/tree/${COMMIT}`,
    license: 'LGPL-2.1-or-later',
  }, null, 2) + '\n');
  console.log(`✓ vendored csound-wasm @ ${COMMIT.slice(0, 7)}`);
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  vendorCsound().catch((e) => { console.error('✗ ' + e.message); process.exit(1); });
}
