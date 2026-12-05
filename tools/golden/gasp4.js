#!/usr/bin/env node
// Golden vectors for the GDScript GASP IV port (scripts/world/fauna/gasp4.gd).
//
// Usage: node tools/golden/gasp4.js <path-to-entropy-ai-pulse>
// Runs the site's own lib/gasp4.js (her Cedar Bog Lake model on the RKF45 engine) and writes tests/golden/gasp4.json:
// one RKF45 step, plain runs from several starts and lengths, and her combined case (STOCK every 0.1 yr, SPRAY when
// the herbivores rise through 0.60).
'use strict';
const fs = require('fs');
const path = require('path');

const repo = process.argv[2];
if (!repo) {
  console.error('usage: node tools/golden/gasp4.js <entropy-ai-pulse>');
  process.exit(2);
}
const G = require(path.resolve(repo, 'lib/gasp4.js'));
const root = path.resolve(__dirname, '..', '..');

const out = { source: 'entropy-ai-pulse lib/gasp4.js', step: null, runs: [] };
const k = G.rkf45(G.cedarBog, 0.3, G.START, 0.01);
out.step = { t: 0.3, h: 0.01, y: k.y, d: k.d };
const runs = [
  { name: 'plain 1 yr', t0: 0, t1: 1 },
  { name: 'plain 0.97 yr (her proof)', t0: 0, t1: 0.97 },
  { name: 'from 0.37, 0.6 yr', t0: 0.37, t1: 0.97 },
  { name: 'from 0.81, 0.05 yr', t0: 0.81, t1: 0.86 },
  { name: 'tol 1e-4', t0: 0, t1: 1, tol: 1e-4 },
  { name: 'her combined case', t0: 0, t1: 1, hers: true },
];
for (const c of runs) {
  const ev = c.hers ? G.herEvents() : {};
  const r = G.run({ t0: c.t0, t1: c.t1, tol: c.tol, every: ev.every, when: ev.when });
  out.runs.push({ name: c.name, t0: c.t0, t1: c.t1, tol: c.tol || null, hers: !!c.hers, y: r.y, t: r.t,
    steps: r.stats.steps, shrinks: r.stats.shrinks, grows: r.stats.grows, bisections: r.stats.bisections,
    counts: r.stats.counts, events: r.events.map(e => ({ t: e.t, name: e.name })), samples: r.samples.length });
}
fs.writeFileSync(path.join(root, 'tests', 'golden', 'gasp4.json'), JSON.stringify(out, null, 1) + '\n');
console.log('wrote tests/golden/gasp4.json:', out.runs.map(r => r.name + ' ' + r.steps).join(', '));
