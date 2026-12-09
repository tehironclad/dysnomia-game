#!/usr/bin/env node
// Golden vectors for QrCode (scripts/qfn/qr_code.gd, WP 18.5): an independent encoder and decoder.
//
// Usage: node tools/golden/qr.js <dir holding node_modules with qrcode and jsqr>
//   (e.g. `npm install qrcode jsqr` in a scratch folder, then pass that folder)
// For each case, node's `qrcode` encodes the text in byte mode at a fixed level, version and mask; the rows go in
// tests/golden/qr.json ("#" dark), and `jsQR` must read them back to the same text (a check of the vectors themselves).
// The GDScript encoder must give the same modules for the same (text, level, version, mask).
'use strict';
const fs = require('fs');
const path = require('path');

const dir = process.argv[2];
if (!dir) {
  console.error('usage: node tools/golden/qr.js <dir with node_modules/qrcode and node_modules/jsqr>');
  process.exit(2);
}
const QRCode = require(path.resolve(dir, 'node_modules/qrcode'));
const jsQR = require(path.resolve(dir, 'node_modules/jsqr'));
const root = path.resolve(__dirname, '..', '..');

const plate = [
  'dysnomia plate v1',
  'chain 369',
  'block 28260286',
  'lau 0x7e5f4552091a69125d5dfcb7b8c2659029395bdf',
  'seal 9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08',
  '',
].join('\n');

const cases = [
  ['HELLO', 'L', 1, 0],
  ['dysnomia', 'M', 1, 3],
  ['Ⓐ qfn ◇', 'Q', 2, 5],
  ['https://enterdysnomia.com/plate', 'H', 4, 7],
  ['The quick brown fox jumps over the lazy dog, 0123456789.', 'M', 5, 2],
  ['x'.repeat(120), 'M', 7, 4],
  [plate, 'M', 9, 1],
  [plate, 'M', 9, 6],
  [plate, 'L', 8, 0],
  ['y'.repeat(150), 'Q', 10, 3],
];

function rowsOf(qr) {
  const n = qr.modules.size;
  const rows = [];
  for (let y = 0; y < n; y++) {
    let r = '';
    for (let x = 0; x < n; x++) r += qr.modules.get(y, x) ? '#' : '.';
    rows.push(r);
  }
  return rows;
}

function readBack(rows, text) {
  const n = rows.length;
  const q = 4;
  const px = 4;
  const w = (n + 2 * q) * px;
  const img = new Uint8ClampedArray(w * w * 4).fill(255);
  for (let y = 0; y < n; y++) {
    for (let x = 0; x < n; x++) {
      if (rows[y][x] !== '#') continue;
      for (let dy = 0; dy < px; dy++) {
        for (let dx = 0; dx < px; dx++) {
          const i = (((y + q) * px + dy) * w + (x + q) * px + dx) * 4;
          img[i] = img[i + 1] = img[i + 2] = 0;
        }
      }
    }
  }
  const r = jsQR(img, w, w);
  if (!r || Buffer.from(r.binaryData).toString('utf8') !== text) {
    throw new Error('jsQR did not read back: ' + JSON.stringify(text).slice(0, 40));
  }
}

const out = { source: 'node qrcode (encoder) + jsQR (decoder)', cases: [] };
for (const [text, ecc, version, mask] of cases) {
  const qr = QRCode.create([{ data: Buffer.from(text, 'utf8'), mode: 'byte' }], {
    errorCorrectionLevel: ecc, version, maskPattern: mask,
  });
  const rows = rowsOf(qr);
  readBack(rows, text);
  out.cases.push({ text, ecc, version, mask, rows });
}
fs.writeFileSync(path.join(root, 'tests/golden/qr.json'), JSON.stringify(out, null, 1) + '\n');
console.log('wrote tests/golden/qr.json: %d cases', out.cases.length);
