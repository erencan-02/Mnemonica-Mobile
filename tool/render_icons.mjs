#!/usr/bin/env node
/**
 * Renders the icon and splash images from assets/icon/logo.svg: the full icon (iOS, older Android),
 * the adaptive Android foreground (logo within the central safe zone) and the splash logo. Then
 * `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create` make every size.
 * Needs sharp: `npm install --no-save sharp`, then `node tool/render_icons.mjs`.
 */
import {createRequire} from 'node:module';
import {dirname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const require = createRequire(import.meta.url);
const sharp = require('sharp');

const dir = join(resolve(dirname(fileURLToPath(import.meta.url)), '..'), 'assets/icon');
const GREEN = '#2e8555';
const logo = (size) => sharp(join(dir, 'logo.svg')).resize(size, size).png().toBuffer();

/** A square of `size`, filled with `background` (transparent if none), the logo at `share` of its width in the middle. */
async function render(file, size, background, share) {
  const base = sharp({create: {width: size, height: size, channels: 4, background: background ?? {r: 0, g: 0, b: 0, alpha: 0}}});
  await base.composite([{input: await logo(Math.round(size * share)), gravity: 'center'}]).png().toFile(join(dir, file));
}

await render('icon.png', 1024, GREEN, 0.9);
await render('icon-foreground.png', 1024, undefined, 0.62);
// The splash logo: the icon as a rounded square, so it shows on light and dark backgrounds.
const tile = Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"><rect width="512" height="512" rx="112" fill="${GREEN}"/></svg>`);
await sharp({create: {width: 768, height: 768, channels: 4, background: {r: 0, g: 0, b: 0, alpha: 0}}})
  .composite([{input: tile, gravity: 'center'}, {input: await logo(460), gravity: 'center'}])
  .png()
  .toFile(join(dir, 'splash.png'));
console.log(`Rendered icon.png, icon-foreground.png and splash.png in ${dir}`);
