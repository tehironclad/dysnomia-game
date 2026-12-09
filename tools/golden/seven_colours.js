#!/usr/bin/env node
// Golden transcripts for the GDScript port of the Seven Colours (scripts/places/void/seven_colours.gd).
//
// Usage: node tools/golden/seven_colours.js <path-to-entropy-ai-pulse> [--port]
// Plays the site's own lib/seven-colours.js through several transcripts (the walkthrough, wrong turns, every object
// examined, Alley's two states, the pitchfork over a deck, SAVE and RESTORE with a broken seal) and writes every line it
// prints, with the status line after each command (and any save text it hands back), to tests/golden/seven_colours.json.
// The port must print the same lines. With --port it also rewrites the port's generated data block (the story's words)
// from the JS, between its "--- generated" and "--- end generated ---" lines.
'use strict';
const fs = require('fs');
const path = require('path');

const repo = process.argv[2];
if (!repo) {
  console.error('usage: node tools/golden/seven_colours.js <entropy-ai-pulse> [--port]');
  process.exit(2);
}
const S = require(path.resolve(repo, 'lib/seven-colours.js'));
const root = path.resolve(__dirname, '..', '..');

const DECK = { at: 'block 28,263,000', cards: [
  { name: 'ILLINOIS COIN', raven: 5, eagle: 2, more: 'raven' }, { name: 'Ⓐ AFFECTION', raven: 3, eagle: 3, more: 'even' },
  { name: 'TehSunFlowrScioety', raven: 1, eagle: 4, more: 'eagle' }, { name: 'نور', raven: 3, eagle: 3, more: 'raven' },
  { name: 'Dysnomia', raven: 2, eagle: 2, more: 'eagle' }, { name: 'BOB', raven: 7, eagle: 1 }, { name: 'ZED', raven: 2, eagle: 6 }] };
const FACTS = { block: '28,228,375', side: '■ Raven (more Hypobar), block 28,228,370', soul: null, qings: '943 QINGs, NewQing logs to block 28,228,300',
  holdings: 'Fomalhaute held, Fornax on your LAU, Tethys —, Phobos —', yue: null, nonce: '712 at block 28,228,375', deck: DECK };
const WALK = ['pull conify', 'pull saturate', 'pull bond', 'u', 'put rod on left pan', 'put cone on right pan', 'u', 'sign book', 'u',
  'show soul to clerk', 'u', 'blow into pipe', 'u', 'open vault', 'touch heart', 'u', 'knock on door', 'score', 'undo', 'wait'];
const WRONG = ['', '   ', 'xyzzy', 'help', '?', 'up', 'down', 'pull', 'pull lever', 'pull wheel', 'pull bond', 'pull conify', 'pull bond',
  'take press', 'take', 'drop rod', 'blow', 'knock', 'sign book', 'talk to press', 'talk to ghost', 'x ghost', 'examine', 'i',
  'pull conify', 'pull saturate', 'pull bond', 'pull bond', 'take rod', 'drop rod', 'go up', 'put rod', 'put rod on pan', 'put soul on left',
  'put cone on zhou', 'put cone on yau', 'put rod on yau', 'take cone', 'look', 'take cone', 'x rod', 'take rod', 'put rod on stator',
  'put cone on rotor', 'climb', 'enter void', 'write name', 'enter void', 'U', 'open gate', 'show rod to clerk', 'show soul to alley',
  'give soul to cho', 'open gate', 'u', 'breathe', 'breathe into mouthpiece', 'u', 'touch heart', 'press heart', 'open chan', 'open vault',
  'touch meta', 'up', 'up', 'open door', 'knock on door', 'restart', 'look', 'Look At The Window!', 'pick up anvil', 'l anvils', 'l',
  'sort deck', 'use rod', 'use pitchfork', 'take fork', 'bye', 'goodbye', 'ask', 'ask clerk about soul', 'ask ghost', 'x alley', 'restore'];
const CHEAT = ['pull conify', 'pull saturate', 'pull bond', 'u', 'put rod on left', 'put cone on right', 'u', 'sign book', 'u', 'show soul to clerk', 'u',
  'blow', 'u', 'open vault', 'touch heart', 'u'];
// Alley's two states: still until talked to, walking with you until BYE, staying where it was left.
const ALLEY = ['x alley', 'pull conify', 'pull saturate', 'pull bond', 'u', 'talk to alley', 'x alley', 'ask about press', 'd', 'ask about block',
  'talk to alley', 'talk to alley', 'u', 'ask alley', 'ask automaton about nonce', 'ask about soul', 'ask about yue', 'ask about window',
  'ask about glass', 'ask about press', 'ask about ledger', 'ask about heart', 'ask about gwat', 'ask about qing', 'ask alley about the 0-bar',
  'bye', 'bye', 'd', 'u', 'ask about rod', 'put rod on left', 'put cone on right', 'u', 'x alley', 'talk to alley', 'd', 'u', 'u',
  'ask about clerk', 'u', 'ask about automaton', 'speak to alley', 'go down', 'go up', 'undo', 'restart', 'ask about colours'];
const FORK = ['pull conify', 'pull saturate', 'pull bond', 'x pitchfork', 'take pitchfork', 'sort deck', 'u', 'look', 'x fork', 'sort deck',
  'use pitchfork', 'take prongs', 'i', 'sort my deck with the pitchfork', 'hold deck to pitchfork', 'sort rod', 'sort cards', 'drop pitchfork',
  'ask about pitchfork', 'talk to alley', 'ask about pitchfork', 'ask about deck', 'put rod on left', 'put cone on right', 'u', 'x pitchfork',
  'look', 'sort', 'u', 'd', 'd', 'look', 'undo', 'undo'];
const SAVES = ['restore', 'save', 'pull conify', 'pull saturate', 'xyzzy', 'help', 'save', 'pull bond', 'u', 'talk to alley',
  { in: 'restore', tamper: true }, 'restore', 'i', 'pull bond', 'u', 'take pitchfork', 'save', 'restart', 'restore', 'look', 'x pitchfork',
  { in: 'restore', foreign: true }, { in: 'restore', unsealed: true }, { in: 'restore', short: true }, { in: 'restore', meta: true }];

function tampered(t) { return t.replace('> pull saturate', '> pull bond'); }
function reseal(body) { return body + '\nseal sha256 ' + S.sha256(body); }

function run(name, facts, cmds) {
  let st = S.create(facts);
  let kept = null;
  const steps = [];
  for (const c of cmds) {
    const cmd = typeof c === 'string' ? c : c.in;
    let saved = kept;
    if (c.tamper) saved = tampered(kept);
    if (c.foreign) saved = 'A NOTE\nseal sha256 ' + '0'.repeat(64);
    if (c.unsealed) saved = kept.split('\n').slice(0, -1).join('\n');
    if (c.short) saved = reseal([S.SAVE_HEAD, 'moves 3', '> pull conify'].join('\n'));
    if (c.meta) saved = reseal([S.SAVE_HEAD, 'moves 1', '> save'].join('\n'));
    const r = S.step(st, cmd, saved);
    st = r.state;
    const one = { in: cmd, out: r.out, status: S.statusLine(st) };
    if (saved != null && cmd.trim().toLowerCase() === 'restore') one.saved = saved;
    if (r.save) { one.save = r.save; kept = r.save; }
    steps.push(one);
  }
  return { name, facts, intro: S.intro(S.create(facts)), steps };
}

// Walk up through the rooms examining everything in each, asking Alley about every topic and window, solving it, and
// going up (Alley walks along: the talk starts in the first room and never ends).
function examineAll() {
  const solveBy = [['pull conify', 'pull saturate', 'pull bond'], ['put rod on left', 'put cone on right'], ['sign book'], ['show soul to clerk'],
    ['blow'], ['open vault', 'touch heart'], ['knock']];
  const cmds = [];
  S.ROOMS.forEach((r, i) => {
    for (const o of r.objects) for (const n of o.names) cmds.push('x ' + n);
    cmds.push('x window', 'x alley', 'talk to alley', 'hint', 'x stair', 'i');
    for (const t of r.topics) for (const n of t.names) cmds.push('ask alley about ' + n);
    for (const f of S.FACT) cmds.push('ask about ' + f);
    cmds.push(...solveBy[i]);
    if (i < 6) cmds.push('x stair', 'u');
  });
  for (const t of S.TOPICS) for (const n of t.names) cmds.push('ask about ' + n);
  return cmds;
}

const LONG = { cards: Array.from({ length: 30 }, (_, i) => ({ name: 'Q' + i, raven: (i * 7) % 11, eagle: (i * 5) % 9 })) };
const out = { source: 'entropy-ai-pulse lib/seven-colours.js', duty: S.DUTY, period: S.PERIOD, runs: [
  run('walkthrough', FACTS, WALK),
  run('wrong turns', {}, WRONG),
  run('up and back down', FACTS, CHEAT.concat(['d', 'd', 'd', 'd', 'd', 'd', 'd', 'look'])),
  run('examine all', FACTS, examineAll()),
  run('alley', FACTS, ALLEY),
  run('the pitchfork', FACTS, FORK),
  run('a long deck', { deck: LONG }, ['pull conify', 'pull saturate', 'pull bond', 'u', 'take pitchfork', 'sort deck']),
  run('an empty deck', { deck: { at: 'block 1', cards: [] } }, ['pull conify', 'pull saturate', 'pull bond', 'u', 'take pitchfork', 'sort deck']),
  run('save and restore', FACTS, SAVES),
] };

fs.writeFileSync(path.join(root, 'tests', 'golden', 'seven_colours.json'), JSON.stringify(out, null, 1) + '\n');
console.log('wrote tests/golden/seven_colours.json:', out.runs.map(r => r.name + ' ' + r.steps.length).join(', '));

// --port: the story's words into the port, as GDScript constants (JSON strings are GDScript string literals).
if (process.argv.includes('--port')) {
  const J = v => JSON.stringify(v);
  const list = (xs, ind) => '[\n' + xs.map(x => ind + '\t' + J(x) + ',').join('\n') + '\n' + ind + ']';
  const room = r => '\t{"name": ' + J(r.name) + ', "band": ' + J(r.band) + ',\n' +
    ['desc', 'window', 'alley', 'hint'].map(k => '\t\t"' + k + '": ' + J(r[k]) + ',').join('\n') + '\n' +
    '\t\t"topics": ' + list(r.topics, '\t\t') + ',\n' +
    '\t\t"objects": ' + list(r.objects, '\t\t') + '},';
  const block = [
    '## --- generated from the site\'s lib/seven-colours.js by `node tools/golden/seven_colours.js <entropy-ai-pulse> --port`; do not edit ---',
    'const COLOURS := ' + J(S.COLOURS),
    'const HEX := ' + J(S.HEX),
    'const FACT := ' + J(S.FACT),
    'const FACT_LABEL := ' + J(S.FACT_LABEL),
    'const DUTY := ' + J(S.DUTY),
    'const PERIOD := ' + S.PERIOD,
    'const SAVE_HEAD := ' + J(S.SAVE_HEAD),
    'const PRONG_SHOW := ' + S.PRONG_SHOW,
    'const HELP := ' + J(S.HELP),
    'const CONVO := ' + J(S.CONVO),
    'const ITEM_TEXT := {\n' + Object.keys(S.ITEM_TEXT).map(k => '\t' + J(k) + ': ' + J(S.ITEM_TEXT[k]) + ',').join('\n') + '\n}',
    'const FORK := ' + J(S.FORK),
    'const TOPICS := ' + list(S.TOPICS, ''),
    'const ROOMS := [\n' + S.ROOMS.map(room).join('\n') + '\n]',
    '## --- end generated ---',
  ].join('\n');
  const port = path.join(root, 'scripts', 'places', 'void', 'seven_colours.gd');
  const src = fs.readFileSync(port, 'utf8');
  const a = src.indexOf('## --- generated'), b = src.indexOf('## --- end generated ---');
  if (a < 0 || b < a) { console.error('no generated block in ' + port); process.exit(1); }
  fs.writeFileSync(port, src.slice(0, a) + block + src.slice(b + '## --- end generated ---'.length));
  console.log('wrote the data block of scripts/places/void/seven_colours.gd');
}
