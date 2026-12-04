#!/usr/bin/env node
// Golden vectors for the GDScript Qingdom port (scripts/qfn/qingdom.gd).
//
// Usage: node tools/golden/qingdom.js <path-to-entropy-ai-pulse>
// Runs the site's own lib/qingdom.js over EVERY territory in assets/data/territories.json (her organism, the four
// kingdoms on the banks, each quarter's segment or machine), a few players and contracts, and edge cases, and
// writes tests/golden/qingdom.json.
'use strict';
const fs = require('fs');
const path = require('path');

const repo = process.argv[2];
if (!repo) {
  console.error('usage: node tools/golden/qingdom.js <entropy-ai-pulse>');
  process.exit(2);
}
global.window = undefined;
const K = require(path.resolve(repo, 'lib/qingdom.js'));
const root = path.resolve(__dirname, '..', '..');
const snap = JSON.parse(fs.readFileSync(path.join(root, 'assets/data/territories.json'), 'utf8'));
const list = Array.isArray(snap) ? snap : (snap.territories || snap.qings || Object.values(snap)[0]);

const pick = (k) => (k == null ? null : {
  id: k.id, material: k.material,
  pair: k.pair ? { k: k.pair.k, segment: k.pair.segment.id, side: k.pair.side, tier: k.pair.tier, guardian: k.pair.guardian, ogham: k.pair.ogham, ogham_name: k.pair.oghamName } : null,
  quarters: k.quarters.map((x) => ({ side: x.side, kingdom: x.kingdom, form: x.form ? x.form.id : null, by: x.by || null, number: x.number, levels: x.levels })),
});
const input = (q) => ({ entropy: q.entropy, waat: q.waat, address: q.address, creator: q.creator });
const territories = list.map((q) => ({ address: q.address, in: input(q), out: pick(K.of(input(q))) }));
const edges = [
  { label: 'no waat, no creator', in: { entropy: '61', address: '0x' + 'f'.repeat(40) } },
  { label: 'nothing', in: {} },
].map((e) => Object.assign(e, { out: pick(K.of(e.in)) }));
const players = [
  ['0xd32c39fee49391c7952d1b30b15921b0d3b42e69', '0x18f621662d6a1f23700ea32d146b32195dc33111'],
  ['', '0x18f621662d6a1f23700ea32d146b32195dc33111'],
  ['0xcce83cff8b531eaddcf11ab414c59dc046d1aac7', null],
].map(([lau, wallet]) => ({ lau, wallet, out: pick(K.player(lau, wallet)) }));
const contracts = ['0xF6C50fFE7efbDeE63A92E52A4D5E9afF7fb4A4D7', '0x7aE73C498A308247BE73688c09c96B3fd06dDB84', '0x24F0154C1dCe548AdF15da2098Fdd8B8A3B8151D']
  .map((a) => ({ address: a, out: pick(K.contract(a)) }));

const out = { source: 'lib/qingdom.js from entropy-ai-pulse', generated: new Date().toISOString().slice(0, 10), territories, edges, players, contracts };
fs.mkdirSync(path.join(root, 'tests/golden'), { recursive: true });
fs.writeFileSync(path.join(root, 'tests/golden/qingdom.json'), JSON.stringify(out) + '\n');
const forms = {};
territories.forEach((t) => t.out.quarters.forEach((x) => { forms[x.form] = (forms[x.form] || 0) + 1; }));
console.log('wrote', territories.length, 'territories,', players.length, 'players,', contracts.length, 'contracts; forms used:', Object.keys(forms).length);
