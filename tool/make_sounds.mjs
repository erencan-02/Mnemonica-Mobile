#!/usr/bin/env node
/**
 * Writes the answer cues to assets/sounds as small WAV files: the same tones the web app plays
 * with Web Audio (a rising chime, a low buzz, a click). No dependencies: `node tool/make_sounds.mjs`.
 */
import {writeFileSync} from 'node:fs';
import {dirname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const RATE = 44100;
const VOLUME = 0.3;

const CUES = {
  correct: [{hz: 660, ms: 90}, {hz: 990, ms: 150}],
  wrong: [{hz: 180, ms: 280, wave: 'sawtooth'}],
  tick: [{hz: 1200, ms: 40, wave: 'square'}],
};

const WAVES = {
  sine: (phase) => Math.sin(2 * Math.PI * phase),
  square: (phase) => (phase % 1 < 0.5 ? 1 : -1),
  sawtooth: (phase) => 2 * (phase % 1) - 1,
};

/** Tones one after another, each with a 10 ms fade in and an exponential fade out (no clicks). */
function render(tones) {
  const samples = [];
  for (const {hz, ms, wave = 'sine'} of tones) {
    const count = Math.round((RATE * ms) / 1000);
    for (let i = 0; i < count; i++) {
      const t = i / RATE;
      const fadeIn = Math.min(1, t / 0.01);
      const fadeOut = Math.pow(0.0001 / VOLUME, Math.max(0, (t - 0.01) / (ms / 1000 - 0.01)));
      samples.push(WAVES[wave](hz * t) * VOLUME * fadeIn * Math.min(1, fadeOut));
    }
  }
  return samples;
}

function wav(samples) {
  const data = Buffer.alloc(samples.length * 2);
  samples.forEach((s, i) => data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, s)) * 32767), i * 2));
  const header = Buffer.alloc(44);
  header.write('RIFF', 0);
  header.writeUInt32LE(36 + data.length, 4);
  header.write('WAVEfmt ', 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20); // PCM
  header.writeUInt16LE(1, 22); // mono
  header.writeUInt32LE(RATE, 24);
  header.writeUInt32LE(RATE * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write('data', 36);
  header.writeUInt32LE(data.length, 40);
  return Buffer.concat([header, data]);
}

const out = join(resolve(dirname(fileURLToPath(import.meta.url)), '..'), 'assets/sounds');
for (const [name, tones] of Object.entries(CUES)) writeFileSync(join(out, `${name}.wav`), wav(render(tones)));
console.log(`Wrote ${Object.keys(CUES).join(', ')} to ${out}`);
