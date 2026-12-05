#!/usr/bin/env node
// Golden transcripts for the GDScript port of the Seven Colours (scripts/places/void/seven_colours.gd).
//
// Usage: node tools/golden/seven_colours.js <path-to-entropy-ai-pulse>
// Plays the site's own lib/seven-colours.js through several transcripts (the walkthrough, wrong turns, every object
// examined, undo and restart) and writes every line it prints, with the status line after each command, to
// tests/golden/seven_colours.json. The port must print the same lines.
'use strict';
const fs = require('fs');
const path = require('path');

const repo = process.argv[2];
if (!repo) {
  console.error('usage: node tools/golden/seven_colours.js <entropy-ai-pulse>');
  process.exit(2);
}
const S = require(path.resolve(repo, 'lib/seven-colours.js'));
const root = path.resolve(__dirname, '..', '..');

const FACTS = { block: '28,228,375', side: '■ Raven (more Hypobar), block 28,228,370', soul: null, qings: '943 QINGs, NewQing logs to block 28,228,300',
  holdings: 'Fomalhaute held, Fornax on your LAU, Tethys —, Phobos —', yue: null, nonce: '712 at block 28,228,375' };
const WALK = ['pull conify', 'pull saturate', 'pull bond', 'u', 'put rod on left pan', 'put cone on right pan', 'u', 'sign book', 'u',
  'show soul to clerk', 'u', 'blow into pipe', 'u', 'open vault', 'touch heart', 'u', 'knock on door', 'score', 'undo', 'wait'];
const WRONG = ['', '   ', 'xyzzy', 'help', '?', 'up', 'down', 'pull', 'pull lever', 'pull wheel', 'pull bond', 'pull conify', 'pull bond',
  'take press', 'take', 'drop rod', 'blow', 'knock', 'sign book', 'talk to press', 'talk to ghost', 'x ghost', 'examine', 'i',
  'pull conify', 'pull saturate', 'pull bond', 'pull bond', 'take rod', 'drop rod', 'go up', 'put rod', 'put rod on pan', 'put soul on left',
  'put cone on zhou', 'put cone on yau', 'put rod on yau', 'take cone', 'look', 'take cone', 'x rod', 'take rod', 'put rod on stator',
  'put cone on rotor', 'climb', 'enter void', 'write name', 'enter void', 'U', 'open gate', 'show rod to clerk', 'show soul to alley',
  'give soul to cho', 'open gate', 'u', 'breathe', 'breathe into mouthpiece', 'u', 'touch heart', 'press heart', 'open chan', 'open vault',
  'touch meta', 'up', 'up', 'open door', 'knock on door', 'restart', 'look', 'Look At The Window!', 'pick up anvil', 'l anvils', 'l'];
const CHEAT = ['pull conify', 'pull saturate', 'pull bond', 'u', 'put rod on left', 'put cone on right', 'u', 'sign book', 'u', 'show soul to clerk', 'u',
  'blow', 'u', 'open vault', 'touch heart', 'u'];

function run(name, facts, cmds) {
  let st = S.create(facts);
  const steps = [];
  for (const c of cmds) {
    const r = S.step(st, c);
    st = r.state;
    steps.push({ in: c, out: r.out, status: S.statusLine(st) });
  }
  return { name, facts, intro: S.intro(S.create(facts)), steps };
}

const out = { source: 'entropy-ai-pulse lib/seven-colours.js', runs: [
  run('walkthrough', FACTS, WALK),
  run('wrong turns', {}, WRONG),
  run('up and back down', FACTS, CHEAT.concat(['d', 'd', 'd', 'd', 'd', 'd', 'd', 'look'])),
  run('examine all', FACTS, examineAll()),
] };

// Walk up through the rooms examining everything in each, solving it, and going up.
function examineAll() {
  const solveBy = [['pull conify', 'pull saturate', 'pull bond'], ['put rod on left', 'put cone on right'], ['sign book'], ['show soul to clerk'],
    ['blow'], ['open vault', 'touch heart'], ['knock']];
  const cmds = [];
  S.ROOMS.forEach((r, i) => {
    for (const o of r.objects) for (const n of o.names) cmds.push('x ' + n);
    cmds.push('x window', 'x alley', 'talk to alley', 'hint', 'x stair', 'i');
    cmds.push(...solveBy[i]);
    if (i < 6) cmds.push('x stair', 'u');
  });
  return cmds;
}

fs.writeFileSync(path.join(root, 'tests', 'golden', 'seven_colours.json'), JSON.stringify(out, null, 1) + '\n');
console.log('wrote tests/golden/seven_colours.json:', out.runs.map(r => r.name + ' ' + r.steps.length).join(', '));
