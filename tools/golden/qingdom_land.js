#!/usr/bin/env node
// Golden vectors for the GDScript QingdomLand port (scripts/qfn/qingdom_land.gd).
//
// Usage: node tools/golden/qingdom_land.js <path-to-entropy-ai-pulse>
// Runs the site's own lib/qingdom-land.js (the land kernel: her organism's die at territory scale, a chain of four
// segment units on each quarter's axis) over a spread of real territories from assets/data/territories.json, every
// one of her 21 forms alone in its quarter, and every one of the 19 organisms alone, and writes
// tests/golden/qingdom_land.json: the plan's signature and the height, the ink distances and the raised share at
// sample points.
'use strict';
const fs = require('fs');
const path = require('path');

const repo = process.argv[2];
if (!repo) {
  console.error('usage: node tools/golden/qingdom_land.js <entropy-ai-pulse>');
  process.exit(2);
}
global.window = undefined;
const L = require(path.resolve(repo, 'lib/qingdom-land.js'));
const K = require(path.resolve(repo, 'lib/qingdom.js'));
const root = path.resolve(__dirname, '..', '..');
const snap = JSON.parse(fs.readFileSync(path.join(root, 'assets/data/territories.json'), 'utf8'));
const list = Array.isArray(snap) ? snap : (snap.territories || snap.qings || Object.values(snap)[0]);

// Deterministic sample points over the whole square, plus fixed ones on the axes, the diagonals and the border.
let seed = 0x2545f491;
const rnd = () => { seed = (Math.imul(seed, 1103515245) + 12345) >>> 0; return seed / 4294967296; };
function points(n) {
  const pts = [[0, 0], [0, -200], [210, 0], [0, 240.5], [-260, 0], [150, -150], [-201, 199], [362, 17], [-100, -362]];
  while (pts.length < n) pts.push([Math.round((rnd() * 2 - 1) * 362 * 100) / 100, Math.round((rnd() * 2 - 1) * 362 * 100) / 100]);
  return pts;
}
// Points along one quarter's axis, where its chain lies.
function axisPoints(side, n) {
  const a = { north: [0, -1], east: [1, 0], south: [0, 1], west: [-1, 0] }[side], pts = [];
  while (pts.length < n) {
    const u = 120 + rnd() * 200, v = (rnd() * 2 - 1) * 90;
    pts.push([Math.round((a[0] * u - a[1] * v) * 100) / 100, Math.round((a[1] * u + a[0] * v) * 100) / 100]);
  }
  return pts;
}
// The plan's signature: one number from every primitive, in order.
function signature(pl) {
  let s = 0;
  pl.prims.forEach((p, i) => {
    let v = p.t + 2 * p.ch + p.amp + p.a + p.b + p.lvl + p.src * 3 + (p.ink ? 5 : 0);
    p.g.forEach((g, j) => { v += g * (j + 1); });
    s += v * ((i % 17) + 1);
  });
  return s;
}
const at = (pl, pts) => pts.map(([x, z]) => {
  const s = L.sample(pl, x, z);
  return [x, z, s.h, s.inkO, s.inkS, s.inkL, s.raised];
});
const input = (q) => ({ entropy: q.entropy, waat: q.waat, address: q.address, creator: q.creator });
const terr = list.filter((_, i) => i % 16 === 0).concat(list.filter((q) => ['0xd127839b83cbf537c29b7d268c135f745a0da2e8', '0xe4169cf239e2fdc6e6e4a3a6fa0a703058ce400b', '0x2b78b345880807ac9be28c1309ab55d6fa8796de'].includes(q.address)));
const territories = terr.map((q) => {
  const pl = L.plan(input(q));
  return { address: q.address, in: input(q), id: pl.id, forms: pl.quarters.map((x) => x.form), count: pl.prims.length, sig: signature(pl), at: at(pl, points(40)) };
});
// One form at a time, in its own quarter, on the bare die; one organism at a time, no forms.
const WHERE = { plant: 'north', machine: 'east', animal: 'south', fungal: 'west' };
function fake(k, side, form, levels) {
  return {
    pkg: { k: k, name: 'k' + k }, id: 'k' + k,
    quarters: ['north', 'east', 'south', 'west'].map((s) => ({ side: s, kingdom: K.BANK_KINGDOM[s], form: s === side ? { id: form.id, name: form.name } : null, levels: s === side ? levels : null }))
  };
}
const forms = K.SEGMENTS.concat(K.MACHINES).map((f, i) => {
  const lv = [[3, 1, 2, 0], [0, 2, 3, 1], [2, 2, 2, 2], [1, 3, 0, 3]][i % 4];
  const q = fake(0, WHERE[f.kingdom], f, lv), pl = L.plan(q);
  return { form: f.id, q: q, count: pl.prims.length, sig: signature(pl), at: at(pl, axisPoints(WHERE[f.kingdom], 30).concat(points(10))) };
});
const organisms = [];
for (let k = 0; k <= 18; k++) {
  const q = fake(k, null, null, null); q.quarters.forEach((x) => { x.form = null; });
  const pl = L.plan(q);
  organisms.push({ k: k, q: q, count: pl.prims.length, sig: signature(pl), at: at(pl, points(36)) });
}
const units = [[0, 0, 0, 0], [3, 3, 3, 3], [3, 0, 1, 2]].map((lv) => ({ levels: lv, units: L.chainUnits(lv) }));

const out = {
  source: 'lib/qingdom-land.js from entropy-ai-pulse', version: L.VERSION, generated: new Date().toISOString().slice(0, 10),
  constants: { CORE_H: L.CORE_H, INK_M: L.INK_M, SIZE_M: L.SIZE_M },
  territories, forms, organisms, units
};
fs.mkdirSync(path.join(root, 'tests/golden'), { recursive: true });
fs.writeFileSync(path.join(root, 'tests/golden/qingdom_land.json'), JSON.stringify(out) + '\n');
console.log('wrote', territories.length, 'territories,', forms.length, 'forms,', organisms.length, 'organisms');
