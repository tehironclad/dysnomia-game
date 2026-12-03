# Phase 11 · Plates & artifacts (the "every picture is her plate" stream)

**Written:** 2026-12-03, branch `qd-plates`. **Design:** `entropy-ai-pulse/docs/QINGDOM_DESIGN.md` §1 (the rule) and §3
(plates and artifacts). **Kernel:** `Qingdom` (`scripts/qfn/qingdom.gd`, golden-checked; not edited here).

This file holds three parts for the maintainers to fold in: a LEARNINGS section, a CLAUDE.md bullet and the
REWORK_PLAN rows.

---

## A. LEARNINGS (proposed §27b · Plates: every picture is her specimen plate)

The game's Deep Field (Julia) pictures in the UI, the Core and the rooms are gone. Each is now her **specimen plate**: a
QFN-16 package drawn exactly as the site's `lib/qfn.js` `svg()` draws it, with the die motifs of `die()`.

**The port.** `PlateDraw` (pure, `scripts/ui/plates/plate_draw.gd`) builds a display list in her 200 × 200 viewBox
units, op for op from `svg()`. `SpecimenPlate` (`scripts/ui/specimen_plate.gd`, a Control) replays it with Godot draw
calls at its size, square and centred. `PlateTextures` (`scripts/ui/plates/plate_textures.gd`) draws the same Control
once into a cached SubViewport for 3-D.
- **Geometry** (her constants): body B0 = 34 … B1 = 166, corner 9; pads 12 square, standing out 4.4 from the edge;
  paddle P0 = 68 … P1 = 132. Pad *i* of a bank: t = 100 + 25.3·(i − 1.5). Wire ends: s = 100 + 12·(i − 1.5), on the
  paddle 3 inside its edge. Pin order: north 1–4 left→right, east 5–8 top→bottom, south 9–12 right→left, west 13–16
  bottom→top (`PlateDraw.pad_geometry`, tested against these formulas).
- **Lighting**: a pad with a level is filled in its bank colour at opacity 0.22 + 0.26·level, with a white shine
  0.12 + 0.08·level when rich. A bank with no number shows outlines in her pinDim `#73668f`. While `QING.GWAT()` is
  false the north bank is dashed, with dashed wires. Every Waat on chain is a whole multiple of Offset, so this is
  every territory today.
- **Wires**: her Rule 10 FET Verlet discharge, N = 14, dt = 0.45. Each step: vel += (−1.6·pos − 0.35·vel)·dt,
  pos += vel·dt, offset = nx·pos·sin(π·u). The swing nx = (0.9 + 0.6·level)·(±1 alternating) is the site's.
- **Rich / labels**: wires, grain, shine, seal ring and slug text from 110 px; her labels from 220 px (her thresholds).
- **Foil**: a RED FOIL package (Myxobolus, Syringammina, Nanomia, Mnemiopsis) has a 2.4-wide ruby holo rim
  (`#db2e5c` sweep) and a platinum die with her prismatic sheen. Its own bank (Foil#1 West, #2 East, #3 South, #4 North)
  takes the holo stroke on its pads.
- **Themes**: `neon` (her night book: `#2e1065 → #0e0520`, Dysnomia cyan rim, the brightest bank colours) and `ink`
  (the lithographic body proof: pale body `#e6f0fc`, mint pads, the paddle cream). Colours come from `lib/qfn.js`
  THEMES and `QfnPackage` (BANK_NEON/BANK_INK, FOIL).
- **Type floor**: text inside a plate is drawn only where it reads at `DeepFieldTheme.FS_MIN` (19 px). A small plate
  leaves its text out and the card's labels carry the names. A 1024 px texture keeps all of her labels.
- **The die**: where the slug's text would not read (`motif` "auto", any plate under about 600 px), the organism's die
  motif stands on the paddle in its place (ours). At a large size it is her 유, "PACKAGE YU · PIN 0", "2,150 mg" and
  the organism's name. The 유 is drawn as strokes (ㅇ over ㅠ), because no Hangul face ships with the game.
- **Unread**: `apply(null)` gives the empty plate (dashed outline and "—"). A reactor that was not measured gets a
  dashed paddle and no laminate.

**Hers / the site's / ours.**

| Hers (her drawings and catalogue) | The site's (`lib/qfn.js`, kept as is) | Ours (this stream) |
|---|---|---|
| The QFN-16 body (body proof), pads straddling the edge in her four bank colours, pin order, tie-bars, pin-1 dot, gold bond wires (HASP proof), woodcut grain (Basel 1578 atlas), her FET Verlet curve, the slug PACKAGE YU Pin 0 유 2,150 mg, her foil sweeps and RED FOIL, her colours, the 18 organisms and the dies she describes (vol. I pp. 9–10) | Which number feeds which bank (`QfnPackage.OURS`); pad level = the number's two low bits; lighting by level; the wire swing; the laminate rule (rotor GT / stator GE built from her parts); the die motif drawings (`die()`, after her descriptions) | Which kingdom sits on which bank and each quarter's form (`Qingdom.OURS`); **the four kingdom sigils on the banks** (❖ ◈ ▲ ✦ as geometry, at the middle of each edge between pads 2 and 3, with the note "THE KINGDOM SIGILS ON THE BANKS ARE OURS" on labelled plates); the die motif in place of unreadable slug text; the 3-D page (`ground`); the **die banner** (`banner_ops`: her laminate paddle with the die large, her description of the organism, and the four quarters' sigils and forms) |

**Where the pictures went** (every one was a `DeepFieldView` or a Julia texture):

| Before | Now |
|---|---|
| HUD / Field card emblem (`TerritoryCard`) | the territory's plate (`Qingdom.of`); rarity line = tier only; a new line of the four quarters' forms; Inspector "Specimen plate" |
| Identity card "Your Aura" Julia (`IdentityCard`) | your package: `Qingdom.player(LAU, wallet)`, the LAU's once read (the wallet's only when there is no LAU; "—" while reading) |
| Identity card "YOUR PACKAGE" (Phase 10.5 `QfnPackageView`) | the same live read (`QfnReader` → `QfnReactor.build`), drawn as her plate (`QfnPackageView` is now a `SpecimenPlate`) |
| Front door "in the sky tonight" and who-you-are | the featured QING's plate; your package |
| Warp's full-screen Julia dive (`Warp`) | `PlateDive`: a dive into the destination's plate, closing on the die paddle (motif off: her labels surface as it grows). The destination's name moved to the top |
| Core: Rod "c" and Cone "c̄" Julia plates (`TerritoryCore`) | Rod: her plate (night, 1024 px, labels); Cone: the die banner on her paper proof |
| Room floor inlay (`qing_hall.gd`) | the plate on her night ground, north toward the board |
| (new) the four bodies on the identity card | each its contract's plate (`Qingdom.contract`), named with its organism, dimmed until held |
| (new) Opportunities rows, LAU picker, Swap Hall token card | each territory's / LAU's / token's plate |

**Artifacts and their addresses** (all from `Contracts`, never typed in, and a test checks that `identity_card.gd`
holds no address literal):

| Body | Contract (`Contracts`) | Its package (address mod P) |
|---|---|---|
| Fomalhaute | `FOMALHAUTE` 0x7ae7…db84 (LEARNINGS contract table) | QFN-01 Velella · gold |
| Fornax | `FORNAX` 0xf6c5…a4d7 | QFN-02 Cranchiid · copper-rose |
| Tethys | `TETHYS` = `CHO` 0xb6be…f2ab ("also the Tethys token") | QFN-11 Strongylocentrotus · copper-rose |
| Phobos · qZů | `PHOBOS_QING` 0xb0ba…c6e1 (the Zürich QING's own token, never `ZURICH_ASSET`) | QFN-01 Velella · gold |

A contract has no Waat and no founder, so its north and west banks are outlines and its north and west quarters have
no form ("—").

**The Field.** Each QING marker carries its organism's die (a billboard from a 19-cell atlas drawn once by
`PlateDraw.die`, `field_die.gdshader`), tinted by its laminate: gold `#f7de7a`, copper-rose `#f09c8b`, or the RED FOIL
`#db2e5c` for a platinum package (`FieldGlobe.LAMINATE_TINT`). The die sits under the dot. The existing halos and
rings stay. On the front door it shows at 75 %. There is an "Organism" list filter (`FieldIndex` filter `organism`,
counts per organism), a "Laminate" colour mode, and tooltips with the package and the four quarters.
`FieldIndex.package_brief` is `QfnPackage.of`'s organism + laminate rule made fast. It reads Waat mod Offset digit by
digit, since parsing every Waat as a BigInt cost about 0.5 s. It is tested equal to `QfnPackage.of` on every registry
QING. `FieldIndex.build` takes 66 ms (it was 41 ms).

**Not changed (another stream's, or tints only):** the ground, terrain and sky (`deep_field_terrain`, `deep_field_sky`,
the front door's sky shader that still marks the featured QING's c), `scripts/player/gear.gd` (the player's Aura gear
is still a `DeepFieldView`), the warp's TIPS line about the Julia ground, and `DeepField` hues used as tints (chat dock,
games/rave accents, hall lights, borders, the Heart). `DeepFieldView` stays for gear.gd and as the board's throttle.
`Config`'s `warp_iter` is now unused.

---

## B. CLAUDE.md bullet

- Plates (Phase 11, `docs/phase11/plates.md`): every picture is her specimen plate. `PlateDraw` (pure display list,
  port of `lib/qfn.js` `svg()` + `die()`, her 200-unit viewBox) → `SpecimenPlate` (Control: `apply(Qingdom.of(q) |
  Qingdom.player(lau, wallet) | Qingdom.contract(addr) | QfnReactor.build(r) | null, {theme: neon|ink, labels, motif,
  ground})`, `mode = "banner"` for the die banner) → `PlateTextures.texture(k, opts, px, mode)` for 3-D (cached
  SubViewports). Text is never drawn under FS_MIN: small plates show the die motif instead of the slug's text. The
  four kingdom sigils on the banks are ours (say so). `SpecimenPlate.how(k, subject, number)` is the Inspector text
  (hers / the site's / ours). Warp: `PlateDive`. Field: dies under the dots (`field_die.gdshader`), Organism filter,
  Laminate colours. Preview: `tools/preview_plates.gd -- --out=<abs png> [--qing=…] [--big]` (xvfb + lavapipe).
  Tests: `tests/test_plates.gd`.

---

## C. REWORK_PLAN rows (Phase 11 — Qingdoms, plates & artifacts stream)

| WP | Work | Where |
|---|---|---|
| 11.P1 | Her specimen plate: a faithful port of `lib/qfn.js` `svg()` and the 19 dies of `die()` (pads, wires, foil, themes, labels), the kingdom sigils on the banks (ours, labelled), the type floor, the die banner, a cached texture for 3-D | `PlateDraw`, `SpecimenPlate`, `PlateTextures`, `tests/test_plates.gd`, `tools/preview_plates.gd` |
| 11.P2 | Every Deep Field picture becomes a plate: territory card, identity card (your package; Phase 10.5's live row kept), front door (sky tonight, who you are), warp (`PlateDive`), the Core's Rod (plate) and Cone (die banner), the room's floor | `TerritoryCard`, `IdentityCard`, `front_door.gd`, `Warp`, `TerritoryCore`, `qing_hall.gd` |
| 11.P3 | Artifacts as packages: the four bodies (Fomalhaute, Fornax, Tethys, Phobos) from `Contracts` addresses only, named with their organisms; LAU picker, Opportunities rows and the Swap Hall token card | `IdentityCard.ARTIFACTS`, `LauPicker`, `OpportunitiesPanel`, `SwapPanel` |
| 11.P4 | The Field: each marker's die tinted by its laminate, an Organism filter, a Laminate colour mode, organism and quarters in tooltips; a fast organism/laminate rule tested equal to `QfnPackage.of` | `FieldGlobe`, `field_die.gdshader`, `FieldIndex`, `field.gd` |

Status board line: `P11 plates [x] 11.P1 [x] 11.P2 [x] 11.P3 [x] 11.P4   (2026-12-03; gear.gd and the ground/sky are the players' and land streams')`
