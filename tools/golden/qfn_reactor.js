#!/usr/bin/env node
// Golden vectors for the GDScript reactor port (scripts/qfn/qfn_reactor.gd).
//
// Usage: node tools/golden/qfn_reactor.js <path-to-entropy-ai-pulse>
// Runs the site's own lib/qfn-reactor.js `build()` over live reads (PulseChain, 2026-12-03) and tampered
// or partial copies of them, and writes tests/golden/qfn_reactor.json. BigInts are written as decimal strings.
'use strict';
const fs = require('fs');
const path = require('path');

const repo = process.argv[2];
if (!repo) {
  console.error('usage: node tools/golden/qfn_reactor.js <entropy-ai-pulse>');
  process.exit(2);
}
const X = require(path.resolve(repo, 'lib/qfn-reactor.js'));
const root = path.resolve(__dirname, '..', '..');

// Live SHA.View() words (Fa order) and SHA.Dynamo() reads. Fornax and her LAU at blocks ≈ 28,209,739;
// Fomalhaute and Eris pinned to block 28,209,806; a saturated and a degenerate player pair at ≈ 28,210,032–054.
const LIVE = {
  fornax: { kind: 'shio', shio: '0xf6c50ffe7efbdee63a92e52a4d5e9aff7fb4a4d7', from: 'YI.Psi()',
    rod: '0xe933f32bc3250c18a69f77775652e5c473c77f23', cone: '0x6db334e06ce501df6f5f2c4f94bf74cfccc65c89', barn: '101714949815872',
    R: [19029859543390, 274902141101654, 62952655653620, 940542432552592, 549456986003078, 0, 153338595901865, 741424998676738, 824741897086056, 506366151077134, 233834251502080, 765817648636867, 16676320037461],
    C: [19029859543390, 247901504373546, 433653073363119, 791078485829458, 424554871533723, 0, 153338595901865, 741424998676738, 824741897086056, 506366151077134, 233834251502080, 649831894033165, 914096132790245],
    dynamo: ['407618200662352', '491291126593624'] },
  her_lau: { kind: 'lau', lau: '0xd32c39fee49391c7952d1b30b15921b0d3b42e69', shio: '0xeebfcdfd97ac6f0f86dc724e774760c73c498f3d', from: 'LAU.On().Shio',
    rod: '0x0cb03c4324722db10b9e6280ccd4111b48d04620', cone: '0x49e6eca39628dce974283c466dc3baa8df643961',
    R: [444832986301548, 27728481091613, 203299156381930, 370237741492560, 515080441878977, 0, 183821644493179, 750914752357745, 1380924964322766, 752817159863359, 663518563578422, 822214695188353, 427925246710971],
    C: [444832986301548, 143607003238285, 51172171857921, 214389970868031, 138215785600191, 0, 183821644493179, 750914752357745, 1380924964322766, 752817159863359, 663518563578422, 1276116669878757, 714385921026446],
    dynamo: ['681454955760012', '1152401670581616'] },
  fomalhaute: { kind: 'shio', shio: '0x7ae73c498a308247be73688c09c96b3fd06ddb84', from: 'YANG.Rho(): the Bang and Le Shio',
    rod: '0x1e252e64feee09c31e7815f6c5752a3b5cc91c3d', cone: '0xa653bf4dbaf08898a394104aa53df9ef4ae7d0f4', barn: '1147800265653719',
    R: [116090639839261, 32843035735782, 459741852530060, 898726642743495, 299133451311239, 0, 495696996195700, 631140034121167, 1227200851862342, 641810562023739, 975809183231551, 1064304604591205, 753671359201560],
    C: [116090639839261, 277237113647924, 367499224810978, 518463821481030, 135179778468836, 0, 495696996195700, 631140034121167, 1227200851862342, 641810562023739, 975809183231551, 414287915901928, 338852539014353],
    dynamo: ['144764879981955', '90390010439691'] },
  eris: { kind: 'shio', shio: '0xe843765114992e18061498aed708537ce9d924fa', from: 'YANG.Rho(): the Lai Shio',
    rod: '0xbb87fc6ba3d62b86f1ad1fae8e9c410792ef1457', cone: '0x24b5e500915aeafa0d2aabd82484cbac41dc976d', barn: '389406374307832',
    R: [111217412042314, 130750963327132, 508678184116063, 210747742550815, 315625970532846, 0, 53978923710604, 294348367029204, 765024329927438, 91927700858644, 620582246516287, 163782279343487, 506313470655061],
    C: [111217412042314, 489244214241389, 481227862149415, 307704246458787, 488283148676591, 0, 53978923710604, 294348367029204, 765024329927438, 91927700858644, 620582246516287, 745684133995102, 773089581395769],
    dynamo: ['190729817321768', '100722565495472'] },
  // A player's pair before Bond (wallet 0x18f6…3111, block 28,210,032): Pole set, Saturate's shared Dynamo.
  saturated: { kind: 'wallet', lau: '0xcce83cff8b531eaddcf11ab414c59dc046d1aac7', shio: '0x4f4860e2e08819a14b3dbee8f3348692c91fee3c', from: 'CHO.GetUserTokenAddress → LAU.On().Shio',
    rod: '0x07512e3576344d8a54fd81fb1481eb0175293830', cone: '0x7538630bc21f7fd19824d2b9f20fc799d891d70e', barn: '487135385126502',
    R: [21803881131170, 537591257924889, 428079975645666, 508049255206243, 60209063539891, 256526227521257, 121088110619490, 193639504624230, 2085812372527517, 153147106082366, 1237862558969317, 1239461075695393, 597656119925992],
    C: [21803881131170, 432511136037973, 227996201576430, 625307228727762, 803435842837590, 448126216340117, 345758206497486, 170601338801413, 2085812372527517, 153147106082366, 1237862558969317, 1694301110390324, 671676601102732],
    dynamo: ['87141682732809', '87141682732809'] },
  // A degenerate pair on chain (wallet 0x6d93…829e's LAU, block 28,210,054): Base 1; the Rod bonded, the Cone not.
  degenerate: { kind: 'wallet', lau: '0x40daa09334d4e7788830b2d53c8ccbcda60b2364', shio: null, from: 'CHO.GetUserTokenAddress → LAU.On().Shio',
    R: [1, 148615066915458, 377234498768359, 1, 1, 0, 782667393310832, 539358398498829, 3, 1, 2, 2, 486199314306050],
    C: [1, 143237926197803, 521840316071109, 1, 1, 1, 0, 1, 272737399434857, 1, 272737399434856, 272737399434856, 1],
    dynamo: ['1', '1'] },
};
const FA = X.FA;
const tamper = (words, field, delta) => words.map((w, i) => (FA[i] === field ? String(BigInt(w) + BigInt(delta)) : String(w)));
const str = (a) => (a == null ? null : a.map(String));

// Inputs as the GDScript side takes them: words and Dynamo()s as decimal strings, null when not read.
const cases = [];
for (const [key, r] of Object.entries(LIVE)) {
  cases.push({ label: key, in: { kind: r.kind, lau: r.lau || null, shio: r.shio, R: str(r.R), C: str(r.C), dynamo: { rod: r.dynamo[0], cone: r.dynamo[1] } } });
}
const F = LIVE.fornax, H = LIVE.her_lau;
cases.push({ label: 'her_lau no Dynamo', in: { kind: 'lau', lau: H.lau, shio: H.shio, R: str(H.R), C: str(H.C), dynamo: { rod: null, cone: null } } });
cases.push({ label: 'fornax Rod.Monopole + 1', in: { kind: 'shio', shio: F.shio, R: tamper(F.R, 'Monopole', 1), C: str(F.C), dynamo: { rod: F.dynamo[0], cone: F.dynamo[1] } } });
cases.push({ label: 'fornax Rod.Channel + 1', in: { kind: 'shio', shio: F.shio, R: tamper(F.R, 'Channel', 1), C: str(F.C), dynamo: { rod: F.dynamo[0], cone: F.dynamo[1] } } });
cases.push({ label: 'fornax Cone.Coordinate + 1', in: { kind: 'shio', shio: F.shio, R: str(F.R), C: tamper(F.C, 'Coordinate', 1), dynamo: { rod: F.dynamo[0], cone: F.dynamo[1] } } });
cases.push({ label: 'fornax Cone.Charge = 1', in: { kind: 'shio', shio: F.shio, R: str(F.R), C: F.C.map((w, i) => (FA[i] === 'Charge' ? '1' : String(w))), dynamo: { rod: F.dynamo[0], cone: F.dynamo[1] } } });
cases.push({ label: 'fornax Cone.Dynamo = 1', in: { kind: 'shio', shio: F.shio, R: str(F.R), C: str(F.C), dynamo: { rod: F.dynamo[0], cone: '1' } } });
cases.push({ label: 'fornax Rod.Element = 0', in: { kind: 'shio', shio: F.shio, R: F.R.map((w, i) => (FA[i] === 'Element' ? '0' : String(w))), C: str(F.C), dynamo: { rod: F.dynamo[0], cone: F.dynamo[1] } } });
cases.push({ label: 'fornax Rod.Pole set', in: { kind: 'shio', shio: F.shio, R: F.R.map((w, i) => (FA[i] === 'Pole' ? String(X.modpow(BigInt(F.R[0]), BigInt(F.R[1]), X.P)) : String(w))), C: str(F.C), dynamo: { rod: F.dynamo[0], cone: F.dynamo[1] } } });
cases.push({ label: 'fornax Rod only, Rod Dynamo', in: { kind: 'shio', shio: F.shio, R: str(F.R), C: null, dynamo: { rod: F.dynamo[0], cone: null } } });
cases.push({ label: 'nothing read', in: { kind: null, shio: null, R: null, C: null, dynamo: { rod: null, cone: null } } });

const view = (w) => (w == null ? null : Object.fromEntries(FA.map((f, i) => [f, BigInt(w[i])])));
const s = (v) => (v == null ? null : String(v));
const side = (x) => (x == null ? null : Object.assign({ ok: x.ok, want: s(x.want), got: s(x.got) }, x.via ? { via: x.via } : {}, x.error ? { error: x.error } : {}, x.wrong && x.wrong.length ? { wrong: x.wrong } : {}));
for (const c of cases) {
  const i = c.in;
  const d = X.build({ kind: i.kind, lau: i.lau || null, shio: i.shio, R: view(i.R), C: view(i.C),
    dynamo: { rod: i.dynamo.rod == null ? null : BigInt(i.dynamo.rod), cone: i.dynamo.cone == null ? null : BigInt(i.dynamo.cone) } });
  c.out = {
    id: d.id, k: d.pkg.k, name: d.pkg.name, foil: !!d.pkg.foil, material: d.material, measured: d.measured,
    rotor: d.balance.rotor, stator: d.balance.stator, anchor: d.anchor, hexagram: d.hexagram, passed: d.passed, checked: d.checked,
    state: d.state, states: d.states,
    pins: d.pins.map((p) => ({ pin: p.pin, side: p.side, pole: p.pole, field: p.field, dir: p.dir, value: s(p.value), level: p.level })),
    lanes: d.lanes.map((l) => Object.assign({ key: l.key, name: l.name, ok: l.ok }, l.rod ? { rod: side(l.rod), cone: side(l.cone) } : {}, l.diff ? { diff: l.diff } : {})),
    centre: d.centre.map((x) => ({ field: x.field, rod: s(x.rod), cone: s(x.cone) })),
  };
}
const out = { source: 'lib/qfn-reactor.js build() from entropy-ai-pulse', generated: new Date().toISOString().slice(0, 10), cases };
fs.mkdirSync(path.join(root, 'tests/golden'), { recursive: true });
fs.writeFileSync(path.join(root, 'tests/golden/qfn_reactor.json'), JSON.stringify(out, null, 1) + '\n');
console.log('wrote', cases.length, 'cases:', cases.map((c) => c.label + ' ' + c.out.passed + '/' + c.out.checked + ' ' + c.out.id + ' ' + c.out.material).join('; '));
