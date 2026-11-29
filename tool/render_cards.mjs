#!/usr/bin/env node
/**
 * Renders the web app's SVG playing cards (public domain, ../Mnemonica/static/img/cards) to PNGs in
 * assets/cards, at 2× their 240 × 336 viewBox: sharp on phone screens, and no SVG features left to
 * Flutter's renderer. Needs sharp: `npm install --no-save sharp`, then `node tool/render_cards.mjs`.
 */
import {createRequire} from 'node:module';
import {readdirSync} from 'node:fs';
import {dirname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const require = createRequire(import.meta.url);
const sharp = require('sharp');

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const source = resolve(root, process.env.MNEMONICA_WEB_DIR ?? '../Mnemonica', 'static/img/cards');
const out = join(root, 'assets/cards');

const files = readdirSync(source).filter((file) => file.endsWith('.svg'));
for (const file of files) {
  await sharp(join(source, file), {density: 144})
    .resize(480, 672)
    .png({compressionLevel: 9, palette: true, quality: 90})
    .toFile(join(out, file.replace('.svg', '.png')));
}
console.log(`Rendered ${files.length} cards to ${out}`);
