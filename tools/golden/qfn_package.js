#!/usr/bin/env node
// Golden vectors for the GDScript QFN package port (scripts/qfn/qfn_package.gd).
//
// Usage: node tools/golden/qfn_package.js <path-to-entropy-ai-pulse>
// Runs the site's own lib/qfn.js `of()` over territories from assets/data/territories.json and a few
// edge cases, and writes tests/golden/qfn_package.json. The pick covers every organism and every
// laminate that the registry reaches (first hit of each), then fills up to 48 territories in file order.
'use strict';
const fs = require('fs');
const path = require('path');

const repo = process.argv[2];
if (!repo) {
  console.error('usage: node tools/golden/qfn_package.js <entropy-ai-pulse>');
  process.exit(2);
}
const QFN = require(path.resolve(repo, 'lib/qfn.js'));
const root = path.resolve(__dirname, '..', '..');
const snap = JSON.parse(fs.readFileSync(path.join(root, 'assets/data/territories.json'), 'utf8'));

const input = (q) => ({ entropy: q.entropy, waat: q.waat, address: q.address, creator: q.creator });
const pick = (d) => ({
  id: d.id, k: d.pkg.k, name: d.pkg.name, p: d.pkg.p, foil: !!d.pkg.foil,
  material: d.material, rotor: d.balance.rotor, stator: d.balance.stator,
  anchor: d.anchor, hexagram: d.hexagram, edo: d.edo, gwat: d.gwat,
  banks: d.banks.map((b) => ({ side: b.side, levels: b.levels, value: b.value })),
});

const chosen = [];
const seenPkg = new Set();
const seenMat = new Set();
for (const q of snap.territories) {
  const d = QFN.of(input(q));
  if (!seenPkg.has(d.id) || !seenMat.has(d.material)) {
    seenPkg.add(d.id); seenMat.add(d.material); chosen.push(q);
  }
}
for (const q of snap.territories) {
  if (chosen.length >= 48) break;
  if (!chosen.includes(q)) chosen.push(q);
}

const cases = chosen.map((q) => ({ in: input(q), out: pick(QFN.of(input(q))) }));
// Edge cases: nothing read, no Waat (north unread), no creator, a GWAT-false Waat (a multiple of OFFSET).
const t0 = snap.territories[0];
const extra = [
  {},
  { entropy: t0.entropy, address: t0.address, creator: t0.creator },
  { entropy: t0.entropy, waat: t0.waat, address: t0.address },
  { entropy: '7', waat: (476733977057179n * 3n).toString(), address: t0.address, creator: t0.creator },
  { entropy: '61', waat: '22', address: '0x' + 'f'.repeat(40), creator: '0x' + '0'.repeat(40) },
];
for (const e of extra) cases.push({ in: e, out: pick(QFN.of(e)) });

const out = { source: 'lib/qfn.js of() from entropy-ai-pulse', generated: new Date().toISOString().slice(0, 10), cases };
fs.mkdirSync(path.join(root, 'tests/golden'), { recursive: true });
fs.writeFileSync(path.join(root, 'tests/golden/qfn_package.json'), JSON.stringify(out, null, 1) + '\n');
console.log('wrote', cases.length, 'cases; organisms', [...seenPkg].length, 'laminates', [...seenMat].join(','));
