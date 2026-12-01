#!/usr/bin/env node
// Builds the game's own Folklore cartridges (not the author's: hers are copied unchanged from the
// site) with the site's assembler, so encodings match the CPU.
//   node tools/carts/build_carts.js <path-to-entropy-ai-pulse>
// Writes assets/arcade/cartridges/<id>.fkc and assets/arcade/cartridges/ours.json, and prints the
// golden numbers tests/test_carts_ours.gd checks (framebuffer after scripted frames, via the site's CPU).
'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const site = process.argv[2];
if (!site) { console.error('usage: node tools/carts/build_carts.js <entropy-ai-pulse>'); process.exit(2); }
const { assemble } = require(path.resolve(site, 'cartridges/asm.js'));
const Folklore = require(path.resolve(site, 'lib/folklore-cpu.js'));
const root = path.resolve(__dirname, '..', '..');
const OUT = path.join(root, 'assets/arcade/cartridges');

const CARTS = [
  { id: 'long-trail', title: 'Long Trail', src: 'long_trail.asm',
    theme: 'Ours: an original trail journey. Steer the wagon between three ruts past the rocks; every step west is a mile.' },
];

function wrapGame(code) {
  const h = new Uint8Array(16 + code.length);
  h.set([0x46, 0x4B, 0x43, 0x01, 0x01, 0x02], 0);  // "FKC", 01, ver 1 (byte 4), type 02 game (byte 5)
  h[6] = 0x00; h[7] = 0x02; h[8] = 0x00; h[9] = 0x02;
  h[10] = code.length & 0xFF; h[11] = (code.length >> 8) & 0xFF;
  h[12] = 0x00; h[13] = 0xE0; h[14] = 0x01; h[15] = 0x00;
  h.set(code, 16);
  return h;
}

// The golden run: seed 0x1234, 600 frames of 3,000 steps, input "up" on frame 100, "down" on 200.
function golden(code) {
  const cpu = new Folklore.FK6502();
  cpu.mem.set(code, 0x0200); cpu.reset(0x0200);
  cpu.mem[0xE204] = 0x34; cpu.mem[0xE205] = 0x12;
  let frames = 0;
  for (let f = 0; f < 600 && !cpu.halted && !cpu.bad; f++) {
    cpu.mem[0xE200] = f === 100 ? 0x04 : (f === 200 ? 0x08 : 0);
    cpu.mem[0xE201] = (f + 1) & 0xFF;
    for (let s = 0; s < 3000 && !cpu.halted && !cpu.bad; s++) cpu.step();
    frames = f + 1;
  }
  const fb = Buffer.from(cpu.mem.slice(0xE000, 0xE200));
  let lit = 0; for (const b of fb) for (let i = 0; i < 8; i++) if (b & (1 << i)) lit++;
  return { frames, halted: !!cpu.halted, bad: !!cpu.bad, score: cpu.mem[0xE202] | (cpu.mem[0xE203] << 8),
    fbSha: crypto.createHash('sha256').update(fb).digest('hex').slice(0, 16), lit };
}

const manifest = { note: "The game's own cartridges, built by tools/carts/build_carts.js; not the author's.", cartridges: [] };
for (const c of CARTS) {
  const code = assemble(fs.readFileSync(path.join(__dirname, c.src), 'utf8'), 0x0200);
  const fkc = wrapGame(code);
  const file = c.id + '.fkc';
  fs.writeFileSync(path.join(OUT, file), Buffer.from(fkc));
  const g = golden(code);
  if (g.bad) throw new Error(c.id + ': bad opcode');
  manifest.cartridges.push({ id: c.id, title: c.title, theme: c.theme, file, type: 'game', bytes: fkc.length, codeLen: code.length, golden: g });
  console.log(c.id, fkc.length + 'B', JSON.stringify(g));
}
fs.writeFileSync(path.join(OUT, 'ours.json'), JSON.stringify(manifest, null, 2) + '\n');
