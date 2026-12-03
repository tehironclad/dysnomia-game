# Phase 11 · Players (the "everyone wears their specimen" stream)

**Written:** 2026-12-03, branch `qd-players`. **Design:** `entropy-ai-pulse/docs/QINGDOM_DESIGN.md` §1 (the rule) and §4
(players). **Kernel:** `Qingdom` (`scripts/qfn/qingdom.gd`, golden-checked; not edited here). **Motifs:** `PlateDraw.die`
(the plates stream's port of `lib/qfn.js` `die()`; not edited here).

This file holds three parts for the maintainers to fold in: a LEARNINGS section, a CLAUDE.md bullet and the
REWORK_PLAN rows.

---

## A. LEARNINGS (proposed §27c · Players: everyone wears their specimen)

Every avatar wears its owner's **specimen**: her QFN-16 package, printed on whatever outfit design it wears. The organism
is the large form, the sixteen pads are lit by level, and the laminate is the finish.

**Who wears what (decided).**
- **A player wears the package of their WALLET**: `PlayerSpecimen.for_wallet(w)` = `Qingdom.player("", w)`. The kernel
  takes the wallet's Aura, wallet mod P (P = 953,467,954,114,363), as the number whose first dividing prime of her 18
  picks the organism. On chain the Rod of a player's reactor pair holds that Aura as its Identity (71 of 72 players'
  pairs). The wallet is the one thing every viewer knows of every networked player, so everyone draws the same.
  The LAU's package (`Qingdom.player(lau, wallet)`) belongs to the local player's own UI (the identity card); avatars
  never use it.
- **The numbers, for a player**: east (◈ Machine) = wallet mod P; south (▲ Animal) = the wallet; west (✦ Fungal) = the
  wallet. A player has **no Waat**, so the north (❖ Plant, GWAT) bank has no number. Its four pads are drawn as unread
  outlines (her pinDim `#73668f`), its sleeve stripe is a dark band, and its quarter has no form. Nothing is guessed.
  South and west read the same number, so a player's south and west pads always match.
- **Laminate**: the kernel's rule (`QfnPackage.of`). Platinum for a foil organism; else gold when the rotor's mean pin
  level is strictly above the stator's, else copper-rose. With no Waat the rotor is the east bank alone.
- **A local outfit pick changes the cut only.** `Outfits.local_choice` is this machine's; the specimen printed on it
  is still the wallet's (`HumanAvatar.set_specimen` is separate from `set_outfit`).
- **NPCs** (the rave crowd and DJ, the pub's regulars, ambient locals, the Steward) have no wallet. A civilian
  `HumanAvatar` that nobody named wears `PlayerSpecimen.for_npc(seed)`, taken from the outfit seed it is first dressed
  with and kept through re-dressing (the Steward's robe). It feeds the kernel three 32-bit FNV-1a hashes of
  `"npc:<seed>:e|s|w"` (ours). That is not chain data and is never shown as such. `Outfits.for_npc(seed).specimen` is the
  same specimen.
- **Nobody** (a guest, a player before they connect, the arcade dive's copy of the player): `{}`. The plate shows an
  unread package (outlines, an empty paddle) and nothing is printed.
- Real wallets (creators in `assets/data/territories.json`, 120 unique): ORIGO 20, Velella 57, Cranchiid 26,
  Peridinium 4, Coscinodiscus 5, Euplectella 1, Chironex 2, Aulacantha 2, Bugula 2, Lithothamnion 1.

**What is worn** (all in `outfit.gdshader` + `qfn_plate.gdshaderinc`, from uniforms only):

| Where | What | Whose |
|---|---|---|
| Chest plate, left chest (the wearer's left, +X), 10 cm | Her package as her drawing places it: night body, cyan rim (ruby for foil), tie-bars, pin-1 dot NW, sixteen pads in her pin order lit 0.22 + 0.26·level over her mint pad, the die paddle in her foil sweep, the organism's die in her ink. It sits on a plate of the laminate. | Hers / the site's (layout, lighting rule, die drawings); the plate it sits on and its placement are ours |
| Back print, 24 cm, between the shoulder blades | The same body, rim, pads and pin-1 dot, with the die drawn 2.1× in the laminate's light stop instead of the paddle | Ours (from her parts) |
| Four stripes round each upper arm | North, east, south, west from the shoulder, in her bank colours; brightness 0.3 + 0.7·(bank mean level)/3; an unread bank is a dark band | Ours |
| Trims (tailored bands, the robe's hem) | Her bank colours, a quarter of the band each, lit by the bank's mean level | Ours |
| Metal (buckles, studs, the plate) | The laminate: her foil sweep's middle stop (gold `#c9962b`, copper-rose `#f09c8b`, platinum `#bfcce3`) | Hers (the finish) |
| The jetpack's back panel (the local player, on duty) | The chest plate's drawing, 19 cm (the back print is under the jetpack) | as the chest plate |
| Name tags (remote players) | Under the name: `QFN-07 Chironex  ❖◈▲✦` (`ORIGO  ❖◈▲✦` for the bare die), in the laminate's colour, `FS_CAPTION`, fixed size on screen | The organism and sigils are hers; which bank gets which kingdom is ours (`Qingdom.OURS`) |

**How it is built (costs).**
- **No mesh per wearer.** `OutfitTailor` still builds ONE skinned mesh per (body, design) (16 at most). It now also
  carries:
  - `CUSTOM0` on every surface (RGBA float: the vertex's rest position and rest normal z), 16 B a vertex. The prints
    live in rest space, so they stay on the cloth while it moves.
  - The chest plate: a 10 × 10 cm slab of ~12 triangles in the tailored surface (slot 9 = face, UV 0–1; slot 10 = edge),
    weighted 100 % to `spine_03`. It is fitted to the cloth under it: a least-squares plane through the front-most
    point of each cell of a 5 × 5 grid over its footprint (garments + tailored pieces), pushed out until nothing pokes
    through, plus a 4 mm gap.
- **Who wears it is uniforms only** (`PlayerSpecimen.shader_params`): organism, 16 pad levels and centres (pin
  order), bank means, foil stops, foil bank, her colours. They are set on the avatar's own outfit materials, which
  already existed per avatar. The badge and prints cost **0 extra draw calls, 0 extra nodes, 0 textures per wearer**.
- **One shared motif atlas**: `assets/textures/qfn/motif_atlas.png`, 640 × 512 L8, 5 × 4 tiles of 128 px (tile k at
  (k mod 5, k div 5)), each showing her drawing's window (100, 95) ± 27. It is painted on the CPU by `SpecimenMotif`
  from `PlateDraw.die(k)` ops, with strokes ×1.35 + 0.45 units so they read on cloth (ours), and baked by
  `tools/bake_motifs.gd`. It is imported lossless with mipmaps and no 3-D VRAM detection; about 430 KB in memory. A
  test checks that the baked file equals the painter's output (re-bake after changing `PlateDraw.die`).
- The local player's jetpack panel is one quad (`qfn_badge.gdshader`): +1 draw call for that avatar alone. A remote
  player's tag is one more `Label3D`.
- Gear no longer renders the Aura fractal (a `DeepFieldView` in a throttled 128² SubViewport) for the left-arm patch.
  The patch is gone (`set_arm_patch` remains for tools) and so is that render.
- `perf.gd --quality=3`, lavapipe, 60 frames (before = `c316320`, after = this stream):

| View (60 frames, Illinois) | Before: draw calls / objects / primitives | After |
|---|---|---|
| The rave, `arcade_place.tscn --view=dancers` (10 dancers + DJ + the player) | 403.0 / 1,045.0 / 0.182 M | 404.7 / 1,046.7 / 0.182 M (+1.7: the player's jetpack panel) |
| The pub, `sunny_pub.tscn --view=lounge` (regulars) | 525.5 / 1,156.5 / 0.232 M | 525.0 / 1,156.4 / 0.232 M |
| A territory, the player camera (default) | 683.6 / 1,938.7 / 0.97 M | 587.3 / 1,655.6, 578.0 / 1,626.6, 678.4 / 1,947.0 (three runs) |

  The territory's player view moves by ±100 draw calls between identical runs (walkers, staged builds), so it shows no
  change either way. Its objects were over the 1,500 budget before this stream too (BUILDING.md records 1,677). Every
  figure stays inside the draw-call budget (900). `DeepFieldView` now only serves as the room board's throttle
  (`qing_hall.gd`), which supersedes the "gear.gd still a DeepFieldView" line in `plates.md`.

**Placement facts.** At rest (T-pose, metres, +Z forward, +X = the wearer's left):
- male: `spine_03` (0, 1.311, 0.007), `upperarm_l` x 0.192, `lowerarm_l` x 0.443;
- female: `spine_03` (0, 1.291, −0.002), `upperarm_l` x 0.152, `lowerarm_l` x 0.392.

The plate is centred 6 cm above `spine_03` at x = 0.072. The Ⓐ (AFFECTION) badge moved to the right chest, the plate's
mirror image, scaled 0.85. The back print is centred on `spine_03`'s height, behind z = spine − 3 cm, on fragments whose
rest normal z < −0.25. Stripes start 5 cm out from the shoulder joint: 13 mm wide, 5 mm apart. Both shaders make the
enamel matte (specular 0.2, roughness 0.72) and only the laminate shiny, because a flat plate facing the key light
flashed white. The die paddle is half metal with a faint glow of its foil (×0.15, ours), because a fully metallic
paddle reflects a night sky as black.

**Hers / the site's / ours.**

| Hers | The site's (`lib/qfn.js`, as ported by `PlateDraw`) | Ours (this stream) |
|---|---|---|
| The 18 organisms and their dies (vol. I pp. 9–10), the QFN-16 body, pads, pin order, tie-bars, pin-1 dot, her colours (neon theme), her foil sweeps and RED FOIL, the laminates, the four kingdoms and sigils | Which number feeds which bank; pad level = two low bits; lighting 0.22 + 0.26·level; the laminate rule; the die motif drawings | That avatars wear the WALLET's package (the identity rule); NPC packages from hashed seeds; the back print (die 2.1× in the laminate); the sleeve stripes and bank-colour trims; the plate's laminate mount and its placement on the left chest; the strokes made bolder for cloth; which kingdom sits on which bank (`Qingdom.OURS`, shown by the tag's sigil order N E S W) |

---

## B. CLAUDE.md bullet

- Players wear their specimen (Phase 11, `docs/phase11/players.md`): an avatar wears its WALLET's package,
  `PlayerSpecimen.for_wallet(w)` = `Qingdom.player("", w)`. A player has no Waat, so the north pads are unread outlines.
  NPCs wear `PlayerSpecimen.for_npc(seed)` (a civilian avatar nobody named, from its first outfit seed); nobody wears
  `{}`. `Outfits.for_identity(w)` / `for_npc(seed)` carry `specimen`; `HumanAvatar.set_specimen(s)` prints it on
  whatever design (a local pick changes the cut only). It is drawn by `outfit.gdshader` + `qfn_plate.gdshaderinc` from
  uniforms (`PlayerSpecimen.shader_params`): the chest plate (a slab in the tailored surface, slots 9/10, rigid on
  `spine_03`, left chest; the Ⓐ moved right), the back print, four bank-colour stripes per upper arm, bank-colour
  trims, the laminate as metal, and the jetpack panel (`qfn_badge.gdshader`). `CUSTOM0` = rest position + normal z
  on every outfit surface. No draw calls or textures per wearer: the die motifs are one baked atlas
  (`SpecimenMotif`, from `PlateDraw.die`; `tools/bake_motifs.gd` after a die change). Remote tags add
  `QFN-07 Chironex  ❖◈▲✦` under the name. Sheets: `avatar_sheet.gd -- --mode=specimens --wallet=0x…,0x…`
  (`--mode=closeup`, `--npc=<seed>`, `--fov=`). Tests: `tests/test_player_specimen.gd`.

---

## C. REWORK_PLAN rows (Phase 11 — Qingdoms, players stream)

| WP | Work | Where |
|---|---|---|
| 11.W1 | The specimen an avatar wears: the wallet's package (`Qingdom.player("", wallet)`), NPCs' from their seeds, none for nobody; carried by `Outfits.for_identity`/`for_npc`; a local pick changes the cut only | `PlayerSpecimen`, `Outfits`, `HumanAvatar.set_specimen`, `gear.gd`, `remote_player.gd` |
| 11.W2 | Printed on every outfit from uniforms: the back print, bank-colour sleeve stripes and trims, the laminate as metal; one motif atlas from `PlateDraw.die` | `outfit.gdshader`, `qfn_plate.gdshaderinc`, `SpecimenMotif`, `tools/bake_motifs.gd`, `OutfitTailor` (CUSTOM0) |
| 11.W3 | The chest plate: her QFN-16 badge in the outfit mesh (rigid on `spine_03`, fitted to the cloth), sixteen pads in her pin order lit by level, the pin-1 dot, the die in the laminate; the jetpack's panel; the Ⓐ to the right chest | `OutfitTailor._badge`, `qfn_badge.gdshader`, `HumanAvatar` |
| 11.W4 | Name tags name the specimen (organism id and name, the four kingdom sigils) at FS_CAPTION; gear's Deep Field patch retired | `RemotePlayer`, `PlayerGear` |
| 11.W5 | Tests and sheets: determinism, same wallet same look, motifs differ, laminate trim, pin order, NPC seeds stable; `avatar_sheet --mode=specimens` | `tests/test_player_specimen.gd`, `tools/avatar_sheet.gd` |

Status board line: `P11 players [x] 11.W1 [x] 11.W2 [x] 11.W3 [x] 11.W4 [x] 11.W5   (2026-12-03; the arcade dive's copy of the player and the Steward's own-territory package are open, see below)`

**Open (not in this stream's files):**
- The arcade dive copies the player's outfit kind and seed only (`scripts/arcade/dive/arcade_world.gd`
  `make_avatar`), so the copy shows an unread plate. Fix it with one line: `a.set_specimen(model.specimen)`.
- The Steward wears an NPC package from its seed. It could wear its territory's own package
  (`scripts/world/play/act_loop.gd`: `set_specimen` of a `Qingdom.of(territory)`-derived specimen); that is a design call.
- The network does not sync the local outfit pick yet (unchanged). The specimen needs no sync: it is the wallet's.
