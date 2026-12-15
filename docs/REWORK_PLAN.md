# Dysnomia v2 — rework plan ("Deep Field")

**Status:** draft for review. Confirm the decisions in §8, then start Phase 0. · **Written:** 2026-11-22
**Companion:** [`LEARNINGS.md`](./LEARNINGS.md) holds every fact this plan relies on: addresses,
selectors, formulas and rules. Coding sessions should read both.

---

## TL;DR

1. **The game's core verb is wrong.** "Terraform" (AFFECTION Alpha/Beta/Pi/Rho/Generate/Upsilon) only
   mints AFFECTION into AFFECTION's own reserve. It never touches a territory. The real live loop is:
   - **identity** (LAU → Soul → YUE);
   - **`CHEON.Su` / `CHOA.Chat` at a territory**, which grows your Hypobar/Epibar "bars" there;
   - **rooms** (cover charge, admission, on-chain chat);
   - **the Void** (global chat);
   - **`META.Beat`**, gated by four holdings.

   `WORLD.Code` (claiming map cells), `WAR.Faa` (water yield) and GWAT are **still not deployed**
   (deployer nonce 712, checked today).
2. **Almost everything off-chain is dead.**
   - The game's API host is gone. The site moved to `systm0.vercel.app` and dropped its database.
   - The Supabase project (multiplayer, voice) no longer resolves.
   - Achievements, XP, flags, alliances, dailies, emotes, leaderboard and multiplayer currently do nothing.
3. **Much of the chain layer is broken.**
   - 4 wrong selectors, a wrong "ZUO" address, the wrong chat event, reads missing `from`.
   - Big integers are truncated to 64 bits, three disagreeing coordinate transforms.
   - The territory list is 263 of **942**.
   - Most "chain-driven" visuals sit at zero, and the rest depend on *who is looking*.
4. **The world doesn't express the mission.**
   - Every territory has the same building layout.
   - The art mixes a Qing-dynasty tomb, a cantina, creatures, weapons and a "Ted-style" bear with a
     "Predator-style" laser, which is also an IP-likeness risk.
   - The owner has since signed off on **Deep Field**: *"epic, hypnotic, mathematical, mysterious, true
     to the code… every image is a real number."*
5. **The plan: rebuild the spine, salvage the best parts, cut the rest.** v2 is a **viewport onto the
   live organism**:
   - every territory's ground is computed from its own Julia set (its real entropy and address);
   - every change you see is caused by a real transaction;
   - every number says where it came from;
   - WORLD is shown as "honestly absent" until it deploys, with a full readiness preview so players
     are ready on day one.
6. **9 phases, ~40 work packages**, each sized for one coding session at **medium** or **high**
   effort. They deliver four milestones:
   - **M1 Viewport:** walk any of the 942 territories, no wallet;
   - **M2 Live loop:** onboarding, Su, rooms, chat, Beat;
   - **M3 WORLD-ready;**
   - **M4 v2.0.**

---

## 1. Why a rework: the Feb 2026 assumptions vs. what we know now

| The Feb spec / current game assumes | What is actually true (see LEARNINGS) |
|---|---|
| AFFECTION calls terraform a territory | They mint AFFECTION into its own reserve. No territory effect. |
| "Charge/power" drives the territory's look | `XIE.Power` reverts without `from` = wallet, and power ≡ 0. Charge is per-player and pseudo-random anyway. |
| Territory visuals come from the territory | They come from the **viewer's** YUE bars and wallet. Two players see different worlds. |
| Neighbouring territories border each other | Map coordinates are a modular hash; adjacency means nothing on-chain. |
| QING = a Qing-dynasty place | QING = a **venue / chat room** with a cover charge, bouncers and its own token. |
| 263 territories | 942 and counting (one `eth_getLogs` returns them all). |
| Off-chain API at entropy-dysnomia.vercel.app; Supabase realtime | Both gone. The site at systm0.vercel.app reads the chain directly (no DB). |
| XP, levels, achievements | The site deliberately removed off-chain levels and badges; the Redis behind them never existed in prod. |
| Combat, creatures, vehicles, minigames | "Exploration is not about combat, it is about *presence*." (SOUL.md) |
| Day/night "later tied to blocks" | Never was; it's a local timer, unsynced. |

---

## 2. The game today (audit summary)

This summarizes two code audits of this repo (the chain/gameplay/UI half and the world/graphics/player
half) run while planning; their findings are folded in here and in LEARNINGS. Engine: **Godot 4.6** (Forward+, Jolt), ~30.7K lines of GDScript, everything
procedural (no imported assets except the icon). **The project imports cleanly in Godot 4.6.1
headless** (verified).

**Works:**
- reading a QING's Waat/Entropy/name;
- `HECKE.Compliment`;
- NewQing logs;
- Void chat logs;
- the browser-wallet transaction path, which already simulates before sending;
- the player controller feel;
- the Eris sky shader;
- crater stamping and the regolith shader;
- the Beat effects;
- the force-field dissolve concept;
- photo mode.

**Broken:**
- **Wrong selectors and addresses:** CoverCharge, GetQing/ZUO, GetMapQing and Cho; the ZUO address.
- **Failing reads:** room chat (wrong event topic); `XIE.Power` (missing `from`); `AFFECTION.View`
  parser (48 vs 50 words).
- **Numbers and coordinates:** int256/uint256 parsing (64-bit clamp, sign lost); 3 coordinate transforms.
- **Navigation and joining:** the world-map travel hang (cache race); neighbour Join is unreachable.
- **Stale data:** the territory map is stale, and its refresh logic never runs.
- **Avatar and world-building:** avatar height derived from `Saat(0)`, which is identical for all
  LAUs; terrain rebuilt 6× at load; a 522K-triangle collider; 6 shaders sample in view space
  (textures slide); pub triggers never fire; crystals misplaced; visual/collision height mismatch.

**Dead (no backend):**
- achievements/XP/levels, leaderboard, activity, online players;
- presence/emotes, flags/guestbook, alliances, daily/challenges;
- multiplayer and voice.

**Structure:**
- `main.gd` (1,744 lines), `hud_controller.gd` (2,819) and `chain_manager.gd` (1,716) are god objects.
- `GameManager` is a flat global bag; the `/1e12` and `/1e15` scaling is copy-pasted 28 times.
- The local WebSocket wallet bridge has no authentication, and the game trusts any `tx_confirmed` message.

### Keep / rework / cut (file level)

| Area | Files | Verdict |
|---|---|---|
| Player movement | `player/player_controller.gd`, `camera_rig.gd` | **Keep.** Remove weapon/vehicle hooks; hide the model in first person. |
| Avatar | `player/player_model.gd`, `player_appearance.gd` | **Rework:** "clockwork LAU bear" (§3.5). Strip the brass knuckles, shoulder laser and "Ted"/"Predator" naming; Soul/Aura drive proportions instead of Pole. |
| Sky | `shaders/atmosphere.gdshader`, `world/sky.tscn` | **Rework.** Keep Eris and stars; drop clouds/scattering; render statically; fix the latitude sign. |
| Terrain | `world/terrain_generator.gd`, `biome_system.gd`, `shaders/terrain.gdshader` | **Replace** with a Julia heightfield + Deep Field shading. Salvage crater/regolith shader ideas for micro-detail. |
| Beat | `world/beat_station.gd` + Beat FX in `main.gd` | **Rework** into the Core's *Heart*. Keep the effects. |
| Force field | `world/force_field.gd`, `shaders/territory_border.gdshader` | **Rework** into the Room's admission door (world-space shader). |
| Territory core | `world/monument.gd`, `monument_generator.gd` | **Replace** with the Core (§3.4). |
| Neighbours | `world/territory_manager.gd` | **Replace.** Neighbour adjacency is cut (meaningless on-chain). |
| World map | `ui/world_map.gd` | **Replace** with the Field globe (§3.3). |
| Chain layer | `chain/chain_manager.gd`, `contract_reader.gd`, `rpc_client.gd`, `hex_utils.gd`, `autoload/game_manager.gd` | **Replace** (§4). |
| Wallet | `chain/wallet_bridge.gd`, `assets/web/wallet.html` | **Rework** into a thin, authenticated EIP-1193 relay: no CDN, no Supabase. |
| HUD | `ui/hud_controller.gd` | **Replace** with panel scenes bound to state (§4). |
| Menus | `ui/main_menu.gd`, `tutorial_system.gd`, `tutorial_arrow.gd` | **Replace** with boot → Void/Field, and chain-verified acts. |
| Keep as-is | `ui/settings_menu.gd`, `photo_mode.gd`, `screen_effects.gd` (flash/vignette only), `world/footprint_system.gd`, `addons/godot_console`, `debug/*` (dev builds only) | **Keep** |
| Dead backends | `chain/achievement_client.gd`, `alliance_client.gd`, `daily_challenges.gd`, `emote_client.gd`, `flag_client.gd`, `multiplayer/*`, `ui/daily_panel.gd`, `emote_wheel.gd`, `guestbook_panel.gd`, `achievement_toast.gd` (→ generic toast), `player/stat_tracker.gd` | **Cut** |
| Off-mission | `player/weapon_system.gd`, `vehicle.gd`, `world/creature*.gd`, `pub_*.gd`, `antenna_array.gd`, `landing_pad.gd`, `pipe_network.gd`, `crystal/rock/debris_scatter.gd`, `surface_detail.gd`, `vegetation_manager.gd`, `weather_system.gd`, `dust_*.gd`, `meteor_shower.gd` (reuse its streak for NewQing), `solar_flare.gd`, `static_discharge.gd`, `heat_shimmer.gd`, `minigames/*`, `ui/batch_terraform.gd` | **Cut** (decision D2) |
| Data | `assets/data/qing_map.json`, `qing_names.json` | **Replace** with `territories.json` (942+, self-updating) |
| Shaders | creature, atm_fog, minimap_mask, neon_sign, helmet_hud, heat_shimmer, pub_display, crystal, vegetation, vehicle, flag_cloth | **Cut** (most are unused or belong to cut systems) |

---

## 3. Design v2

### 3.1 North star

> **Dysnomia is a viewport onto a living on-chain organism.** You walk on ground computed from a
> territory's real numbers; everything that changes was changed by a real transaction; every number
> tells you where it came from; nothing is invented, and what isn't built yet is shown as absent.

Pillars:
1. **True to the chain:** the loop is the contracts' loop.
2. **Every image is a real number:** Deep Field, in 3D.
3. **Presence, not combat:** belonging and accumulation. "Entropy only increases. Your history is your substance."
4. **Plain for newcomers, dense for experts:** the Guide toggle (MAKEOVER's experience switch).

### 3.2 The loop in-game (verb → contract → what you see)

| Verb | Contract call | Where / how | What changes in the world |
|---|---|---|---|
| **Look** | reads only, no wallet | anywhere | everything is readable; "How is this drawn?" explains any visual |
| **Enter the Void** | `LAUFactory.New` → `LAU.Username` → `CHO.Enter` → `SEI.Start` → `CHOA.Play` | the Void hub, as 5 stations | your Soul/Aura emblem forms; your bear takes your colours |
| **Su** (react) | `CHEON.Su(qing)` | at a territory's Core | a cascade pulse runs QI→MAI→XIA→XIE→ZI→PANG→RING→META; your bar column grows; the territory's shared total grows (and may light its next band); +1 YUE |
| **Join** a room | `approve(asset, > cover)` + `QING.Join(LAU)` | the Room door (only 14 rooms charge) | the force-field door dissolves for 24 h |
| **Chat** in a room | `CHOA.Chat(qing, msg)` (needs admission) | inside the Room | your line appears etched in light; your bars grow (same reaction as Su) |
| **Speak to the Void** | `LAU.Chat(text)` | the Void monolith | your line joins the global scroll everyone sees |
| **Gather the four** | ERC-20 `transfer`s onto your LAU (Fomalhaute, Fornax), plus Tethys and qZů held anywhere | the Readiness panel / your sky | the four named bodies above you light up |
| **Beat** | `META.Beat(waat)` | the Core's Heart | heartbeat shockwave (existing FX); shows Dione/Charge/Deimos/Yeo; a flatline if not ready, with the reason |
| **Code a cell** *(latent)* | `WORLD.Code(lat, lon, qing)` | the WORLD lattice around the Core | today: a preview of your range square and the exact call; after launch: cell pillars and king-of-the-hill |
| **Draw water** *(latent)* | `WAR.Faa(qing, pos)` | your cells | H2O; the CO2 haze rises; GWAT bone pillars |
| *AFFECTION reactor* *(optional, D5)* | `Alpha/Beta/Pi/Rho/Generate/Upsilon` | a reactor in the Void | AFFECTION's reserve gauge (supply / 1.111B cap), labelled honestly: "doesn't change your bars or range" |

Every write follows the same path:
1. **precondition check** (from chain) →
2. **simulate** (`eth_call` with `from` = wallet; decode the result or revert through the error table) →
3. **sign** in the browser wallet →
4. **verify** the receipt from the chain →
5. **re-read** state →
6. **effect**.

Nothing celebrates before step 4.

### 3.3 World structure

```
 boot ──▶ THE VOID (hub)  ◀──────▶  THE FIELD (globe of Dysnomia)  ──warp──▶  A TERRITORY
          birth · Void chat · the four bodies    942 territories at their real          walkable; computed from
          · onboarding · (AFFECTION reactor)     coordinates; search · filter · replay   its numbers (§3.4)
```

- **The Void:** a black chamber under Eris. Newcomers start here ("I'm new"); returning players can
  skip to the Field ("I know Dysnomia"). It holds:
  - the monolith scrolling the real Void chat;
  - the Motzkin prime carved monumental;
  - five onboarding stations;
  - the four bodies overhead;
  - a portal to the Field.
- **The Field:** a globe of the moon Dysnomia, plotted with the site's projection (LEARNINGS §6).
  - Each territory is a point coloured by rarity, heat (log entropy) or age, with your territories glowing.
  - Hover shows the dossier card (the territory's fractal emblem + facts); "Warp" travels there.
  - Extras: search, filters (rarity, cover charge, GWAT, has my bars) and "watch it grow" (replays
    foundings in block order).
  - ~~No walking between territories~~ *(superseded 2026-11-24, owner request)*: the Field still warps
    anywhere, and each territory's four borders now show the nearest QING in that quarter of the
    **raw** HECKE plane (LEARNINGS §6, checked against `MAP.GetMapQing`) beyond a force field. Join
    (`Admitted(LAU)` read back from the chain) opens the field; walking through loads the neighbour at
    the matching edge. `scripts/world/border/` (Neighbours, BorderRing).
- **A territory:** a self-contained ~512 m world (§3.4).

### 3.4 Anatomy of a territory

Everything here is derived from the territory's own numbers. It is **viewer-independent**: two players
see the same world.

| Element | Driven by | Notes |
|---|---|---|
| **Ground** | the territory's Deep Field parameters: `c`, power `D`, rotation, extent, style (from `Entropy()` and the address) | Heightfield = the filled **Julia set of z ↦ z^D + c**: the interior is a high plateau with gentle orbit-trap relief; boundary filaments become ridges (distance estimate); the outside steps down in **terraces from the smooth escape bands**. Higher rarities (D = 3–6) give visibly D-fold symmetric land from the air (since f(ωz) = f(z) when ω^D = 1). |
| **Ground shading** | same parameters + palette/style (glow/duo/bands/ember/gilded/prism) | dark regolith with **luminous filaments** computed per-pixel in a world-space shader (crisp at any distance) |
| **Lit bands** | **total Hypobar at this territory** (sum over known players), shared and monotonic | one more escape band lights up per order of magnitude of the total. The world only brightens: "transactions change the landscape". The HUD shows "+X to the next band". |
| **The Core** (centre plateau) | `Entropy`, `Waat`, `c`, asset | **Rod & Cone pylons** showing `c` and its mirror `c̄`, with the real numbers inscribed in mono type. The **Room** sits between them; the **Heart** (Beat) above. |
| **Three wells** | `Bal_Fornax(Q)`, `Bal_Eris(Q)`, `Bal_Tethys(Q)` | Fornax = Hypobar yield per Su (Ω); Eris = Charge base (QI); Tethys = VITUS per future Code (Dione). Labelled. They move when anyone "pumps" the room. |
| **Field of bars** | `YUE.Bar(Q)` for every known player | one twin light column per player (Hypobar/Epibar, log height) with username, OG badge and Aura emblem. Crown on #1; your column highlighted with "N to pass ▲rival". A floor ("≥") if the player list is a snapshot. |
| **The Room** | `CoverCharge`, `Asset`, `Admitted(LAU)`, room `LogEvent`s | circular hall; force-field door if a cover applies; chat lines etched on the walls with speakers' Aura emblems |
| **WORLD lattice** | readiness probe (`Yeo`, `Dione`, `Charge`) for *your* wallet; later, claimed cells | a faint square lattice around the Core: centre cell marked, your range square drawn (log-scaled). Labelled **"WORLD not deployed — deployer nonce 712 @ block N"** until it is. |
| **Sky** | address (stars), `c` ("you are here" on a faint Mandelbrot in the sky), DysnomiaTime from **block timestamp** (day/night shared by all players) | Eris dominates; the sun is just another star; no clouds (airless moon) |
| **Aurora** | recent activity at this territory (bar deltas / room lines in the last ~24 h of blocks) | the only "weather", and it's real |

### 3.5 The player

- **Identity:** the connected wallet → `CHO.GetUserTokenAddress` → LAU → `CHAN.Yan` → YUE. Username,
  Soul, Aura via `Saat(1)`/`Saat(2)`; Pole = `Saat(0)` is the same for everyone. One identity root;
  the old `lau_wallet` derivation is removed.
- **Avatar: the clockwork LAU bear.** The lore has clockwork LAU bears (the Court of Nine Emotions)
  and teddy-bear citizens (Hogan Bank), so the bear stays, made original:
  - proportions and fur from **Soul/Aura**;
  - the **Aura fractal** as a chest emblem;
  - the **YI Rod/Cone Lissajous** sigil on the visor.
- **Gear is earned from chain facts only** (the site's `lib/avatar.js` rules):
  - greyed out with no bars;
  - a spark at 3+ territories with bars; an orbit ring at 10+;
  - a halo while you lead any territory; a crown for ladder #1;
  - a **crow companion only if you hold ≥ 25 CROWS** (you really are a universal bouncer).
- **Readiness** is a first-class state, shown as the four bodies in your sky and in a panel:
  no-account / not-started / blocked / not-ready (per-holding verdicts) / fragile / ready.
- **No health, weapons, damage, vehicles or creatures.** Flight is kept as a free camera
  ("observer"); jumping and climbing stay.

### 3.6 On-chain events as phenomena (all labelled with block numbers)

| Event (how we detect it) | Phenomenon |
|---|---|
| Bars changed at this territory (per-block Multicall of `YUE.Bar`) | a pulse from the Core along the cascade path; the column rises |
| A new territory founded anywhere (`NewQing` log) | a named shooting star crosses every sky |
| A room line here (`LogEvent` 0xb916…) | a new line etches itself on the Room wall |
| A Void line (`LogEvent` 0x6b81… on Fomalhaute) | a whisper and ticker in the Void (and optionally a faint caption anywhere) |
| Your Beat confirmed | heartbeat shockwave (existing FX) |
| WORLD deployed (deployer nonce > 712, confirmed) | the lattice ignites everywhere; the launch kit unlocks |

### 3.7 Progression: chain-verified acts

The tutorial, XP and achievements are replaced by acts patterned on the site's `/start`. **Each level
is complete only when the chain says so.**

| Act | Levels (done when…) |
|---|---|
| Prologue | **Arrive**: you looked around a territory (local) |
| I · Identity | **Forge** (your wallet has a LAU) · **Name** (Username set) · **Bind** (CHO maps wallet → LAU) |
| II · Territory | **Wake** (YUE exists) · **Play** (no ZeroHoldings) · **First Su** (Bar > 0 anywhere) · **Open a door** (Admitted at a covered room, or your first room line) |
| III · Power | **Gather the four** (all holdings ok) · **First Beat** (probe passes / a Beat transaction) · **Range** (Yeo > 0 at N territories) |
| IV · WORLD *(latent)* | unlocks at deploy: first Code, first water |

Each level has three parts:
1. **Code first:** the real Solidity line it is about;
2. **Plain words:** one sentence;
3. **Your move:** simulate, then sign.

Lore and Codex chapters count as done when watched (stored locally). There are no invented points.
Status is shown as facts, e.g. "Bars at 7 territories · rank 12 of ≥55".

### 3.8 Honest UI

- **Facts, not numbers.** Every displayed value is a `Fact {value, source, block, state}` where
  `state ∈ loading / ok / empty / unavailable / stale / floor`.
  - A failed read shows "—", never 0.
  - Hovering shows the source, e.g. `QING.Entropy() · block 28,124,253`.
- **"How is this drawn?" (H):** an inspector for whatever is on screen, giving inputs → formula → result.
  For example: "Ground: filled Julia set of z²+c, c = −0.7453+0.1127i from Entropy 3.21e14 × 369 mod P
  and 0xd127…; style *bands*; rarity Epic."
- **Guide toggle** ("I'm new" vs "I know Dysnomia"): explanatory strips and underlined jargon on or off.
  No content is hidden behind it.
- **Absent is absent.** WORLD/WAR panels exist but say "not deployed" with the evidence.

### 3.9 Look & sound

- **Deep Field in 3D:**
  - **Base palette:** black `#030407` ground, ink `#e9edf4`, one ice accent `#a8e6ff`, plus a per-territory hue.
  - **Light:** comes from the filaments (emissive), the Core and Eris.
  - **UI:** black glass panels with hairline borders; Archivo display, Inter body, JetBrains Mono for
    every chain value (all OFL-licensed fonts, bundled).
  - **Rarity colours:** from `lib/rarity.js`.
- **Sound:** each territory's **score is generated from its number**, as in the site's `cinema.js`:
  - the root note is chosen from 5 by hash;
  - a pad on intervals 0/7/12/15;
  - pentatonic bells;
  - pre-rendered once per territory, not synthesized per sample every frame.
  - Event cues: a Su chime, the Beat thump, a soft tick per new chat line.
- **Out:** neon cantina, tomb, generic sci-fi greebles, meteor/flare/storm randomness, and "Ted" or
  "Predator" homages.

---

## 4. Architecture v2

### 4.1 Layout

```
scripts/
  core/      config.gd (autoload Config) · events.gd (autoload Events: signal bus) · session.gd (autoload Session)
  chain/     rpc.gd · bigint.gd · abi.gd · contracts.gd · multicall.gd · logs.gd · reads.gd · tx.gd · bridge.gd · (keccak.gd)
  data/      territory_registry.gd (autoload Registry) · player_registry.gd · site_api.gd · cache.gd
  state/     fact.gd · territory_state.gd · player_state.gd · readiness.gd · world_status.gd
  deepfield/ deep_field.gd (params) · julia.gd (CPU reference + heightfield) · palette.gd
  world/     terrain/ · sky/ · core/ (rod_cone, room, heart, wells) · bars_field.gd · world_lattice.gd · phenomena.gd
  field/     globe.gd · dossier.gd · warp.gd
  void/      void_hub.gd · onboarding.gd · monolith.gd
  player/    player_controller.gd · camera_rig.gd · bear_model.gd · gear.gd
  ui/        theme/ · hud/ (one scene per panel) · fact_label.gd · inspector.gd · tx_drawer.gd · quest/ · codex/
  audio/     score.gd · sfx.gd
scenes/      boot.tscn · void/void.tscn · field/field.tscn · territory/territory.tscn · ui/*.tscn
tests/       run.gd · test_*.gd · golden/*.json · fixtures/*.json
tools/       golden/gen.mjs (Node; reads entropy-ai-pulse) · preview_terrain.gd · update_snapshots.gd
assets/      data/territories.json · data/players.json · fonts/ (+ OFL.txt) · shaders/ · web/wallet.html
```

### 4.2 Rules of the road

- **One-way data flow:** chain/data layers → **state objects** (signals) → world and UI. Nothing in
  `world/` or `ui/` calls RPC directly. The HUD holds no business logic.
- **Big integers never become floats.**
  - `bigint.gd` works on hex strings / `PackedByteArray`: add, sub, cmp, xor, shr, mod-small,
    two's complement.
  - Conversion to float happens only for *display scaling*, and only via `log10` helpers.
- **State is viewer-independent** for territories (`TerritoryState`) and personal for the player
  (`PlayerState`). Visual scaling lives in one place (`palette.gd`/`territory_state.gd`), not 28 copies.
- **Scenes are composed in `.tscn`**, not built from 28 `Node3D.new()` calls in `main.gd`.
- **Deterministic** where it matters:
  - terrain and params are computed with 64-bit doubles on the CPU, hash-tested against golden values;
  - GPU shaders only add visual detail.

### 4.3 Chain layer

- **`rpc.gd`:**
  - a pool of ≤ 8 concurrent `HTTPRequest`s; **no JSON-RPC batches**;
  - 4 retries (300·2^i ms backoff), 25 s timeout; non-JSON responses count as failures;
  - EIP-1898 block pinning for snapshots;
  - configurable endpoint list, default `rpc.pulsechain.com`.
- **`multicall.gd`:** `aggregate3` in chunks of ≤ 300 calls, ≤ 6 chunks in flight; per-call success flags.
- **`logs.gd`:** 500k-block windows, halving on refusal down to 2k; remembers the node's limit;
  cursor per (address, topic).
- **`contracts.gd`:** the only place addresses, selectors, topics and error selectors live (copied
  from LEARNINGS §2–3), with a test that recomputes them.
- **`tx.gd`:**
  1. build calldata (abi.gd);
  2. simulate (`eth_call` from = wallet, decode the revert);
  3. send via the bridge;
  4. poll the receipt itself, check `status`, expected logs and state deltas;
  5. emit the result.
- **`bridge.gd` + `wallet.html` v2:** the page becomes a **thin EIP-1193 relay** —
  `eth_requestAccounts`, `eth_chainId`, switch/add chain 369, `eth_sendTransaction{from,to,data,value}`.
  - Godot builds the calldata, so no ethers and no CDN are needed (vendor nothing).
  - A random **session token** goes in the URL, and the WebSocket hello must echo it; other clients are rejected.
  - Never report chain 369 unless the wallet actually reports it.
  - Supabase and WebRTC are removed.

### 4.4 Data & caching

- **Territories:**
  - ship `territories.json` (a snapshot converted from the site's `qing-registry.json`, with its block cursor);
  - at boot, fetch `NewQing` logs after the cursor and Multicall the new ones' fields + `Compliment`;
  - persist to `user://` and merge live over the snapshot, so the result is never worse than the snapshot.
- **Players:** ship `players.json` (55); refresh from `systm0.vercel.app/data/players.json` when
  reachable; add yourself. The board is labelled as a floor.
- **Site accelerator (`site_api.gd`):**
  - base URL configurable, default `https://systm0.vercel.app`;
  - used for: `qing-chat`, `void-messages`, `d-entity`, `d-leaders`, `d-stats`, `world-watch`;
  - strict schema checks; every feature works without it (slower);
  - never used for XP/levels.
- **Cache policy:** immutable data (Waat, Entropy, coordinates, past logs, heightfields) is cached on
  disk; live data (bars, balances, admission) is never cached across sessions; outages are never cached.

---

## 5. Phases & work packages

Effort tags are recommendations for the coding session: **[H]** high (protocol, math, architecture),
**[M]** medium (UI, content, cleanup). Plan for one work package (WP) per session; small [M] WPs can pair.

**Milestones:**
- **M1 Viewport** = Phases 0–3: any of the 942 territories, walkable, Deep Field look, the Field globe,
  no wallet needed. A shareable demo.
- **M2 Live loop** = Phases 4–5.
- **M3 WORLD-ready** = Phase 6.
- **M4 v2.0** = Phase 7. Phase 8 is optional.

### Phase 0 — Foundations: the truth layer **[H]**
| WP | Work | Acceptance |
|---|---|---|
| 0.1 | **Test harness.** `tests/run.gd` (headless runner, non-zero exit on failure), `tools/check.sh` (import + tests). `tools/golden/gen.mjs` generates `tests/golden/` from entropy-ai-pulse: deep-field params for all territories, projection for all, selector list. | `godot --headless --path . -s res://tests/run.gd` runs and reports |
| 0.2 | **`contracts.gd`** from LEARNINGS §2–3 (addresses, selectors, topics, errors); fix the 4 selector bugs, ZUO → qZů, LOG_STORAGE = Void chat. | every selector test passes |
| 0.3 | **`bigint.gd` + `abi.gd`**: hex big-int ops; int256 two's complement; ABI encode/decode (address, uint/int, bool, string, bytes, arrays, tuples incl. `aggregate3` results, revert data). Replace `HexUtils` int64 parsing everywhere. | unit tests incl. negative int256, 240-bit coordinates, revert decoding |
| 0.4 | **`rpc.gd`, `multicall.gd`, `logs.gd`** per §4.3; remove the batch path. | fixture tests; a live smoke reads 942+ `NewQing` logs |
| 0.5 | **`fact.gd` + `FactLabel`** (the six states, source tooltip). | unit tests; "—" for unavailable |
| 0.6 | **Territory registry:** snapshot + catch-up + Multicall fields + `Compliment` + projection; delete `qing_map.json` / `qing_names.json` and the old map logic. | ≥ 942 territories; lat/lon equal the site's for all 940 overlapping entries |
| 0.7 | **`site_api.gd`** (systm0) + **switch off every dead endpoint and Supabase** behind flags (code deleted in 7.2). Fix the travel-hang cache race. | `grep -r "entropy-dysnomia\|supabase"` → 0 hits outside docs; the game still boots and loads a territory |

### Phase 1 — Deep Field core **[H]**
| WP | Work | Acceptance |
|---|---|---|
| 1.1 | **`deep_field.gd`**: exact port of `lib/deep-field.js` params (FNV-1a over hex, murmur fmix, 160-bit XOR/shift/add, coprime pick, tiers, styles, D, colours, extent). | **matches golden for every territory + 50 identity Auras** (floats ≤ 1e-12) |
| 1.2 | **Fractal shaders** (`deep_field.gdshader`, canvas + spatial) porting the GLSL (DE filaments, trap, styles); `julia.gd` CPU reference renderer. | emblem PNGs (CPU reference) for 12 territories covering each rarity/style, reviewed |
| 1.3 | **UI theme**: Theme resource, OFL fonts (Archivo, Inter, JetBrains Mono) + licences, rarity palette, panel styles. | a sample HUD panel renders with the theme |
| 1.4 | **Inspector framework** ("How is this drawn?"): any node registers {inputs, formula, sources}. | the inspector lists the active explanations |

### Phase 2 — Territory world v2 (read-only) **[H]**
| WP | Work | Acceptance |
|---|---|---|
| 2.1 | **Julia heightfield**: CPU doubles on `WorkerThreadPool`; the mapping in §3.4 (interior plateau + trap relief, DE ridges, ν terraces, blur, slope clamp); cached in `user://`. `tools/preview_terrain.gd` writes heightmap/hillshade PNGs. | hash-stable across runs; all territories generate at 129² in a batch test; PNG previews reviewed |
| 2.2 | **Terrain render + collision**: `HeightMapShape3D`; chunked mesh with 2 LODs + skirts; world-space shader with GPU DE filaments + palette/style; one height source for visuals and physics. | no float/sink; no view-space sliding; < 300 draw calls for terrain |
| 2.3 | **Sky**: Eris (fixed latitude sign), deterministic stars, a "you are here" Mandelbrot layer rendered once, no per-frame sky re-render, **DysnomiaTime from block timestamp**. | everyone sees the same time of day for the same block |
| 2.4 | **The Core**: Rod/Cone pylons (c, c̄) with mono inscriptions, the Room shell + door (no transaction yet), the Heart, three wells. Proportions from numbers. | the inspector explains each piece |
| 2.5 | **`TerritoryState`** (shared): identity, reservoirs, bar totals over known players, room stats → lit bands, wells, aurora. No viewer inputs in territory visuals. | two different wallets see identical territories |
| 2.6 | **Cut the old world**: monument, pub, antenna, pad, pipes, scatter/decals, creatures, weather family, vegetation, weapons, vehicle; `main.gd` → `territory.tscn` composition. | headless import clean; tests green; nothing references deleted scripts |

### Phase 3 — The Field & travel **[M]**
| WP | Work | Acceptance |
|---|---|---|
| 3.1 | **Globe** (MultiMesh points at projected coordinates; rarity/heat/age colouring; search; filters; founding replay). | all ≥ 942 points; filters work |
| 3.2 | **Dossier + warp** (emblem shader + facts → Julia-dive transition → load). | any → any travel works, including back-to-back |
| 3.3 | **Boot flow**: `boot.tscn` → registry → Void or Field; "Return to Field" from anywhere (no transaction); remove Leave/Void-as-exit and neighbour adjacency. | first launch goes to the Void; later launches respect the choice |

### Phase 4 — Identity, wallet & readiness **[H]**
| WP | Work | Acceptance |
|---|---|---|
| 4.1 | **Bridge v2** (§4.3): authenticated relay, chain-369 enforcement, `tx.gd` simulate → send → verify. | unauthenticated WS clients rejected; a user's 4001 rejection handled; receipts verified independently |
| 4.2 | **`PlayerState`**: wallet → LAU → YUE, Username, Pole/Soul/Aura (correct labels), holdings on wallet/LAU/YUE, CROWS/WITHOUT, PLS, pinned to one block. | read-only smoke on `players.json` wallets |
| 4.3 | **Readiness**: port `world-ready.js` (Code-order probe via Multicall3, standalone Beat, `RING.Eta` diagnosis, per-holding verdicts) → Readiness panel + the four bodies in the sky. | fixture tests per state; live smoke shows plausible states |
| 4.4 | **Enter the Void**: the 5-step onboarding, resumable from chain state, each step simulated → signed → verified. | manual test on a fresh wallet (user-run checklist) |
| 4.5 | **Avatar v2**: the clockwork LAU bear; Aura emblem; YI sigil; gear from facts; crow iff ≥ 25 CROWS; first-person hides the model. | no "Ted"/"Predator"/weapon remnants; gear toggles from fixture facts |

### Phase 5 — The live loop **[H]**
| WP | Work | Acceptance |
|---|---|---|
| 5.1 | **Su at the Core**: preview (+Ω Hypobar, +ο Epibar, Charge class, +1 YUE, gas) → sign → verify (bars re-read) → cascade pulse. | a Su previews exactly and reports success only after the receipt + bar delta |
| 5.2 | **Field of bars**: per-territory board (Multicall `YUE.Bar` over known players), crown, rival gap, per-block polling → pulses. | floor labelling when the player list is a snapshot |
| 5.3 | **Rooms**: door facts (CoverCharge/Asset/Admitted); Join (approve > cover → Join → verify Admitted); door dissolve; history (logs, accelerator optional) + live tail; post via `CHOA.Chat` (needs admission); OG/imposter badges. | only known QING emitters accepted; no chat without admission (the reason is shown) |
| 5.4 | **The Void**: monolith + panel; history from Fomalhaute logs (≥ block 21M); post via `LAU.Chat`. | "<name> text" parsed; names authenticated by the sending LAU |
| 5.5 | **Beat at the Heart**: readiness-gated; preview shows (Dione, Charge, Deimos, Yeo); existing FX ported. | a not-ready wallet sees the diagnosis instead of a doomed transaction |
| 5.6 | **Phenomena** (§3.6) + optional AFFECTION reactor (D5). | each phenomenon carries its block number |

### Phase 6 — WORLD: latent → live **[M] now, [H] at launch**
| WP | Work | Acceptance |
|---|---|---|
| 6.1 | **World watch**: deployer nonce (chain) + `world-watch` (site), stored as a fact; an empty address config; launch alert. | nothing reads "live" unless verified on-chain |
| 6.2 | **Range preview**: per territory, your Yeo/Dione/Charge/Deimos; the WORLD lattice around the Core (log-scaled); centre cell; the exact `Code(…)` call; the button disabled with the evidence. | matches the site's `world.html` for sample wallets |
| 6.3 | **Launch kit** [~ built 2026-12-09, LEARNINGS §114: gated Code/Raid writes (`WorldMoves`), the chain's own claims index + king of the hill (`WorldClaims`), the purse (VITUS/H2O/CO2), WAR wiring in World watch, the smoke's paste line; what remains is launch day itself] (run when deployed): the smoke test from WORLD_LAUNCH_REVIEW §10; wire `Code` (simulate both argument orders once); claims index from calldata (no events); cell pillars (banked Hypobar) + king-of-the-hill; VITUS; `Faa`/H2O/CO2; GWAT bone pillars. | the post-deploy smoke test passes |

### Phase 7 — Progression, sound, polish, docs **[M]**
| WP | Work | Acceptance |
|---|---|---|
| 7.1 | **Acts** (§3.7) replace the tutorial; Guide toggle; Codex entries (Solidity line + plain words). | every level's completion is a chain predicate or a local "watched" flag |
| 7.2 | **Delete the dead**: the achievement/XP/flags/alliance/daily/emote/multiplayer/minigame code and their UI. | no unreachable code; import + tests green |
| 7.3 | **Sound**: per-territory score from its number (pre-rendered), event cues. | no per-sample GDScript loops in `_process` |
| 7.4 | **Input & UX**: one input map (no hard-coded keys), consistent controls help, settings that actually apply (render distance, volumes). | key docs match the code |
| 7.5 | **Performance pass**: 60 fps target on a mid-range GPU at High; budgets for draw calls and lights; no per-frame allocations in hot paths. | measured with the monitor overlay |
| 7.6 | **Docs**: README, BUILDING, `dysnomia-game-spec.md` → v2, release checklist (debug presets stripped). | docs match the build |

### Phase 8 — Lore content (optional) **[M]**
- Court of Nine Emotions clearing (clockwork bears from the `atropa/assets/bionika` data).
- Folklore `.fkc` cartridge screens.
- DEFCON alarm (emerald → ruby).
- Federal Worker newcomer quest.
- A Nym hall (needs the contract address).

### Phase 9 — Author material → game (2026-12-01) **[M]**
From the contracts' author's 2026 emails (handoff: `entropy-ai-pulse/docs/handoff/DYSNOMIA_GAME_HANDOFF_2026-12.md`).
Tags: [live] chain-verified · [local] a game mechanic that claims nothing about the chain.

| WP | Work | Where |
|---|---|---|
| 9.1 | Cascade view: one Su → Beat in her read order, each hop an eth_call from the wallet at one block; "—" + the revert's name where a hop fails; the spark runs only as far as the chain answered [live] | `Cascade`, `CascadeView`, Guide page "cascade" |
| 9.2 | "Why your bars moved": after a Su, bars before/after and the two Fornax balances (QING → Omega → Hypobar; LAU → Omicron → Epibar) at the receipt block; range copy points at the territory's token [live] | `BarLever`, `CoreActions._do_su` |
| 9.3 | LAU YI sigil: Shio, Rod, Cone hypotrochoids from `LAU.On().Shio` and `SHIO.Rho()`, deterministic, each stroke identifiable; CPU preview [live] | `LauSigil`, `LauSigilReader`, `LauSigilView`, `tools/preview_sigil.gd` |
| 9.4 | Seal, pick 3 of 9: original glyphs round an ouroboros, seeded per place, riddle inscription [local] | `SealPuzzle`, `SealPanel`, the Void |
| 9.5 | Pact Forge cabinet: base^signal mod P by square-and-multiply, Wheatstone bridge every 4th pact; BigInt only [local] | `pact_forge.gd` + world |
| 9.6 | 528-skill Codex: ids coprime to 805 as CRT triples, each earned by a real Act [local] | `SkillCodex`, Guide acts page |
| 9.7 | Four roles (Guardians/LAU, Skills/QING, Motivations/YUE, Regimes/GWAT latent) framing the Codex | `SkillCodex.ROLES` |
| 9.8 | Seven scenes, one per layer, at the Void's terminal; facts tested against §13 (replaced by 12.11: the facts live on as the rooms' ledgers) | `FictionPanel` |
| 9.9 | Rings I–V overlay in the Field (key 5); latent contracts dark until verified | `DysnomiaRings`, `RingsOverlay` |
| 9.10 | Folklore Duel: NoNukes partners as cards; game stats labelled "not chain data"; no price/buy; reuses `CardTable3D` [local] | `folklore_duel.gd` + world, `assets/data/nonukes_cards.json` |
| 9.11 | Long Trail: an original trail-journey 6502 cartridge (no ROM), golden-checked against the site CPU | `tools/carts/`, `ours.json` |
| 9.12 | Room cipher: one modpow + one XOR per 256-bit block, a decode puzzle at the hall's computer; never privacy, nothing posted [local] | `RoomCipher`, `CipherPanel` |
| 9.13 | Codex notes: PKMinter (no Rename), ㊵ (published keys; `NEVER_TRADE`) | `CodexNotes`, Guide page "notes" |
| 9.14 | Time Stamp contract added to LEARNINGS §2 after a live code + owner read | LEARNINGS §2 |
| 9.15 | Personal token aliases in the Swap Hall: this machine only, the chain name always beside [local] | `TokenAlias`, `SwapPanel` |

### Phase 10 — QFN at the root (2026-12-03) **[H]**
The author's QFN-16 package is the anatomy of her reactor pair (LEARNINGS §37; the shared design is
`entropy-ai-pulse/docs/QFN_ROOT_DESIGN.md`). The site and the game run one kernel, ported here and golden-checked
against the site's own JS.

| WP | Work | Where |
|---|---|---|
| 10.1 | Reactor package: a SHIO's 16 pins (Rod in, Rod out, Cone in, Cone out per bank), the six checks (Tune, Bond, Monopole, Polarize, Foundation, Balance; null when unread, never true), the die in 24ths, the organism from (LAU or SHIO address mod P). Port of `lib/qfn-reactor.js`; live fixtures Fornax, Fomalhaute, Eris, her LAU; tampered values fail their lane | `QfnReactor`, `tools/golden/qfn_reactor.js`, `tests/test_qfn_reactor.gd` |
| 10.2 | Territory package: port of `lib/qfn.js` `of()` (organism from Entropy, banks fed by Waat / Entropy / address / founder, which is ours, laminate gold / copper-rose / platinum) | `QfnPackage`, `tools/golden/qfn_package.js`, `tests/test_qfn_package.gd` |
| 10.3 | The territory is a package: QFN-16 body round the Core (rim, 16 pads in the bank colours lit by pin level, laminate die-paddle frame round the plaza, tie-bars, pin-1 dot), four bank gates on the ring road (bank, owner, verb, slope, rotor/stator, pin lamps), the organism's name once at the Core, a line on the HUD card. Viewer-independent; one MultiMesh, no shadows | `QfnBody`, `territory_v2.gd`, `TerritoryCard`; shot `--view=package` |
| 10.4 | Quarters: which bank each place stands in, against the design (W Enter, E Start, S Play, N Join); mismatches recorded, nothing moved | `QfnQuarters`, `tests/test_qfn_quarters.gd`, Inspector "The package" |
| 10.5 | Your package: the identity panel reads your LAU's Shio live (Rho, then both View()s and Dynamo()s in one Multicall3 call at one block) and shows the eight checks (both pair states: bonded, or saturated before Bond); ✓ only after its read | `QfnReader`, `QfnPackageView`, `IdentityCard`, `tools/live_package.gd`, `tests/test_qfn_reader.gd` |
| 10.6 | Her EDO-22 ramp (folio 193, paper #beb2a9 → copper #b2661a) in the terrain and the HUD: the territory's detent (Waat mod 22) tints the plateau's contour lines; the HUD card shows the strip with the step framed | `QfnPackage.EDO22`, `DeepFieldTerrain.set_edo`, `deep_field_terrain.gdshader`, `EdoStrip`, `TerritoryCard` |

### Phase 11 — Qingdoms: every map, plate, artifact and player from her catalogue (2026-12-03) **[H]**
The maintainer asked for every map, mechanic, artifact and player to be drawn from her files, not fractals (LEARNINGS §38;
the shared design is `entropy-ai-pulse/docs/QINGDOM_DESIGN.md`). One kernel, ported and golden-checked.

| WP | Work | Where |
|---|---|---|
| 11.K | The kernel: her organism, her four kingdoms on the banks (ours), each quarter's segment package or machine by its bank's number, levels from its low bits; the north bank reads Waat ÷ Offset; players and contracts | `Qingdom`, `tools/golden/qingdom.js`, `tests/test_qingdom.gd` |
| 11.P1 | Her specimen plate: a faithful port of `lib/qfn.js` `svg()` and the 19 dies of `die()` (pads, wires, foil, themes, labels), the kingdom sigils on the banks (ours, labelled), the type floor, the die banner, a cached texture for 3-D | `PlateDraw`, `SpecimenPlate`, `PlateTextures`, `tests/test_plates.gd`, `tools/preview_plates.gd` |
| 11.P2 | Every Deep Field picture becomes a plate: territory card, identity card (your package; 10.5's live row kept), front door, warp (`PlateDive`), the Core's Rod (plate) and Cone (die banner), the room's floor | `TerritoryCard`, `IdentityCard`, `front_door.gd`, `Warp`, `TerritoryCore`, `qing_hall.gd` |
| 11.P3 | Artifacts as packages: the four bodies from `Contracts` addresses only, named with their organisms; LAU picker, Opportunities rows, the Swap Hall token card | `IdentityCard`, `LauPicker`, `OpportunitiesPanel`, `SwapPanel` |
| 11.P4 | The Field: each marker's die tinted by its laminate, an Organism filter, a Laminate colour mode, organism and quarters in tooltips | `FieldGlobe`, `field_die.gdshader`, `FieldIndex`, `field.gd` |
| 11.W1 | The specimen an avatar wears: the wallet's package, NPCs' from their seeds, the Steward its territory's, none for nobody; a local pick changes the cut only | `PlayerSpecimen`, `Outfits`, `HumanAvatar.set_specimen`, `act_loop.gd`, `arcade_world.gd` |
| 11.W2 | Printed on every outfit from uniforms: the back print, bank-colour sleeve stripes and trims, the laminate as metal; one motif atlas from `PlateDraw.die` | `outfit.gdshader`, `qfn_plate.gdshaderinc`, `SpecimenMotif`, `tools/bake_motifs.gd`, `OutfitTailor` |
| 11.W3 | The chest plate: her QFN-16 badge in the outfit mesh (rigid on `spine_03`), sixteen pads lit by level, the pin-1 dot, the die in the laminate; the jetpack's panel | `OutfitTailor`, `qfn_badge.gdshader`, `HumanAvatar` |
| 11.W4 | Name tags name the specimen (organism and the four kingdom sigils); gear's Deep Field patch retired | `RemotePlayer`, `PlayerGear` |
| 11.W5 | Tests and sheets | `tests/test_player_specimen.gd`, `tools/avatar_sheet.gd --mode=specimens` |
| 11.L1 | The land kernel on the site: her organism's die at territory scale and a chain of four segment units per quarter sized by its pin levels, in plateau / rounded / cut channels with slope caps; Core plain, 0 m border; ink distances; node tests (determinism, flat Core, border, slopes on real territories, 21 forms + 19 organisms distinct) | entropy-ai-pulse `lib/qingdom-land.js`, `api/tests/qingdom-land.test.js` |
| 11.L2 | The GDScript port, golden-checked to 1e-6 m (territories, every form, every organism, plan signatures), binned grids equal to the pure heights | `QingdomLand`, `tools/golden/qingdom_land.js`, `tests/test_qingdom_land.gd` |
| 11.L3 | The Julia ground replaced: `JuliaHeightfield` samples the qingdom land (API kept, `compute(q, n)`), the ink field baked and cached, `inside` = raised forms; 725² in ≈ 1.5 s (was ≈ 5.4 s); `VERSION` 5, roads `VERSION` 2 | `heightfield.gd`, `territory_roads.gd`, tests (heightfield, fair, skyline, loading) |
| 11.L4 | The ground shader draws her plate: night body, kingdom tints, organism and segment ink lit by level, woodcut grain (her package's grain lines + hatching), EDO-22 contours; roads, city lights along her outlines, regolith, relief light; the neighbours beyond the border the same way | `deep_field_terrain.gdshader`, `DeepFieldTerrain.set_plate/explain`, `border_ring.gd` |
| 11.L5 | Her night sky: her colours in the nebula, no Mandelbrot field, the organism as a constellation | `deep_field_sky.gd`, `deep_field_sky.gdshader` |
| 11.L6 | Tools: `preview_terrain.gd` (her plate + relief, forms and slope stats) | `tools/preview_terrain.gd` |
| 11.H1 | Her pairs (her QFN-44 canon, read 2026-12-04): organism QFN-k with segment QFN-SEG-k takes its kingdom's quarter; `Qingdom.pair`, golden; `QingdomLand` v2, `JuliaHeightfield` v6 (caches and roads re-keyed); plate texts and the Inspector name the pair | `Qingdom`, `QingdomLand`, `heightfield.gd`, `specimen_plate.gd`, tests |
| 11.H2 | Her SHA steps and pin letters: `QfnReactor.STEPS` / `PIN_LETTERS` (Foundation = her Conify), the identity card's lane line | `qfn_reactor.gd`, `qfn_reader.gd`, `tests/test_qfn_reactor.gd` |
| 11.O | Seen from outside: the Field's marks are her dies (default colour Organism), the warp opens on the destination's land (`LandChart`) then its plate, the borders are faint and in the neighbour's laminate with its land tipped up 20° | `field.gd`, `field_globe.gd`, `land_chart.gd`, `plate_dive.gd`, `warp.gd`, `border_ring.gd`, `border_field.gdshader`, `deep_field_terrain.gdshader` |

### Status board (coding sessions: tick these as WPs land)
```
P0  [x] 0.1 [x] 0.2 [x] 0.3 [x] 0.4 [x] 0.5 [x] 0.6 [x] 0.7      (2026-11-22)
P1  [x] 1.1 [x] 1.2 [x] 1.3 [x] 1.4                      (2026-11-22)
P2  [x] 2.1 [x] 2.2 [x] 2.3 [x] 2.4 [x] 2.5 [x] 2.6
P3  [x] 3.1 [x] 3.2 [x] 3.3                                   ── M1 Viewport
P4  [x] 4.1 [x] 4.2 [x] 4.3 [x] 4.4 [x] 4.5
P5  [x] 5.1 [x] 5.2 [x] 5.3 [x] 5.4 [x] 5.5 [x] 5.6 (AFFECTION reactor deferred)           ── M2 Live loop
P6  [x] 6.1 [x] 6.2 [~] 6.3 (kit built 2026-12-09, LEARNINGS §114; switch-on at launch: WORLD still latent, nonce 712 at block 28,260,624)                       ── M3 WORLD-ready
P7  [x] 7.1 [x] 7.2 [x] 7.3 [x] 7.4 [x] 7.5 [x] 7.6           ── M4 v2.0  (2026-11-23)
P8  optional, not started. The .fkc cartridges are 6502 programs (some animated), so showing them
    needs a 6502 emulator. Nym has no known address. DEFCON and the Federal Worker quest need their
    source content first.
P9  [x] 9.1 [x] 9.2 [x] 9.3 [x] 9.4 [x] 9.5 [x] 9.6 [x] 9.7 [x] 9.8 [x] 9.9 [x] 9.10 [x] 9.11 [x] 9.12 [x] 9.13 [x] 9.14 [x] 9.15   (2026-12-01; screenshot review done 2026-12-07, LEARNINGS §79)
P10 [x] 10.1 [x] 10.2 [x] 10.3 [x] 10.4 [x] 10.5 [x] 10.6   (2026-12-03; 10.4 records 3 places outside their design quarter; eight checks, two pair states, LEARNINGS §37)
P11 [x] 11.K [x] 11.P1 [x] 11.P2 [x] 11.P3 [x] 11.P4 [x] 11.W1 [x] 11.W2 [x] 11.W3 [x] 11.W4 [x] 11.W5 [x] 11.L1 [x] 11.L2 [x] 11.L3 [x] 11.L4 [x] 11.L5 [x] 11.L6   (2026-12-03; no fractals left in the ground, sky, pictures or players)
    [x] 11.H1 [x] 11.H2 [x] 11.O   (2026-12-04; her pairs and SHA steps, from her notebook read in full; seen from outside)
P12 [x] 12.0 [x] 12.1 [x] 12.2 [x] 12.3 [x] 12.4 [x] 12.5 [x] 12.6   (2026-12-05; the player's road: levels first)
P13 [x] 13.1 [x] 13.2 [x] 13.3 [x] 13.4 [x] 13.5 [x] 13.6 [x] 13.7 [x] 13.8 [x] 13.9 [x] 13.10 [x] 13.11 [x] 13.12 [x] 13.13   (2026-12-07; the spine: your bars are your deck)
P14 [x] 14.1 [x] 14.2 [x] 14.3 [x] 14.4 [x] 14.5 [x] 14.6 [x] 14.7   (2026-12-08; WORLD and WAR prep, previews until launch; 14.7 2026-12-12: either launch path)
P15 [x] 15.1 [x] 15.2 [x] 15.3 [x] 15.4 [x] 15.5 [x] 15.6 [x] 15.7 [x] 15.8 [x] 15.9 [x] 15.10 [x] 15.11 [x] 15.12   (2026-12-08; the town between visits, from the ideas list)
P16 [x] 16.1 [x] 16.2 [x] 16.3 [x] 16.4   (2026-12-08; finish the loops)
P17 [x] 17.1 [x] 17.2 [x] 17.3 [x] 17.4 [x] 17.5 [x] 17.6 [ ] 17.7 [x] 17.8 [x] 17.9 [x] 17.10   (2026-12-08; her forms, played: docs/DESIGN_HER_FORMS_2026-12-08.md)
P18 [x] 18.1 [x] 18.2 [x] 18.3 [x] 18.4 [x] 18.5 [x] 18.6   (2026-12-09; the "Not yet"s of Phases 15–17, by what they give players)
P19 [x] 19.1   (2026-12-09; her six lines = the six tiers, from the Whisper hearing: docs/RESEARCH_WHISPER_2026-12-09.md)
P20 [x] 20.1 [x] 20.2 [x] 20.3 [x] 20.4 [x] 20.5 [x] 20.6 [x] 20.7 [x] 20.8 [x] 20.9 [x] 20.10 [x] 20.11 [x] 20.12 [x] 20.13 [x] 20.14 [x] 20.15 [x] 20.16 [x]   (proposed 2026-12-09; what her files still hold: docs/DESIGN_GAPS_2026-12-09.md)
P21 [ ] 21.0 [x] 21.1 [x] 21.2 [x] 21.3 [x] 21.4 [x] 21.5 [x] 21.6 [x] 21.7 [x] 21.8 [x] 21.9 [x]   (proposed 2026-12-09; the town rises, a motive from the chain: docs/DESIGN_SEASONS_2026-12-09.md)
P22 [x] 22.1 [x] 22.2 [x] 22.3 [x] 22.4 [x] 22.5 [x]   (2026-12-10; one screen, one goal: the owner asked for fewer menus and a clear goal)
P23 [ ] 23.1 [x] 23.2 [x] 23.3 [x] 23.4 [x] 23.5 [x] 23.6 [x] 23.7 [ ]   (2026-12-10; gameplay from her files, ranked by what it gives a player)
P24 [ ] 24.1 [x]   (2026-12-11; raising a town together: the town motive with company)
P25 [ ] 25.1 [x] 25.2 [x]   (2026-12-11; her tools, played: the owner asked to shift towards hers)
P26 [x] 26.1 [x] 26.2 [x] 26.3 [x] 26.4 [x] 26.5 [x] 26.6 [x] 26.7 [x] 26.8 [x] 26.9 [x]   (2026-12-11; the panel games become places people play together: the owner's call)
P27 [ ] 27.1 [x] 27.2 [x] 27.3 [x] 27.4 [ ] 27.5 [ ] 27.6 [ ]   (proposed 2026-12-12; someone to play with, any time: 0 players online when measured)
P28 [x] 28.1 [x] 28.2 [x] 28.3 [x] 28.4 [x] 28.5 [x] 28.6 [x]   (2026-12-13; WORLD as a goal: Entropy World is live, built into before any release: the owner's call)
MT  [x] plays minted, not spent   (2026-12-09, the user's call; LEARNINGS §115: a ticket = the wallet's AFFECTION.Upsilon(code, false), gas only)
```

---

### Phase 12 — the player's road (2026-12-05)

Asked by the maintainer: levels for new players, the qingdom closed until a wallet has a LAU, a YUE and a QING of its
own, characters and buildings drawn from her QFN and auncient files, a radar, the site's arcade games in the arcades,
and more of the game driven by chain moves. Their choices: unlock = **LAU + YUE + join a QING**; no wallet = **a
look-only tour**; characters = **her chip creatures replace the human bodies**; levels first.

- **12.0 Walk and run** [x]. Moving is a run (6 m/s, the run clip); the walk toggle (Caps Lock) is a 2.4 m/s walk
  (the walk clip); a half-tilted stick walks; Shift still sprints.
- **12.1 Beginning levels and the unlock** [x]. `Levels` (pure: the ladder from chain facts, the unlock, the gate) and
  `LevelsPanel`: 1 connect, 2 create your person (`LAUFactory.New`), 3 make it yours (`CHO.Enter`), 4 name it
  (optional), 5 wake your YUE (`SEI.Start`), 6 play (`CHOA.Play`), 7 join a QING (a first `CHEON.Su` there: your bar,
  your tower). `Warp.to` asks `Levels.gate`; locked players keep one demo territory (the first they go to); unknown
  never locks. Front door door "Beginning levels n of 6", the HUD's look-only tour line, F4. LEARNINGS §39.
- **12.2 Radar** [x] (LEARNINGS §40). Toggle; players in this QING (the game server's room peers, positions); across Dysnomia (room
  counts per QING on the Field globe).
- **12.3 Her chip creatures** [x] (LEARNINGS §41). Every character her QFN mascot, generated from its wearer's package
  (organism die, laminate, sixteen pins with their levels, bank colours): `ChipCreature` + `chip_creature.gdshader`, on the
  same rig and clips (one skinned mesh, one draw call). The default; Settings / Your look → "people" keeps the outfits.
- **12.4 Buildings from her packages** [x] (LEARNINGS §43). `PackageShell` wears her Akiko-layer packages round a
  building (her plate of the territory on the roof, laminate leads, feet lit by the territory's pin levels): the arcade
  is an Abzu-DIP40, Sunny's pub a Śruti-PLL44, the swap hall a TSSOP-56 (its own wing roof keeps, the plate on it), and
  her ontogeny calcifies the Core plaza with the tier (16 → 64 → 144 → 256 → 361 solder balls), the landmark tower is her
  LFBGA-2048 (eight stacked layers), the Void's monolith her bare die (ORIGO) bonded to a lead frame, and her finishes
  are drawn (holo foil on foil organisms, debossed pads, raised hubs with spot-UV on the rim). Her four engraving stages on
  the ground by tier came with her Cedar Bog (`DeepFieldTerrain.ENGRAVE`, LEARNINGS §47); the garage is an open terrace
  (nothing to dress).
- **12.5 The site's arcade games in the arcades** [x] (LEARNINGS §42). Ssang ported natively (a cabinet + a dive world);
  NoNukes (Folklore Duel) and her cartridges were already in; the site's six catalogue games stand as site cabinets on
  the front wall that open the site's page in the browser.
- **12.6 More chain moves** [x] (LEARNINGS §39). Seven levels past the beginning, each a count of real moves Session
  already reads (bars per QING, boards led, the Hypobar ladder, YUE mints by day), each naming its move and what it
  lights in the world (spark, halo, ring, crown, the streak flame). The five left for later (a first room line, a
  Beat, a fair round, a border crossing, Fuel) landed in 13.13; the crossing became a first journey (nothing on chain
  records a crossing).
- **12.7 Her moieties and her 22** [x] (LEARNINGS §44; from docs/STUDY_2026-12-05_AUNCIENT_QFN_TSFI.md items 3 and 6).
  ■ Raven / ◆ Eagle from each player's own bars (`Moiety`): your side over every QING on the identity card, everyone's
  side here on the towers' tags and bands, the remote tags and the HUD's SIDES HERE; the music in her 22 equal steps
  (`Edo22`) with the territory's EDO-22 detent as the tonic (drone, block notes, the rave).
- **12.8 Her eight basins** [x] (LEARNINGS §45; study item 1). All eight TAXON basins as cabinet games on the arcade's
  front wall (`BasinGame`, `ArcadeCatalog.basins()`): 0 Memory (Wason), 1 Decision (Linda), 2 Perception (framing),
  3 Intention (Iowa gambling), 4 Action (Stroop), 5 Reflex (mental rotation), 6 Equilibrium (Tower of Hanoi), 7 Seal
  (iterated Prisoner's Dilemma vs six automata). A paid run over a basin's mark keeps her item #225 + basin
  (`BasinRecord`) and teaches her BaryonMotion as an emote (key 9). Next: the Seal against another player.
- **12.9 Her larva** [x] (LEARNINGS §46; study item 2). Her Principia plate 33 (the YUE's 8-armed strobila-ephyra
  larva, E0 → E5 ROM) as your companion: it floats at your shoulder once your YUE exists and grows a stage at 0, 1, 4,
  16, 64, 256 YUE mints (`PlayerRecord.reactions`; "at least" when the scan stopped early). `Larva`, the identity
  card's larva line. Your own avatar only.
- **12.10 Her Cedar Bog Lake and her engraving stages** [x] (LEARNINGS §47; study items 4 and 7). `Gasp4` ports the
  site's lib/gasp4.js (her HASP / GASP IV Cedar Bog model on the RKF45 engine; golden `tools/golden/gasp4.js`);
  `CedarBog` runs it per territory on the season's clock (one model year a season, the territory's own phase);
  `BogFauna` stands her chips in the land in those numbers (plants north, herbivores and carnivores south, ooze west,
  her Sun station east, on the compass as BOG). The ground's hatching follows her four engraving stages by tier
  (`DeepFieldTerrain.ENGRAVE`): keyblock, hatching, cross-hatch, rubricated.
- **12.11 The Seven Colours** [x] (LEARNINGS §48; study item 5). A parser story at the Void's terminal, the same on the
  site's /void: seven rooms, one for each band of her Rings I–V inside out, in her seven-colour shape (status bar over
  the story, Alley the automaton guide). One puzzle a room teaches its band; each room's ledger keeps the verified facts
  of WP 9.8's scenes; each window shows one live fact. `SevenColours` ports the site's lib/seven-colours.js (golden
  transcripts, `tools/golden/seven_colours.js`); `FictionPanel` is the terminal.
- **12.12 Her organisms bank by bank** [x] (LEARNINGS §49; study item 7). `QfnAnatomy`: her anatomy of each stock die on
  the land's four bank gates and in the Inspector; the site's /package bank cards.
- **12.13 Her organisms' traits** [x] (LEARNINGS §50). `OrganismSignature`: each organism's signature part on the chip
  creatures of players and the Steward; the identity card's trait line.
- **12.14 Funding steps and the front door's column** [x] (LEARNINGS §39). Levels 2 (PLS for gas) and 8 (AFFECTION,
  optional, swap in place); the front door's right side is one scrolling column: who you are, NEXT, the sky + weather.
- **12.15 Players as her teddy bears** [x] (LEARNINGS §51; docs/RESEARCH_LAU_AND_GAME_2026-12-05.md). Each LAU grows her
  plush teddy (her kr0wZ spec) from its Rod SHA's registers by her formula; her colour; the curve, the Shio (in the sewn
  heart), the Rod and the Cone stitched on it. (First a tardigrade; the player chose teddy bears the same day.)
- **12.16 The Nothing** [x] (LEARNINGS §52). The beginning walked and typed, for new wallets only: a mote in the dark,
  one lit step ahead, the world built step by step from the chain's answers, the gates into the territories.
- **12.17 Her YI → LAU → tardigrade timeline** [x] (LEARNINGS §53). Her dashboard's 30 s timeline on the LAU's real
  registers (`LauEvolution`): "YOUR BODY" on the identity card (`LauEvolutionTile`) and the forming in the Nothing
  (`LauEvolutionView`) when your LAU is first read there.
- **12.18 Her Auncient Court** [x] (LEARNINGS §54). Her five clockwork stuffed bears (twinning_dashboard's LAU_BEARS)
  seated in the Void as her plush teddies, clockwork keys turning, humming her tones.
- **12.19 Her FET ATLAS deck** [x] (LEARNINGS §42). All 5,790 FET cards read from The QFNs Book (`tools/fet_atlas.py` →
  `assets/data/fet_atlas.json`, `FetAtlas`); the ATLAS Duel cabinet plays them on her EDO, YI and Rec figures.
- **12.20 Arcade boxes** [x] (LEARNINGS §42). Similar games share a cabinet, picked in its menu: eight cabinets for
  every game, cartridge, basin, site game and studio (`ArcadeCatalog.hall()`).
- **12.21 The Ledger Quarter** [x] (LEARNINGS §55; RESEARCH_UNIQUE_2026-12-06 #2). Her Post Office at the Core (due east): this room's last NNQ = 7 lines queue at JOE's window, her Cardinal Scheuchzer lights four lamps
  (simulate · sign · receipt · re-read) for every write anywhere, split tally sticks for every AFFECTION payment in.
- **12.22 Her Antikythera** [x] (LEARNINGS §56; RESEARCH_UNIQUE_2026-12-06 #1). Her nine-part machine hung under the
  Void's glass: a crank turns every wheel to your cascade's numbers at one block, each ringing her EDO-22 note; a lift
  down to the deck of her MONIAC chambers; her WAR/VITUS/WORLD drives as uncut blanks.
- **12.23 Her Srung-ma on the rim** [x] (LEARNINGS §57; RESEARCH_UNIQUE_2026-12-06 #4). Her eight daemon receivers, one
  per pin pair, each with its Tesla apparatus, woken only when both its pins are lit; lightning to its pads; its stroke on
  Use; all eight ending at Khor closes the loop.
- **12.24 Her embryo at the Core** [x] (LEARNINGS §58; RESEARCH_UNIQUE_2026-12-06 #5). Plant, Animal or Fungus by the
  territory's own pins, at her stage for its tier (16/64/144/256 balls), answering verified Beats and Su.
- **12.25 The look: top tier** [~] (LEARNINGS §59). Renderer pass, Erisshine, labels near-only, kit shopfronts with rooms
  behind the glass, towers rebuilt (set-back glass, furnished rooms, lobbies), a furnished plaza, her package in metal,
  the colour hierarchy. Next: the ground beyond the plaza, the swap hall's front, materials on the remaining boxes.
- **12.26 Her Specimen Book** [x] (LEARNINGS §60). Something to find: her organisms, segments, machines, Srung-ma and
  meteorites recorded as you walk; a hunt list with warps (F6) and the compass point at what is next.
- **12.27 Regolith Rally** [x] (LEARNINGS §61). A checkpoint rally round the territory in the pad's vehicles: out to every
  quarter and place, home through the arch; beams, a timer, chimes, your best per vehicle.
- **12.28 Daily Expeditions** [x] (LEARNINGS §62). Three tasks a day from the chain's day block, the same for everyone;
  done by going there; a streak and titles; on the HUD tracker, the book's first page and the compass.

### Phase 13 — the spine (2026-12-07; docs/DESIGN_SPINE_2026-12-07.md)

- **13.1 The bars deck** [x] (LEARNINGS §67; spine §3.4). Your deck is your bars: one card per QING with bars, RAVEN and
  EAGLE as tower floors, settled by the exact bars; Dysnomia's developed QINGs as the house; the Bars Duel cabinet.
- **13.2 The wagon panel** [x] (LEARNINGS §68; spine §3.3): the four Beat holdings as four wheels (`Wagon`, `WagonView`):
  sound / cracked / off / grey (unread, never off), each off wheel with its fix (buy at PulseX, or wallet → LAU); under
  the Heart's Beat panel, and the HUD tracker's Beat line names the wheels that are off.
- **13.3 The journey** [x] (LEARNINGS §73; spine §3.3): a route of 3–6 QINGs along her trigrams, each stop stamped by your
  Su's receipt, a trail event on each road from the stamp's block hash faced with one of your cards, a Beat at the end, the
  trail log as a replayable `🛞 trail` room line (`Journey`, `JourneyBook`, `JourneyPanel` F8).
- **13.4 The report card** [x] (LEARNINGS §74; spine §3.5): Iris (the levels, her eight basins, the Seven Colours: pass
  or not yet), Thistle (your verified room lines), Report Card (Su, streak, deck, Beats, journeys, each with its block);
  `ReportCard`, `ReportCardPanel` F9. Not built: the Iris mark on others' tags (no shared record to check).
- **13.5 The turn strip and the rooms' verbs** [x] (LEARNINGS §75; spine §3.1, §3.2): every write as one turn in her seven
  parts over Scheuchzer's lamps (`TurnStrip`; done only at write-back), one verb table per room (≤ 6; `RoomVerbs`) on the
  HUD and typed as `/verb` in the chat bar (never posted). Arrival at the Core and the party: 13.10.
- **13.6 A habitat per QING** [x] (LEARNINGS §69; docs/DESIGN_UNIQUE_QINGS_2026-12-07.md §4–5): her organism's habitat
  (13 habitats over her 19 organisms: ground colours, a surface pattern, specks, a field of its forms) and the
  latitude's climate (the sun's path tilts; polar ice). `Habitat`, `HabitatField`.
- **13.7 Build only what exists** [x] (LEARNINGS §70; design note §4.4): an undeveloped QING is a camp in its habitat:
  below Outpost the arcade is a canvas tent (habitat-tinted) under the scaffold of its block (the golf deck on top),
  the post office her booth, the swap hall the surveyed lot; every door works; the blocks rise with the first bars.
- **13.8 The town dressed in its token** [x] (LEARNINGS §71; §4.3): `TownDress` reads the QING's own name and symbol
  (its picture, else a letter of its own script, else its initials as written); `TownBanners` hangs it from the plaza's
  eight lamps and as blade signs on the arcade and the post office, in every form.
- **13.9 Local cards** [x] (LEARNINGS §72; §4.5): in a territory the ATLAS Duel deals your hand from her cards of the
  land's hexagram (`FetAtlas.local`, Entropy mod 64: 9–174 cards); the ATLAS plays all 5,790; unread = the whole ATLAS.
- **13.10 Arrival at the Core, and the party** [x] (LEARNINGS §76; spine §3.2): a border crossing lands on the ring
  road facing the Core; up to three signed-in players arriving in a QING within 90 s (or by an accepted "Join me") share
  a party formed by the game server (`NetParty`, SERVER.md §8f), shown in the dock, the room's chat and on name tags.
- **13.11 Practice journeys** [x] (LEARNINGS §77; spine §6): the same road for free: arriving stamps each stop (the head
  block on landing), the trail events from those hashes, the house's hand of six cards; nothing signed, posted or counted.
- **13.12 The first hour** [x] (LEARNINGS §78; spine §4): until your first Su (or an hour, or "Show everything") F3, F6,
  F9, F10, the radar's whole-moon mode and the Field's colour modes stay hidden and say when they come.
- **13.13 The later moves as levels** [x] (LEARNINGS §80; 12.6's five): twelve levels past the beginning. A room line,
  Fuel and a fair round are read per wallet from their logs (`MoveLog`: CHOA's 0-value Transfer to your YUE confirmed by
  the receipt's room LogEvent; Fornax and coded AFFECTION tickets from your wallet or LAU to a known QING). A Beat leaves
  no log, so it counts from a receipt read here or a tx the player gives (checked: from, to META, Beat, status 1); a
  first journey (in place of the border crossing, which nothing on chain records) from the journey book. Unread is "—".

### Phase 14 — WORLD and WAR prep, before launch (2026-12-07) **[M] now, [H] at launch**
The game is heading for D&D-style play: a party, a journey, and a siege at each QING. WORLD and WAR are not deployed
(deployer nonce 712), so everything here is built from her contract listing and stays PREVIEW until the chain proves
otherwise; at launch only the verified addresses and the confirmed call shape plug in (6.3). War in her contracts is
king of the hill on cells (WORLD.Code: your Charge, a roll below your LAU's Fomalhaute, against the cell's banked
Hypobar, within ±Yeo) and raids on the creator ladder (WAR.Faa: H2O, CO2, GWAT keeps). No hit points, no destroying, no
taking tokens: cells only grow (LEARNINGS §81).
- **14.1 The rules** [x] (LEARNINGS §81): `WorldRules` (Code step by step, the ledger, Tail, the reach square, the roll's
  kind and share) and `WarRules` (Faa, GWAT's checks, name and symbol), pure, from her listing; the open points named.
- **14.2 The war table** [x] (LEARNINGS §81): the World plinth's "Open the war table": your sheet (reach, roll, ceiling,
  stake, loot, renown, wheels) simulated from your wallet, the 9 × 9 board with your reach, the roll at a picked cell
  against an empty cell or a cell a player here took first (a what-if), the raid and your keep's name. PREVIEW, nothing sent.
- **14.3 The cell reader** [x] (LEARNINGS §81): `WorldCells`: Bun ×81, Buzz ×9, Tail ×32 in one Multicall3 call once World
  watch verifies a wired WORLD; takes from the site's /api/world-claims confirmed by their receipts' VITUS mint; the war
  table goes LIVE with it. Tested by its pure parts; nothing runs before launch.
- **14.4 The launch-day smoke** [x] (LEARNINGS §81): `LaunchSmoke` + `tools/world_launch_smoke.gd` (read-only): the
  argument order from an OutOfRange revert, the ledger after one Code, Faa's mark, Code at roll 0 (a state override);
  answers into `WorldRules.LAUNCH` by hand. `--check-override` confirmed the override and the one-call sequence today.
- **14.5 War-ready and the muster** [x] (LEARNINGS §81): the level "Ready for WORLD" (`WarReady.probe`: Su + Beat from
  your wallet at your top 3 QINGs by Hypobar, one Multicall3 call; ready = Beat passes and the roll ≥ 1, i.e.
  `WorldRules.code` takes an empty centre cell; a state, so it can go back to "not yet"), the launch alert (Alerts kind
  "world", once per WORLD address on this computer), the muster (`NetParty.C_PARTY_MARK` 63, feature "muster": one mark
  per party on the 9 × 9 board, a pennant + line on the war table, a free room line; coordination only, never a claim).
- **14.6 The board in the world** [x] (LEARNINGS §81): `WorldLattice` stands a lit rod per cell WORLD holds a value for
  (WorldCells read with no YUE: territory state only; height log-scaled from Bun; a gold ring at a receipt-confirmed take)
  and GWAT bone keeps round the lattice (registry QINGs with GWAT() true and this QING's keep name, OPEN); nothing before
  launch. The siege (`Siege` + `SiegePanel`, "Siege…" on the war table): the party in arrival order takes at its mark,
  then raids; turns' tx hashes pass over the game server (`NetParty.C_PARTY_TURN` 64, feature "siege") and count only
  when this machine reads the tx and receipt (from the member, to WORLD at the mark / WAR at this QING, status 1).
- **14.7 Either launch path** [x] (2026-12-12, LEARNINGS §167; from entropy-ai-pulse's WORLD launch kit, branch
  claude/world-launch-kit): Maria has said she won't launch WORLD, and her published WORLD/WAR revert on deploy. WORLD may
  come as hers from the deployer (the CREATE table already holds the kit's addresses for nonces 712–714) or as the kit's own
  copy, Entropy World, from any wallet: pinned in `assets/data/world_launch.json` and believed only as the reviewed build
  (runtime keccak256) wired to the live system, labelled "not Maria's" wherever it shows. `WorldFlavour` decides who a
  take's VITUS / a raid's H2O is minted to (wallet, and the YUE for Maria's) and whose land credit `Buzz` reads (YUE or
  wallet); ladder positions count from 1 (the game read from 0). The launch-day smoke reads the flavour too.

### Phase 15 — the town comes alive between visits (2026-12-08; from docs/IDEAS_2026-11-29.md) **[M]**
WORLD is still not deployed (nonce 712), so this phase does not wait on it. It takes the ideas list's open items (§§2–8,
7b, 7c) that fit the spine (a town of rooms, journeys, your bars as your deck) and keeps the truth contract: what moves
is a real number or plainly scenery, nothing is promised that the chain has not decided. In order of what brings
players back; each WP is one session unless marked L.

**Left out on purpose:** ideas §8 #34 ("this week's big storm") and the forward half of §4 #21 (the next three windows'
weather): a window's weather comes from its first block's hash, which does not exist until that block is mined
(LEARNINGS §31). Already built, ticked in the ideas list here: §2 #10 (the neighbours' weather, `BorderRing.weather_from`).

- **15.1 Alerts you can act on** [x] (ideas §6 #29; LEARNINGS §82). Invites already carry Accept/Decline/Cancel; give every other note
  under the bell its one button: a mention → open the room's history at that line (`ChatFeedPanel.open_history_at`),
  an arrival in your QING → warp there (already there: say hello), a lost crown → "Win it back" (What's worth doing:
  the Su to pass), the WORLD launch → the war table (here, else your top QING). Pure `NoteAction.of(note, ctx)` →
  {label, go, tip, disabled} (tested); the panel and `AlertOverlay` toasts both use it.
- **15.2 Call a meeting** [x] (ideas §4 #21, the half that is honest; LEARNINGS §83). A member posts a room line
  `📅 meet <block> <words>`: a time named as a future block, the only clock everyone shares (`/meet in 30 …` in the chat
  bar writes it). `Meeting` (pure: parse, the verb, "≈" estimates at 10 s a block, upcoming / soon (60 blocks) / now
  (±30) / past) over the lines Alerts reads (a week's look back over your rooms, then the tail and the room you are in);
  shown on the front door (`MeetingCard`), the tracker's top line, an alert at ~10 min (Alerts kind "meeting"), and a
  beacon on the plaza while it is "now" (`MeetingBeacon`). Posting is an ordinary room line; nothing else is signed.
- **15.3 Leave a mark** [x] (ideas §4 #18; LEARNINGS §84). On arrival where none of the room's read lines are yours, a
  ticker invites your line (once a QING a session; an invitation, never a claim); beyond 60 m the compass's CORE label
  says "T post" (the bar works from anywhere). The Core's etched wall marks every line with its speaker's moiety here
  (■/◆ by this QING's bars, the speaker found by Aura = wallet mod Motzkin, or a site line's wallet, against the board):
  territory state, the same for every viewer (the plan's "your own lines" would have depended on the viewer).
- **15.4 Rooms that react** [x] (ideas §2 #11). In the hall: a new on-chain line ripples the wall board from the speaker's
  seat and the `SpeakerEchoes` turn to them, and her plate in the floor pulses once. Done as written, except the Beat:
  a Beat leaves no log (LEARNINGS §80) and is confirmed in the territory, not the hall, so the hall cannot see one; the
  plate answers the line instead. Events already read; no new reads (`RoomReact`, `hall_board.gdshader`,
  `SpeakerEchoes.turn_to`). Shot `--scene=res://scenes/places/qing_hall.tscn --hall-react[=frames]`.
- **15.5 Spectators at the tables** [x] (ideas §4 #20). Pool and Twenty-One get watchers and a "next" line held by the
  game server (`NetWatch`, feature "watch", C 65 / S 123; SERVER.md §8g): Use at a table with a live game over the
  server that you don't play → "watch #id · A vs B", and you sit in the table's own seat in watch mode, the server
  sending you the record and every move, replayed by the same `NetMatch` (a bot's digest matched the players'). In
  watch mode Space joins or leaves the line; when the game ends the first in line (not one of its players) is offered
  the seat: a note whose one button sends an ordinary invite to the winner (either player after a push). Done as
  written, except the watch seats: the watcher sits in the table's own seat (first person, behind the struck ball),
  not on new stools round it. Nothing on chain; wagers unchanged. Shot `--watch-table=pool[:seated]` with a server.
- **15.6 Towers you can read** [x] (ideas §3 #16). Etched in each tower's glass, one floor above the podium on the face
  toward the Core: the floor count (`BarColumns.floors_for`) and the block of that wallet's latest Su here (`TowerEtch`);
  the lobby directory adds "LAST SU HERE #N" or "NO SU HERE SINCE #N". Done as written, with two changes. The numerals are
  seven-segment strokes drawn by `tower.gdshader` from a 20-code uniform array (no atlas, no texture at all). And the Su
  block can't come from the streak's logs: those are only yours, and a Su's three Transfer logs never name the QING
  (checked on chain). So it is one `eth_getLogs` over every tower's YUE plus ≤ 3 cached transaction reads a tower, whose
  calldata `CHEON.Su(address)` names the QING (~1.3 s for 11 towers). Unknown → nothing about Su. Check
  `tools/live_tower_etch.gd`; shot `--view=tower_etch[:rank]`.
- **15.7 Tracks in the dust** [x] (ideas §2 #7, the unfinished half; done 2026-12-08, LEARNINGS §88: `DustTracks`, one
  MultiMesh ring buffer of 768 stamps rather than a terrain decal pass). After a dust storm, while `dust_settled` lies on
  the ground, footprints and vehicle tracks print into it (a ring buffer of stamps per player, local and remote from
  the server's positions; a decal pass on the terrain) and fade with the window. Scenery, not a record: gone at the
  next window and never saved. Shot `--weather=dust:0.9 --view=tracks`.
- **15.8 A season's best round** [x] (ideas §7c next; done 2026-12-08, LEARNINGS §89: `SeasonBoard`; the crowd on
  the roof is not built). Galactic Golf and the midway keep a per-season board (Season's
  100,000-block windows): the best replay-checked `🎪` line per wallet in the window (`FairBoard` already verifies the
  receipt and the replay), shown at the tee and on the identity card; past seasons' winners get a pennant on their
  tower. Served to the site through the pulse node's `C_LB_TOP` (SERVER.md §5b). A crowd on the roof when the server's
  place events say players are up there.
- **15.9 Light you can feel** [x] (ideas §3 #13, #14; done 2026-12-08, LEARNINGS §90: no parallax, the ridges are
  geometry; the sun stays a point at 96 AU with the camera's streak through it). High and Ultra only, inside the perf budgets (`tools/perf.gd
  --quality=3`): a detail normal map on the regolith (the Poly Haven moon set) blended by slope and faded by distance,
  and the sun as a hard disc with one screen-space streak on Forward+ (none on Compatibility). Judged at 1280×720 and
  in the habitats' night colours.
- **15.10 One-handed play** [x] (ideas §5 #25; done 2026-12-08, LEARNINGS §91: `RadialMenu`). Right-click (or a held pad button) opens a radial: Use, the Field, the
  Guide, the levels, the menu, and this place's `RoomVerbs`. Every slot is an existing action (`ControlsHelp.ACTIONS`),
  so remapping and hints follow. Shot `--radial`.
- **15.11 Listen with the DJ** [x] (ideas §4 #19; done 2026-12-08, LEARNINGS §92, SERVER.md §8h: `DjBook`, C_DJ 61 / S_DJ 121, `/dj`). In the rave arcade and the pub, the player the server marks as DJ
  shares a direct audio link and a start stamp (`NetJukebox`, a new code); everyone who opted in hears it in sync
  (drift corrected against the server clock). Still only direct links, still opt-in (Settings › Music), never streamed
  through the server.
- **15.12 A gift for a friend** [x] (ideas §7b next; done 2026-12-08, LEARNINGS §93, SECURITY_AUDIT.md "Gifts": `Gift`, `VenueActions.open_gift`; the party-member payee was dropped in the review: it is the server's word). "Pay someone's cover" cannot be done (Join is keyed to the caller's
  LAU), so this is a gift: an exact AFFECTION or Fornax amount to another player's LAU, the payee taken from the chain's
  board (a tower, a party member's server-verified wallet), never from chat text; simulate → sign → receipt → re-read,
  then a free room line "🎁". Security review against `docs/SECURITY_AUDIT.md` before it ships. **L** with the review.

### Phase 16 — finish the loops (2026-12-08; the ideas list's last open items) **[M]**
Phase 15 opened the town between visits; this closes the loops it and Phase 13 left half done. Same rules: every write
simulate → sign → receipt → re-read, never a payee from text, unread is "—", weather only from blocks already mined.

- **16.1 Fix your wagon** [x] (done 2026-12-08, LEARNINGS §94: `WagonShop`, `WagonShopPanel`; ideas §7b "the four holdings for Beat bought on PulseX from one panel"). The Heart's wagon
  says which wheels are off; one panel (`WagonShop` pure + `WagonShopPanel`) turns each off or cracked wheel into exact
  steps: buy the shortfall on PulseX with PLS (exact-in, `amountOutMin` = the shortfall itself, so the swap reverts
  rather than leave the wheel short; the PLS from the reserves at one block plus headroom), then put it on your LAU
  for Fomalhaute and Fornax (`HoldingsMoves` wallet → LAU, Transfer log checked). Tethys and qZů stay in the wallet
  (qZů on the LAU shrinks Yeo). Each step is its own transaction; no approvals (buying with PLS needs none). After each,
  `Session.refresh()` and the wheels re-read; the wagon rolls only on the readiness probe's word.
- **16.2 A gift to you** [x] (after 15.12; done 2026-12-08, LEARNINGS §95). A proven gift to your LAU raises an alert (kind "gift": toast, note under the
  bell, its button opens "Where to keep it"), and "While you were away" lists gifts to your LAU from AFFECTION and
  Fornax Transfer logs since your baseline (from, amount, block; the giver named by the chain). Only a person's wallet
  gives: a contract's transfer (a distributor paying many LAUs in one transaction, found live) is a fact, not a gift.
- **16.3 The week's weather, so far** [x] (ideas §8 #34, in the form the chain allows; done 2026-12-08, LEARNINGS §96,
  SERVER.md §8i: `WeatherLog` on the server, `WeatherWeek` pure, the front door's "THE WEEK SO FAR", the site's download
  page; the record among equals is the latest, with a count of ties). Not "this week's big storm" (the
  future windows' hashes do not exist yet): the game server logs each 180-block window's first block hash as it is
  mined and keeps 7 days; `C_INFO` adds the week so far (the strongest storm, shower, flare, frost and eclipse, each
  with its QING and deciding block); the site's pulse node serves it on `/api/game-live` (entropy-ai-pulse `pulse-node/`).
- **16.4 Golf's second lane** [x] (ideas §7c next; LEARNINGS §97). A lane that plays the other way off the same roof (the drop behind
  you), its own holes from its own ticket (the user's call, 2026-12-08: `TicketCode.GOLF_DARK` 13, game "dark", its own room
  and season boards), and a crowd on the roof drawn only when the server's place events say players are up there
  (`C_PLACE` "roof", feature "place_roof"; scenery, never a chain fact). Done: THE DARK SIDE (`GolfSim` lane `DARK`) in the
  roof's back-right corner, turned 40°; `RoofCrowd`; the roof's prompts picked by `ArcadeRoof.pick_focus`; the replay fix
  for a putt that stops within a step. Shots `--golf=… --golf-lane=2`, `--view=roof_top --roof-crowd=N`.

### Phase 17 — her forms, played (2026-12-08; docs/DESIGN_HER_FORMS_2026-12-08.md) **[L]**
The owner asked whether the game meets Maria's goals. The scorecard says the spine is in (Phase 13), but three of her
own forms are only cabinets or link-outs: the typed-verb world with items, the bear tournament, cards between people.
Each WP below takes one of them from a cabinet to a way to play. Same rules: pure rules with tests first, no
chain-shaped invention, every write simulate → sign → receipt → re-read, never a payee from text, third parties'
mechanisms and never their names.

- **17.1 Your pack** [x] (LEARNINGS §98). Her "inventory items … transformed in-game via interactive prompts (> TAKE RECEPTACLE)".
  - `Pack` (pure) lists what you hold. From `PlayerState`, the chain items: each token on your wallet, LAU and YUE, with
    where it lies and its block, "—" unread. Then your finds from play, labelled "this computer".
  - `PackParser` (pure) reads typed lines in the chat bar, with or without "/": `i`, `x <item>`,
    `put <n|all> <item> in lau`, `take <n|all> <item> from lau`, `drop <n|all> <item> in yue`.
  - A transform never signs from text. It opens `HoldingsPanel` preset to the token, the direction and the exact amount.
    That panel checks, then signs, then verifies the Transfer log, then re-reads. The YUE stays one-way: asked twice.
  - A pack panel (`PackPanel`, a key in FirstHour.HIDDEN) shows the items.
  - Built: `Pack`, `PackParser`, `PackPanel` (`pack`, F11), `ChatFeed.run_pack`; a line that starts with ">" (her prompt
    sign) is a verb like "/", never posted. Verbs: `i`, `x`, `put`, `take`, `drop` (the YUE). `HoldingsPanel.preset(key,
    dir, amount, note)` says what was read from the words, and warns when the amount is more than the source holds.
- **17.2 Rooms you can search** [x]. Her MUD rooms and her discovery (docs/RESEARCH_VIDEOS_2026-12-08.md §1, §3:
  her Vol 2 design, backed by four videos).
  - `look`, `exits` and `who` are answered from real state (the room's players per the server, its board, its bars, its
    weather), each with its source.
  - Objects in every place carry her verb mask (a subset of her 14 verbs: open, close, give, pick up, look at, talk to,
    use, push, pull, walk to, turn on, turn off, fix, read) and an EDO-22 note that sounds on hover. Two ways to play:
    point (look, then a verb chip) or type (`> open the cabinet`, the pack's parser grown).
  - What you haven't examined is faintly lit, and a party is drawn to what none of it has found. Her 12-item collection
    per town goes into the pack ("this computer").
  - Your bear is the voice (her Teddy Bear Is Mind): it says only what a read backs, with the source; a sentence with no
    fact behind it is dropped before it shows.
  - A verb that would change the chain opens that move's checked panel. A verb never pays, mints or claims by itself.
  - Landed 2026-12-08 (LEARNINGS §99): the town's fourteen objects (`TownObjects`, at its own anchors), her verbs typed
    (`HerVerbs`) or on the ring, the hover note, the motes, her twelve cels a town (`TownFinds`, four of them behind
    "use cel k on …"), look/exits/who everywhere (`RoomFacts`), the bear (`BearVoice`). Not yet: objects inside the
    places (the hall, the Void, the arcade, the pub, the post office answer look/exits/who only), and the party's pull
    (it needs each member's finds over the game server; today only your own finds dim the motes).
- **17.3 Her tournament** [x]. Her bear arena:
  - Up to eight bears enter a bracket: players present, or her five Court bears as the house.
  - Rounds are settled by bar cards (the Bars Duel rule), with ties broken by the block hash.
  - The bracket is posted as room lines and anyone can replay it. The arena is a room of the town.
  - Landed 2026-12-08 (LEARNINGS §104): `BearTournament` (the bracket), `TournamentRead` (the bears here at one block, the
    hash, the replay), `ArenaFront` at (−32, 0) and `arena_place.gd` (the ring, the bracket wall, the arena log, the posted
    brackets replayed), `TournamentPanel` at the stage desk; the `🧸 bears v1` room line. Not yet: the arena as a town
    object, and brackets across QINGs.
- **17.4 Cards across the table** [x]. A Bars Duel between two players over the game server (`NetMatch`, honour-bound
  like pool). A deck can also be posted as one room line, her "any {json}" card, and anyone can check it against
  `YUE.Bar` at its block.
  - Landed 2026-12-08 (LEARNINGS §105): `BarsMatch` (the rules), `BarsRead` (both decks at the deal block), NetMatch kind
    "bars" (pick = a hash-anchored move), `BarsTable` + `BarCardFace` (the table), `DeckLine` (the `🃏 deck {json}` line and
    its check). Not yet: spectators, a 3D table.
- **17.5 The console** [x]. Her platform as one library: every game in the town in one menu, with where it lives and
  what it costs. Starting a game walks you there. The front door gets a "Games" door.
  - Landed 2026-12-09 (LEARNINGS §106): `GameLibrary` (59 rows in eight shelves, here/elsewhere by the QING's build, routes,
    the pending Go, the room detour), `ConsolePanel` + `ConsoleCart` (the library as cartridges in slots), `ConsoleGo` (walk,
    door, out first, warp first); the Esc menu's "Games", `/games`, the front door's GAMES door. Not yet: Go across QINGs from
    a territory, the console as a cabinet.
- **17.6 Your printed plate** [x]. Her 2 Dec idea, kept to a keepsake: your LAU's specimen card as a high-resolution PNG
  to print. It is unique because your QFNs are. It is never money and carries no key and no claim; it is labelled with
  its block.
  - Landed 2026-12-09 (LEARNINGS §107): `PlateRead` (the pair + Username at one block), `PrintedPlate` (the read as one
    canonical text, its SHA-256 seal, her colophon, parse/differ), `PlatePage` (one A4 page at 300 dpi: her plate, your
    name drawn, her eight checks, every value read, the colophon), `PlatePrint` (drawn off-screen, saved with its .txt),
    `PlatePanel` (identity card "Print my plate…", `/plate`); `tools/print_plate.gd` prints, and re-checks a plate at its
    block. Not yet: a machine-readable mark.
- **17.8 Your name, drawn** [x]. Her Organic QFN blueprint (docs/DESIGN_HER_FORMS §4): your LAU's Username, read from
  the chain, drawn as her S# turtle plate. The strokes become a METAFONT-style path (her 6 transform parameters, shear 0,
  `tension 22/10`), and a Frenet–Serret turtle walks it in 3D in exactly 2,352 vertices (6 stalks × 392). It is stored
  as κ/τ plus the first frame and redrawn from them losslessly (a round-trip test). It goes on the identity card and the
  printed plate, and her turtle walks it. An unread name draws nothing. Its look: her Rhabdology relief (single closed
  contours, sapphire/obsidian/gold).
  Landed (LEARNINGS §100): `MfPath`, `TurtleFont`, `NameTurtle`, `NameTurtleTile` on the identity card. Not yet: the
  printed plate (it is 17.6's).
- **17.9 Her combined case at the Bog** [x]. Her GASP IV loop at the Bog's Sun station. You set a time event (the
  STOCK period) and a state event (the SPRAY threshold, KROSS bisection), run the real `Gasp4` on her Cedar Bog model,
  read the performance measures and her GPLOT trace with event counts, and revise. Hers, labelled hers; no chain.
  Landed (LEARNINGS §101): `BogCase` (the real `Gasp4`, her events, her measures), `BogConsole` + `BogCasePanel` at
  the Sun station. The assessment's aim is ours.
- **17.10 The Post Office's windows** [x]. Her M/G/1 → M/G/3. JOE's window queues your room lines; a `ChatOutbox` batch
  (several lines, one Multicall3 transaction) opens two more windows. Each letter shows its measured wait, from signing
  to receipt; the hall shows the mean. The receipts are the chain's; the moment you signed is this computer's.
  Landed (LEARNINGS §102): `PostWindows` (pure: open windows from the chain's lines, each letter's wait, the means, the
  board) + the Ledger's `signed_ms`/`block_time`/`tag`; LedgerPlace's side windows (shutters, lamps, clerks), the board
  over the counter, waits on the plaques and the spool. Measured here, the board says when three windows were not faster.
- 17.6 also takes her videos' proof artifact: the finishes come only from chain state, and it ends in her colophon
  (block, checks passed of 8, a seal: ours, the SHA-256 of the exact read values and their block, recomputable by
  anyone). It prints as one page. 17.5 shows the library as cartridges in slots (her Biomimetic video).
- **17.7 WORLD cells** [ ]. At launch: Phase 14 is ready. Her "gravity is when you post on a gwat … which soeng you use"
  goes on the watch list (LEARNINGS §25).

### Phase 18 — the "Not yet"s (2026-12-09) **[M]**

What Phases 15–17 left undone, each recorded as "Not yet" in its LEARNINGS section, ranked by what it gives a player.
The same rules: nothing invented, unread is "—", ours labelled ours.

- **18.1 The console goes anywhere** [x]. A game that doesn't stand in this QING said "Not in this QING". Now the
  console names a QING that stands it (your own QINGs first, biggest bar first, then the most developed measured
  QINGs), and Go warps there and walks you to it. The fair's stalls differ from QING to QING: their order is now a pure
  function of the QING (`Funfair.stall_kinds`/`stalls_for`), so the console knows them without building the fair. And
  the console stands in the arcade as a lectern (`ConsoleKiosk`): Use opens it.
  Landed 2026-12-09 (LEARNINGS §108).
- **18.2 Watching a bars game** [x]. `NetWatch` seats are pool and Twenty-One. A Bars Duel across the table is a
  NetMatch too: spectators see both cards as each block draws them, and queue for the table.
  Landed 2026-12-09 (LEARNINGS §109): Use at the card table watches a live Bars Duel when no Twenty-One is on; its
  table opens as a spectator's (`BarsTable`: "BARS DUEL · WATCHING", N watching, the line, "Wait for the table").
- **18.3 The arena in the town** [x]. A town object for the arena (`TownObjects`: her verbs at its door), and the
  players' bears drawn from their own LAU's curve before the tournament's read lands, when `TardigradeBook` has them.
  Landed 2026-12-09 (LEARNINGS §110): "the arena's door" (look at, read = the last tournament posted here, open = in);
  it hides no cel (`TownFinds.FIND_OBJECTS` keeps every town's 12 where they were); the arena asks `TardigradeBook` for
  everyone present on arrival and every 8 s, so a drawn bear wears its own curve from the start.
- **18.4 Objects inside the places** [x]. `TownObjects` stand out in the territory only. The hall, the Void, the
  arcade, the pub and the post office get theirs, with her verb masks and notes, and `/look` in a place lists them.
  Landed 2026-12-09 (LEARNINGS §111): `PlaceObjects` (19 things in five places, each a verb mask + EDO-22 step: fact /
  act / door) and `PlaceSearch` (motes on what you haven't looked at, the focus's note, a line under the prompt, the
  ring's verbs, typed `> read the tally`); a verb that sits you down walks you up first and does what Use does there;
  Use looks only where the place offers nothing else; `/look` says "Here: …"; no cels indoors.
- **18.5 A mark the printed plate can be scanned by** [x]. A QR code of the plate's canonical text on the page (her
  idea; the printed values already let anyone check it by hand). Encoded here, checked by decoding it back.
  Landed 2026-12-09 (LEARNINGS §112): `QrCode` (ours: byte mode, versions 1–10, L/M/Q/H, the standard's masks and
  penalty; matches node's `qrcode` module for module on 10 goldens; `decode` checks every block's Reed-Solomon) carries
  `PrintedPlate.mark_text` (format, chain, block, LAU, seal: the whole read would need a mark too dense to print), drawn
  beside the plate at 7 px a module (v9-M, 3.6 cm); the page is kept only if its own pixels read back to that text.
  An A4 page from block 28,260,396 scans with jsQR at full, half and a third of its size.
- **18.6 The party's pull** [x]. A party is drawn to what none of its members has found: the members' finds go over
  the server (counts and object ids only), and the motes the party hasn't found glow brighter.
  Landed 2026-12-09 (LEARNINGS §113, SERVER.md §8f): `C_PARTY_FINDS` (81, feature "pull") carries the TownObjects ids a
  member has looked at here and a count of cels; the server keeps them per member while in the party; `NetParty.pull`
  gives what none has looked at, lit gold (`search_mote.gdshader`, custom a) once another member has said; `/look` says
  "Your party: N things here none of you has looked at" and what each member has seen.

### Phase 19 — her narration, heard (proposed 2026-12-09; docs/RESEARCH_WHISPER_2026-12-09.md) **[L]**

The owner's Whisper translations of 16 of her explainers give the first narration of the three videos we had as slides
only. Nothing built is contradicted. One link is new.

- **19.1 The hexagram grows** [x] (landed 2026-12-09, LEARNINGS §116: `HexagramLines` with her six stage names, the
  Heart's split rings, the card's `HexagramGlyph` row; shot `--view=heart`). Her Taiji narration (1:59): "the six [lines] in the Taiji's 64 hexagrams correspond
  exactly to the six stages of the system's biological expansion". The game has six tiers and every territory's YI
  hexagram (Entropy mod 64).
  - Pure `HexagramLines`: the six lines from her two trigrams (lower = lines 1–3, upper = 4–6); in her Fu Xi order,
    bit 2 of a trigram's index is its bottom line and a set bit is broken (ours, stated). Tier + 1 lines are lit.
    Unread is "—".
  - The Heart's rings (already tier + 1) close for a solid line and split for a broken one.
  - The territory card shows the six bars with both sources and blocks.
  - The joining is hers; the drawing is ours.
- Touch, optional: Scheuchzer's "Perkins" line ends on her restore ("… as if you never chose it", Taiji 5:31).

### Phase 20 — what her files still hold (proposed 2026-12-09; docs/DESIGN_GAPS_2026-12-09.md) **[L]**

Seven readers went through her notebook, TSVOS books, QFN books, Auncient files, videos and emails again, and the
deployed contracts' unused calls, for what the game lacks. Order: 20.1, 20.13, 20.2, 20.14, 20.15, 20.3, 20.4, 20.6,
20.5, 20.10, 20.7, 20.8, 20.9, 20.11, 20.16 (20.12 alongside); the design doc has the sources, hers vs ours, and the backlog.

- **20.1 Keys to your YUE** [x] (2026-12-09: `YueKeys`, `YueKeysRead`, `YueKeysView` under the holdings; the in-play You
  card scrolls; your own wallet's key has no Stop; LEARNINGS §117). `CHAN.OptedIn(yue, c)` (the YUE first: checked live) for every contract in your opt-in
  logs and in `Contracts`, at one block ("none may draw from it" or the list); CHAN's `NewSpenderContractOptIn` logs
  (nothing indexed: filter the data) for the history; **opt out only** (`OptIn(c, false)`: simulate → sign → receipt
  → re-read), never an Allow button. Moving a LAU to a new wallet stays on the site (irreversible). New selectors +
  goldens; SECURITY_AUDIT.md gets the rule.
- **20.2 The Wire** [x] (2026-12-09: `Wire`, `WireRead`; TALKING NOW, Explore, the offline radar; the backup node refuses
  it: "—"; LEARNINGS §119). One `eth_getLogs` for room lines with no address filter, chunked, kept only for emitters in
  the registry; the front door's "TALKING NOW"; Explore and the radar's DYSNOMIA mode when no server answers. "—" on a
  failed read, never "quiet".
- **20.3 Her instruments, voiced** [x] (LEARNINGS §122). Her Doncamatic grid (TSVOS Vol. 4:197–204) on the eight Srung-ma, a step per
  pad, sounding only when the pad is lit; her four tube voices (TUP/TUN/DUG/DUS, her Organon); the Beat's kettle drum
  and a cymbal on her Bessel roots, tuned to the land's detent; her Plein Jeu at the Heart on a confirmed Beat.
- **20.4 Your bear wakes** [x] (LEARNINGS §123). The paw traces its YI Lissajous on arrival with three EDO-22 notes, the motes flash
  nearest first; an 8° tilt toward the nearest unread thing; other bears' figures on "arrive"; a pat emote. Unread
  registers: one plain tone.
- **20.5 Seven Colours, v2** [x] (LEARNINGS §125). ASK ALLEY ABOUT (her conversation states; topics = objects + read facts with blocks);
  the Pitchfork sorting your BarDeck; SAVE/RESTORE with a SHA-256 seal. The site's `lib/seven-colours.js` first, then
  the port and its golden.
- **20.6 The descent and the machine's numbers** [x] (LEARNINGS §124). Eight landings under the Void's deck (VOID.Nu … SHIO.Rod, one
  `eth_call` each, the block pinned); her reactions library's six fixed numbers as a plate; strike your Rod/Cone with
  `SHA.React` as a call only (never sent).
- **20.7 Seek** [x] (LEARNINGS §127). `> seek <word>` over the room's history (Praxis · Poiesis · Odoiporikon, her 40 = 8 × 5 landings);
  quote a found line (full write path) or keep it; a word book on this computer.
- **20.8 Life by your contracts** [x] (LEARNINGS §128). First her instar ladder on the wagon (wheels moult the insect, ×1.26; chrysalis
  on `RING.Eta()`, imago on a proven Beat); then her brood (plates 28–35, a companion per contract, stage from a real
  read, GWAT dark); her mineral cabinet's drawers.
- **20.9 The ATLAS's own suits** [x] (LEARNINGS §129). Extract her identifier grammar's duality, verb, guardian and half into
  `fet_atlas.json`; suits = her engines, verbs as card actions, Zorse/Turtle decks.
- **20.10 The town's post and the till** [x] (2026-12-09: `PostBoxes`, `PostWall`, `PostBoxPanel`, `Till`, `TillRead`, the
  Venue's "The till…"; LEARNINGS §126). Her 704 boxes, yours glowing for what the away card and alerts hold;
  the QING's Withdrawal logs on the town board; Withdraw in the Venue panel only when a simulate passes.
- **20.11 Three of you, one errand** [x] (2026-12-09: `Errand`, `C_PARTY_ERRAND` 82, `CelDrop`, `CelMarks`, the tracker's
  line, `/errand`, the book's Errands page; LEARNINGS §130). Three roles for a party of three (key · lock · timed route),
  undo isolated, op names over the server; `> put cel 3 here`.
- **20.12 Small truths** [x] (2026-12-09: `QfnAnatomy.FOILS`/`PADS`, `OrganismSignature`, `HexagramInlay`, the Heart's
  planetary ring, `Edo22.SHRUTI`; LEARNINGS §132). The red foils' morphology lines and home banks (correcting `QfnAnatomy`'s header);
  `OrganismSignature` her count or biology, said which; this land's hexagram ball lit; a Capital's planetary ring;
  the shruti names; her Velella pad names.
- **20.13 Your LAU's QING** [x] (2026-12-09: `LauQing`, `LauQingRead`, a section in Basilica & DO… and the card's
  QING line; LEARNINGS §118). `MAP.New(lau)` as a call reverts `QingAlreadyExists(token, qing)` when one exists: the
  identity card's line names it (block); without one, "Found it" (simulate → sign → receipt → `NewQing` → registry →
  re-read). Then `DO.Take` and the founder's venue panel open.
- **20.14 Your journal** [x] (2026-12-09: `Journal`, `JournalRead`, `JournalPanel`, `/journal`, the card's line;
  LEARNINGS §120). Your SHIO's own `LogEvent` lines from the LAU's birth block (`LauFinder`), each with block
  and tx, on the identity card and `> journal`; "write a line" = `SHIO.Log(Soul, Aura, line)` (public, said so).
- **20.15 Who spoke, what you hold, names you keep** [x] (2026-12-09: `SoulBook`, `PlayerState.SYSTEM` + `Pack.system`,
  `LauAlias`; LEARNINGS §121). `CHO.GetAddressBySoul` for room speakers (cached with its block, checked by the line's
  Aura); her system tokens in the pack at the same block; `LAU.Alias` kept on chain on request.
- **20.16 Her acronym game** [x] (2026-12-09: `Nym`, `NymRead`, `NymPanel`, `/nym`, the console's row; LEARNINGS §131).
  libStrings `RandomAcronym` read at a named block (never sent; MaxLength 7 deals her 2–6), `🔤 nym` room lines,
  `CheckAcronym` as every client's referee.

### Phase 21 — the town rises: a motive from the chain (proposed 2026-12-09; docs/DESIGN_SEASONS_2026-12-09.md) **[L]**

The owner: the game has no gameplay motive yet. Her files hold none (every Auncient file read: docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md),
but the chain gives one: a town's tier is its Hypobar total, a Su adds the town's Ω (27 of 943 towns have any), Su can share
one signature, and several towns are under 20 Su from rising. Her words: Hypobar = Motivation, Epibar = Skill. Every WP says
what it gives a player to aim for, win or lose. Order: 21.0, 21.1, 21.2, 21.3, 21.4, 21.5, 21.7, 21.6, 21.8, 21.9.

- **21.0 Her corrections** [x] (2026-12-09). The msr/rsm calls labelled ours (hers: `VOID.Enter`, "CHO:Join"); her files' disagreement on
  TUP/DUS's banks recorded (her litho plate: TUP west; her Doncamatic + Srung-ma list: TUP at #244, pins 1–2, north; kept).
- **21.1 The next rising** [x] (2026-12-09, LEARNINGS §133). `TownRise` (pure: tier, next threshold, gap, Ω, Su needed, fuel
  that would cut it, "no fuel"); read by `TerritoryState` (no second reader); the Heart's sign, the tracker's top line, the
  compass's "CORE ▲9". A goal in every town.
- **21.2 Stoke** [x] (2026-12-09, LEARNINGS §134). N `CHEON.Su(q)` in one Multicall3 transaction (allowFailure false, N ≤ 25, nothing else in it): simulate →
  sign → receipt (N YUE mints to the wallet) → re-read. A goal reachable in one move.
- **21.3 The rising** [x] (2026-12-09, LEARNINGS §135; a shipped snapshot of every town's risings is left for later). A tier crossed after your stoke rebuilds the town in front of you; risings recorded with block and
  raiser (yours from the receipt; others' by bisecting totals and the block's Su); the Core's plaque.
- **21.4 The season** [x] (2026-12-09, LEARNINGS §136). `SeasonRace`: every town's Motivation (Hypobar gained since the season's first block, both reads at
  their blocks), your share, the neighbours' line, the pennant on an ended season's winner; the Core's board, the front door.
- **21.5 Fuel the town** [x] (2026-12-09, LEARNINGS §137). Fuel offered from the rising sign and the stuck list, with what it buys in Su and the owner's
  right to withdraw on the same line.
- **21.6 Crowns up front** [x] (2026-12-09, LEARNINGS §139). Your crowns and the Su that threaten them on the HUD and your tower.
- **21.7 The first hour points at one goal** [x] (2026-12-09, LEARNINGS §138). After the beginning: "raise this town"; Explore picks a town close to rising.
- **21.8 Fold the exhibits** [x] (2026-12-09, LEARNINGS §140). Her plate's forms on the territory card fold behind one line (kept, never
  deleted); the card gains the SEASON row beside the rising and the crowns.
- **21.9 Her four orders on the card** [x] (2026-12-09, LEARNINGS §141). Guardian (LAU), Skill (Epibar), Motivation (Hypobar), Regimes (WORLD, not
  deployed; a Charge rolls below the Fomalhaute on your LAU).

### Phase 22 — one screen, one goal (2026-12-10) **[M]**

The owner: "We need to cleanup the menus and the controls making everything easier to use, to many menus makes it hard to see
where a clear goal or instruction is … also keep building in the files and gaming structure to the game". Nothing is taken
away: every panel and key stays, but each screen leads with one thing to do. LEARNINGS §142.

- **22.1 NOW** [x]. `NowLine` (pure) picks the one goal (a meeting, the party's errand, the town's rising, the first doable act,
  fuel, today's challenge). The tracker folds to that single NOW line. The territory card shows three rows (tier, season, you);
  the rest is behind "all the numbers". The HUD shows four keys (use, talk, map, menu), and the chat dock three lines.
- **22.2 One menu hub** [x]. Esc opens seven rows (Resume · Play · You ▸ · Map · Help ▸ · Settings · Leave ▸) with pages. The
  panels that had only a key are rows (KEYED: the same action, sent once the menu closes). The sub line leads with NOW.
- **22.3 Controls, basics first** [x]. `ControlsHelp.GROUPS` and `BASIC_WORDS`: the basics in plain words, then every key grouped.
- **22.4 The path** [x]. `PlayPath` (pure): the 24 levels as six chapters (Become someone, Your first Su, A regular, Raise a town,
  Hold a crown, First on Dysnomia). It is shown in the Levels panel (the current chapter open), on the front door's door and NEXT,
  and as the menu's PATH line.
- **22.5 One sign at a time** [x]. The ticker shows one line at a time on a glass backing. The rising sign and the pennant's words
  fade inside 22 m of the Core (the NOW line says it there). The front door's seven small buttons are now three: Settings, More ▾, Quit.

### Phase 23 — gameplay from her files (2026-12-10) **[M]**

The owner asked whether her files hold more gameplay. They hold a backlog (DESIGN_GAPS §3.8), none of it built until now.
Ranked by what each gives a player to aim for, win or lose (the motive-first rule):

- **23.1 A town's motto** [x] (LEARNINGS §143). Her mechanism, without her names: a standing word is replaced only by one
  that beats it on two measures at once, and the replaced one is kept with the blocks it stood between. The measures here
  are backers (Souls; one motto each, their latest 📜 line) and their Hypobar here, each counted at the block of the
  backer's own line. The lines are room lines (`📜 motto <words>`, `📜 aye <tx>`). It shows over the Room's door, in
  `/motto` (`MottoPanel`), and on the NOW line when yours is losing. *Gives:* your words over a town; people to rally;
  a reason to stoke before you back; something to lose.
- **23.2 Keeping lamps** [x] (her eight care registers; LEARNINGS §144): eight acts (Su, a room line, a Beat, fuel, a fair
  round, a journey stop, a motto line, a Specimen Book find), each lamp lit by the block of your last one and fading over
  days (lit, warm, fading, embers; cold = none read; "—" unread). No penalty. Last-act blocks come from logs (the YUE
  mints, room lines, Transfer logs); a Beat only from a receipt read here; the journey and the book from this computer.
  `KeepingLamps` (pure) + `KeepingRead` → `/lamps` (`KeepingPanel`), the identity card, the Esc menu's You page, and the
  NOW line for a lamp you lit that is fading. *Gives:* a reason to come back, and something to look after.
- **23.3 Ssang for two** [x] hot-seat (her Zorse 30 'a' vs Turtle 32 'd'; LEARNINGS §145): two at one keyboard, one key each;
  two legs over the same three throats, roles swapped; the pilot scores the water kept, the keeper a late but safe
  opening, a shut trap costs the keeper (`SsangMatch`, `ssang_two.gd`, the Ssang box). *Gives:* a game against a person.
- **23.4 Ssang over the game server** [x] (LEARNINGS §146): invite a player online; each at their own machine holds one key;
  lockstep with an 8-step input delay (`SsangLockstep`, keys over `NetSsang` C 83 / S 124), her physics snapped to a grid so
  two machines agree, a state number each second (drift = no result), both machines' `final` moves decide; no stake.
  `SsangNetPanel` at the arcade. *Gives:* the same game against a person who isn't in the room.
- **23.5 The Ssang ladder** [x] (LEARNINGS §147): each season's ratings for Ssang played online (Elo from 1,000, ranked
  after 3 matches, a pair's first 5 a season count), kept by the game server from matches both machines agreed on (or a
  concession); the season = the first block at or after the match opened, posted by both machines. `/ladder`, the overlay,
  the notification panel; a feed line for a new #1; the champion when the season ends; on the site (`/ssang#ladder`, the
  download page's strip, `/api/game-live?ladder=now`). *Gives:* a ladder to climb against people, and a title each season.
- **23.6 Watching Ssang** [x] (LEARNINGS §148): the server keeps a live match's keys and passes them to its watchers (a late
  watcher gets the keys so far first); the watcher's machine replays both players' keys from step 0 and checks its game against
  theirs. `/watch`, the ladder panel's PLAYING NOW HERE. *Gives:* matches to follow, and the ladder something to watch.
- **23.7 The rest, when sourced** [ ]: her Cedar Bog's 999 days, the six thinkers' toys, a dichotomous key in the
  Specimen Book, growl lessons, a breeding table as a keepsake. "A stop of the day from her 81" waits until its source
  is found again: the gaps doc names no file for it.

### Phase 24 — raising a town together (2026-12-11) **[M]**

Phase 21 gave every town a goal (the next rising) and a move (stoke). Measured 2026-12-11 (block 28,278,343): HoneyPot was
still 9 Su from a Town two days on, and every rising so far was one or two wallets' work. Phase 24 makes the goal shared:
whose Su is in a town's climb, and the credit for it.

- **24.1 The drive** [x] (LEARNINGS §149): since the block a town reached its current tier, each known player's Hypobar
  added there (read at both blocks: `TownDrive` pure + `TownDriveRead`). Under the Heart's rising sign ("3 raising it since
  block N"), on the Room's plaque under its risings (THE DRIVE TO A TOWN · %, each helper's share as room allows), on the ▲
  and NOW lines ("· you and 2 others", "· be the first"), in the rising's moment ("by A · with B and C"), and `/drive`.
  Measured: Zürich has 13 raising it toward a Capital, Noumenon 2, HoneyPot 1; ppFREEBIES, PP4000 and Gibson none.
  *Gives:* company in a town's climb, and credit for your Su even when another's crosses the line.

### Phase 25 — her tools, played (2026-12-11) **[M]**

The owner asked whether the town motive came from her files (it does not: ours, on the chain's facts) and said "Shift
towards hers". Phase 25 builds from her own tools and files, still saying what each gives a player.

- **25.1 Her Growl Teacher** [x] (LEARNINGS §150): her nine lessons, her sliders, her synth chain, her match and its 92 %
  pass, her accumulators and echolocution (`GrowlLessons`, `GrowlVoice`); at her Court and `/growl`. Ours: a pass kept on
  this computer and your bear growls it (`/growl <lesson>`). *Gives:* a skill to learn by ear, and a voice for your bear.
- **25.2 Her breeder** [x] (LEARNINGS §151): her `dna_breeder.html`: a text's first 32 bytes as its DNA, her LCG crossover
  and word crossover, her traits, her bear and her sigil, her dust battle (the child takes 85 % after the survivor) and her
  Life mode (`DnaBreeder`, `DnaArena`, `BreederPanel`); at her Court, `/breed` in any room, the console. Changed from the
  plan when her code was read: her parents are TEXTS (her rooms' descriptions), not bears, so ours are two real lines of
  the room you are in; her seed is a number fed to her LCG, so ours is the later line's block (the same two lines always
  breed the same). Ours: a child kept on this computer (`LitterBook`) or posted by you as "🧬 …". *Gives:* a child of two
  things people said, won in a fight you steer, to keep or to say.
- Later, each sourced: her Cedar Bog over 999 days (her eight keyframes, four stages), her Kircher ship (specimen 11).

### Phase 26 — the panel games become places (2026-12-11) **[L]**

The owner: "all these panel games like breeder, Ssang etc could be transformed to be in our 3d world and real games
people play in them". Today they open as 2-D cards over the world (HerGamePanel, the breeder, the growl desk, Ssang
online, the Bars Duel, Nym). Each becomes a thing standing in a town or a place: you walk up, the camera settles on it
(TableSeat's glide), you play it with your hands on its controls, others walking by see it run and can join or watch.
The rules stay the pure, tested classes they are (only the stage changes, as ArcadeWorld only reads a 2-D game's
state); the card stays only where nothing in 3-D stands yet. Ordered by how many players each brings together.

- **26.1 The Ssang rig** [x] (LEARNINGS §152): a full-size steam nozzle (9.6 × 4.4 m, SsangWorld's staging, no camera or sky of its own)
  standing outside the arcade in every town, with two stations: the pilot's and the keeper's. Idle, the demo plays it.
  Use: your live online match here is played on the rig (SsangNetPanel's lockstep and result, its card shrunk to a
  strip); someone else's live match here is watched on it; else practice alone or two at one keyboard. *Gives:* a
  match people see from the plaza, and a reason to stop and watch.
- **26.2 The dust arena** [x] (LEARNINGS §153, §154; alone and for two over the game server): the breeder's battle as a round floor in the Void: you walk on it and your body is the
  attractor; two players each steer their own colour (ours: the original has one attractor), over the game server in
  lockstep; the child's line rises on a pillar. *Gives:* a two-player game of positions anyone can learn in seconds.
- **26.3 The engine house, inside** [x] (LEARNINGS §155, §156; walk in and run it; two hands over the game server): the furnace, the valves and the gauges as things you work with Use; two hands
  (stoker and driver). **26.4 The MONIAC deck** [x] (LEARNINGS §157): the chambers as glass tanks with lit heads, the valves as wheels;
  alone, or two hands over the game server (income and return; two, not three: the puzzle has four valves).
- **26.5 The Court's dance floor** [x] (LEARNINGS §159): the lanes as lit tiles before the five bears, your avatar dances;
  alone, or two dancers over the game server, two lanes each (four would need four-player matches).
- **26.6 The bog's Sun station** [x] (LEARNINGS §160): the lake staged with its chips in a pond; STOCK and SPRAY as levers.
- **26.7 The growl stone** [x] (LEARNINGS §161): your bear growls aloud where it stands (the settings go over the server,
  everyone near hears it); a duet: two growls against one target. The stone stands in the Void (one room for every QING).
- **26.8 Nym on the plaza** [x] (LEARNINGS §162): the round's letters on a sign on the plaza (the Ssang rig's mirror); answers
  are room lines, the board beside it.
- **26.9 The Bars Duel seated** [x] (LEARNINGS §163) at the arcade's card table, as Twenty-One is (`BarsSeat`).

### Phase 27 — someone to play with, any time (proposed 2026-12-12) **[M]**

Measured 2026-12-12 06:03 UTC (the site's `/api/game-live`, the game server's own counts): 0 players online, 0 rooms, only
the site's bridge connected; four boards with one row each, the newest daily board 7 Dec. Phase 26 put eight games for two
in the world (pool, Twenty-One, the Bars Duel, Ssang, the dust arena, the engine house, the MONIAC deck, the dance floor) and
the growl duet. Every one starts with an invite to a wallet you already know, or the line for a table, which moves only when
a game running there ends (`NetWatch.offer`; two players waiting at a free table are never paired). With nobody else online
they are games for one; with two strangers online they still don't meet. Phase 27 finds a player a partner across time first
(another player's recorded half), then at the same time (an open seat), and gives pairs something to beat. All of it is ours
(the server's keeping, the ghosts, the records); the games under it are as before, several of them Maria's.

- **27.1 Ghost partners** [x] (2026-12-12, LEARNINGS §164: the engine house, the MONIAC deck, the dance floor; the dust
  arena left out: a duel whose parents are the Void board's lines and whose sides come from a block hash. Halves come from
  agreed runs for two (the server replays the keys it keeps for spectators, with each machine's new "variant" move) and
  from runs with a ghost; the server's replay decides; signed-in only. As planned below otherwise.) (first: it works with
  nobody online). The co-op games are deterministic sims stepped by both
  players' keys (`EngineNetRun`, `MoniacNetRun`, `DanceNetRun`; `DustNetRun` as a duel): a finished run's own half is a
  per-step key list (`SsangLockstep.bits`). It goes to the game server with the seed and the role, run-length coded; the
  server replays it against the house's demo hands in the other role (as `DailyReplay` replays a daily run) and keeps it
  only if it plays out (refused: longer than the game, a key outside the role). Use at the engine house, the MONIAC deck,
  the dance floor or the dust arena offers "play with a ghost": the server sends a kept half (the season's best, or a recent
  one), and your machine plays your role live against its keys from the same seed; the result names both ("with A's ghost").
  The keys don't go on chain: a run's keys rarely fit a 280-character room line. *Gives:* a partner at 3 a.m. with nobody
  online, and a reason to leave a good half behind, because someone will play with it. L.
- **27.2 Records for two, each season** [x] (2026-12-12, LEARNINGS §165: the three games played together, per engine /
  tempo; live and ghost tables; the season from the server's own head read; boards on the walls of the three places, the
  ghost choice, the feed. Not done: dust (a duel), growl duets, and the site, which can ask the same `C_LB_TOP` board.) (with 27.1): the server keeps each season's best agreed result per game for
  two, live pairs and ghost pairs apart (engine mJ, MONIAC seconds held, dance points, dust wins, growl duets): boards
  `pair:<game>:<season>` through `C_LB_TOP`, as the Ssang ladder's; names are the chain's for the server-verified wallets. At
  each place (the engine house's work board, the deck, the floor, the stone), a feed line for a new best pair, and on the
  site (`/api/game-live`). The server's word, said so; nothing awarded on chain. *Gives:* a target for two, and names on a
  wall. M.
- **27.3 The open seat** [x] (2026-12-12, LEARNINGS §166: the line at a free table pairs its first two with an ordinary
  invite, the joiner's game accepts it; who waits goes to everyone in the town; "ALONE OR FOR TWO?" at the engine house, the
  MONIAC deck and the dance floor with marks there; `/wait <game>` for every game for two, the arcade's prompts name who
  waits. Marks at the arcade's tables, the rig and the dust arena not done.): at any game for two, Use with no live game of yours → "wait here for a partner" (`NetWatch`'s
  line, which exists). The server pairs the first two waiting at one (room, game) with no live game there, through the
  normal invite (from the first to the second: accepting stays theirs). The waiting player shows at the place (a lit stool,
  plinth or lectern with their chain name, on every machine in the room) and can walk off; a note comes when someone joins
  the line. *Gives:* a game with a stranger without knowing their wallet. S–M.
- **27.4 Who is waiting, anywhere** [ ]: `S_INFO` adds open seats per QING and game (counts, no wallets) → the front door's
  WAITING NOW, Explore ("someone waits at the dust arena in …"), the compass mark on a waiting seat in this town, the
  radar's DYSNOMIA mode. *Gives:* a reason to go somewhere now. S.
- **27.5 Phase 26 at High, measured** [ ]: `tools/perf.gd --quality=3` in a town (the rig, the sign, the bog stage, the
  engine house) and in the Void (the dance floor, the stone, the deck, the dust arena); DetailCull ranges on the new props;
  the Bars cards' SubViewports drawn only on change; fix whatever breaks the budgets (docs/BUILDING.md). *Gives:* the new
  places without a cost in frame rate. S–M.
- **27.6 Maria's sourced leftovers, placed** [ ] (from 23.7 and Phase 25's "Later", each with its file): her Cedar Bog over
  999 days on the Sun station's pond (her eight keyframes, her four stages "Hint · Sprout · Synced · Complete", her pyramid;
  a season = her 999 days, labelled "her model, day N"; `auncient_gsap_cedar_bog_999d.pdf`); the three-question key in the
  Specimen Book (her dichotomous key, [000]…[111]); her six thinkers' toys on the plaza (a ball thrown on a carousel curves in
  your seat's frame; a cycloid bowl where every marble arrives together; `machine.html`). S–M each. *Gives:* things of hers
  to find and play with in the world.

Owner steps that decide whether any of Phases 26–27 reaches players: run the updated game server (Phase 26's online games
need its features `dust`, `engine2`, `moniac2`, `dance2` and `growl`; which version the public one runs can't be read from
here) and release v0.10.0 (the open pull requests).

Decisions (defaults in bold): ghosts and pair records kept by **the game server** (its word, labelled), or posted as room
lines (proved by the chain, but most runs' keys don't fit one); **signed-in players only** leave ghosts and wait in open
seats (as invites); 27.6 **after** 27.1–27.4, or interleaved.

### Phase 28 — WORLD as a goal (2026-12-13) **[M]**

Entropy World (the launch kit's copy, not Maria's) went live on 2026-12-13 (LEARNINGS §167). It gives the game its first
stake: a cell you take with a roll, hold until a higher roll takes it, raids for H2O, keeps that spawn a QING. Thin as it
stands (most rolls are 1; first takes harden a cell; land credit is often 0; VITUS and H2O have no use; 59 players; 0 takes).
The owner: no release; keep building into it. Ours, all four (Maria's files hold no contest).

- **28.1 The land rush** [x] (2026-12-13, LEARNINGS §168): `LandRush` (pure: the last proven take per cell over every QING →
  players by cells held, towns by cells, this season's takes and first claims, a wallet's standing) + `LandRushRead` (the
  chain's claims index; "not live" never cached) → the front door's THE LAND RUSH (only while WORLD is live; a town's Go warps)
  and the war table's LAND RUSH line. *Gives:* a board to climb and a reason to take the first cells now. S.
- **28.2 The stake you can read** [x] (2026-12-13, LEARNINGS §169: `WorldStake` → the war table's YOUR STAKE HERE): before a player signs, "your roll could take N cells near you" (the board's values in
  reach against the roll's ceiling: Fomalhaute on your LAU; a roll at all only with this QING's token on your LAU, else 1),
  and the steps that raise it. *Gives:* knowing whether a Code is worth its gas. S.
- **28.3 VITUS and H2O worth holding** [x] (2026-12-13, LEARNINGS §170: `WorldLoot` ranks on the identity card; the crawler, hopper and skimmer open by WORLD play too): unlocks read from what the wallet holds (as `VehicleUnlocks`), never a reward
  the chain didn't give. *Gives:* a use for the loot. S–M.
- **28.4 Keeps you can see** [x] (2026-12-13, LEARNINGS §171: `KeepBook`/`KeepRead`; the lattice's bone pillars, the front door's THE KEEPS, bone rings on the globe, the Keeper rank): eGWAT's spawned QINGs (not in MAP's registry) read from the chain and drawn on the Field and
  in the parent town. *Gives:* "I made a QING", seen by everyone. M.
- **28.5 Claim land on the NOW line** [x] (2026-12-13, LEARNINGS §172): `WorldStake.goal_for` → `NowLine` kind "land", after the
  errand and before the town's rising (a Code runs a Su too); the territory reads it every 90 s; a click opens the war table.
  *Gives:* the stake without opening a panel. S.
- **28.6 The fixes, one click away** [x] (2026-12-13, LEARNINGS §173: `WorldStake.actions`/`token_check`, `HoldingsPanel.set_extra`): the war table's stake fixes as buttons that open "Where to keep it" preset (Fomalhaute →
  LAU; this QING's token → LAU, checked against its Eris first). *Gives:* acting on the advice. S.

### Phase 29 — The land fights back (2026-12-13) **[M]**

Phase 28 gave WORLD a board; nothing moved on it that a player could feel. Ours (Maria's files hold no contest).

- **29.1 Land changing hands** [x] (2026-12-13, LEARNINGS §174): `LandWatch` (pure: new proven takes since a wallet's cursor,
  each with its kind: first / retake / lost / won / mine / again) + `Alerts.land_poll` (every 60 s, and after your own take;
  the cursor kept per wallet, so a loss while away alerts at the next launch) → the activity feed, a "LAND LOST" alert.
  *Gives:* knowing at once when your land falls, and seeing the race move. S–M.
- **29.2 Win it back** [x] (2026-12-13, LEARNINGS §175): the alert's button opens the war table at that QING with the lost cell
  picked (`WarTable.focus_args`); the table names a cell's holder; a take in the town you stand in flares at its cell
  (`WorldLattice.flare`). *Gives:* revenge one click away, and takes you can watch happen. S–M.
- **29.3 Stand on a cell** [x] (2026-12-13, LEARNINGS §176): a held cell's pillar offers "WORLD cell (+1, −2) · held by … ·
  contest it"; Use opens the war table on it; the plinth opens the war table directly. *Gives:* the land as a place. S.
- **29.4 The seat** [x] (2026-12-13, LEARNINGS §177): each town's centre cell (every reach covers it) is its seat: a crown
  over the Heart names its holder ("SEAT OF …", "empty: the first Code here takes it"); the land rush counts seats.
  *Gives:* one prize per town that anyone ready can contest, seen from the plaza. S.
- **29.5 The seat on the NOW line** [x] (2026-12-13, LEARNINGS §178): "◆ Take the seat of … : it is empty" / "… from enteh:
  this block's roll beats it" before the general land goal. *Gives:* the town's one prize as the goal of the moment. S.
- **29.6 Raids you can see, batches read** [x] (2026-12-13, LEARNINGS §178): `RaidLog` (struck raids from H2O's mints) → the
  feed and a geyser at the plinth; both indexes now read Multicall3 batches (22 of the first 26 takes were batched: the land
  rush had shown 4). *Gives:* raids that are seen, and a board that tells the truth. S–M.

### Phase 30 — Keeps and seasons of land (2026-12-13) **[M]**

- **30.1 Visit a keep** [x] (2026-12-13, LEARNINGS §179): a keep (eGWAT's spawned QING) opens as its own town (Registry's keep
  list; Visit on the front door, Use at its bone pillars, /go back); its own land, seat and war table (a plain Su reverts there,
  a Code runs: the table simulates the Code itself). *Gives:* "I made a QING" as a place to walk into and fight over. M.
- **30.2 The land crown** [x] (2026-12-13, LEARNINGS §180): the most land when a season closes; the countdown on the front door,
  the crowns kept, the rank "Land-crowned", the moment in the feed and on the winner's HUD. *Gives:* a deadline. S.
- **30.3 Raid records** [x] (2026-12-13, LEARNINGS §181): each ladder place's mark (eWAR.Taan), who set it (the latest strike) and
  your roll this block (Faa simulated) on the war table: strike or dry before you pay gas. *Gives:* a record to beat. S.
- **30.4 The indexes kept, never read half-way** [x] (2026-12-13, LEARNINGS §182): the claims and raid indexes on disk between
  launches (143 s → 11 s at 279 takes); no news and no crown from a partial read. *Gives:* a board and alerts that are right
  from the first minute. S.
- **30.5 Claim ×N and the 17 × 17 board** [x] (2026-12-13, LEARNINGS §183): up to 12 empty cells in one signature (`ClaimBatch`);
  the board grows to ±8 with yours and others' cells told apart and the land beyond counted. *Gives:* a human can keep pace
  with a script, and see the whole fight. M.

### Phase 31 — The land is the game (2026-12-13) **[M]**

The owner: "not a whole lot different… it needs to be playable and super fun… addicting, great visuals". The land leaves the panel.

- **31.1 The land as tiles** [x] (2026-12-13, LEARNINGS §184): the board on the plaza in holders' colours, calmer pillars.
- **31.2 Paint and claim** [x] (2026-12-13, LEARNINGS §185): walk over empty tiles to paint them, E claims them all in one signature.
- **31.3 Next:** the war map on the website (every town's land, live, claimable in the browser); a siege horn when your land is hit;
  the first-launch path straight onto the grid.

### Phase 32 — Raven against Eagle (2026-12-14) **[M]**

The owner: "What else? Needs to be game changing." Every player gets a side; the whole moon's land becomes a two-side war.

- **32.1 The side war** [x] (2026-12-14, LEARNINGS §186): every held cell counts for its holder's side (their bars: ■ Raven = Hypobar,
  ◆ Eagle = Epibar); tiles, pillars, the seat and four standards in the sides' colours; the front door's tug of war; the NOW line and
  the war table say which side your claims count for; a season's side crown in the feed.
- **32.2 The website's land map** [x] (2026-12-14, entropy-ai-pulse `4dab141` on its session branch, not yet on main): `/land`
  (every town's board from the chain, Raven against Eagle, up to 12 empty cells claimed in one signature from the browser:
  simulated, the mined tx checked, each cell proven by its eVITUS mint) and `/api/world-claims?copy=entropy` indexed by VITUS
  mints, batches included (`api/lib/world-takes.js`, the game's rule): 279 takes, the same land as the game.
- **32.3 Next:** a side's rally ("Raven needs 6 cells at Zürich" as a party goal); the House (an AI rival on its own funded wallet, the
  owner's call on wallet and budget).

### Phase 33 — Houses: the sides players make (2026-12-14) **[M]**

The owner: "more sides might need to be established if other people start claiming", "no caps".

- **33.1 Houses** [x] (2026-12-14, LEARNINGS §187): `⚑ house/join/leave` room lines found and join houses (3 members to stand,
  no caps, no founder powers); the war takes any number of sides in the game and on the site's `/land`, which can found and join
  from the browser.
- **33.2 Next:** a house's hall (its banner over the towns it holds, its members' towers); a house's rally on the NOW line.

### Phase 34 — The moon at war (2026-12-14) **[M]**

The owner: "keep building more into this new part of the game. i want to be wow'd".

- **34.1 The war on the globe** [x] (LEARNINGS §188): a spire per held town in its side's colour, on the front door and the Field.
- **34.2 Crests** [x]: every house's coat of arms from its name (game and site, shared goldens), on the standards and the panels.
- **34.3 The site's moon at war** [x]: `/land`'s turning globe of every town, crested spires, click to open a board.

### Phase 35 — Colours to the sky (2026-12-14) **[S]**

- **35.1 Beams and arms** [x] (LEARNINGS §189): a held town's beam over the Heart and its turning arms; the neighbours' over the border.
- **35.2 The war replayed** [x]: `/land`'s "▶ Replay the war", every proven take in order on the globe.

### Phase 36 — The war, played back in the game (2026-12-14) **[S]**

- **36.1 The war replayed on the globe** [x] (LEARNINGS §190): the front door's "▶ Replay the war": every proven take in order,
  a drum and a ring at each, the globe turning each town to face you, a line naming it.

### Phase 37 — House halls (2026-12-14) **[S]**

- **37.1 Halls** [x] (LEARNINGS §191): members' towers wear their house's arms; the town where a house has most members is its
  hall (banners at the Room's door, arms turning over the members' towers); the houses panel lists each house's halls.

### Phase 38 — The war's orders (2026-12-15) **[S]**

- **38.1 Calls to arms** [x] (LEARNINGS §192): `⚔ call` lines answered by a proven take from the caller's side; beams in town,
  the NOW line, the panel.
- **38.2 Bounties** [x]: `💰 bounty` lines in VITUS or H2O, claimed by the next proven take, paid by the poster (a checked
  transfer to the claimer the index names), shown PAID from the Transfer log.
- **38.3 CO2** [x]: WAR's counter on the front door's orders line and in the panel.

## 6. Verification

1. **Engine:** download Godot **4.6.1** (the project targets 4.6) into the session scratchpad:
   `https://github.com/godotengine/godot/releases/download/4.6.1-stable/Godot_v4.6.1-stable_linux.x86_64.zip`.
2. **Import check:** `godot --headless --import --path .`. This was clean on 2026-11-22.
   - Don't rely on per-script `--check-only`: it reports false "Identifier not found" errors for autoload singletons.
3. **Tests:** `godot --headless --path . -s res://tests/run.gd`. Pure logic: bigint/ABI, selectors,
   projection vs golden, Deep Field params vs golden, readiness classification vs fixtures, heightfield hashes.
4. **Previews without a GPU:** `tools/preview_terrain.gd` writes heightmap/hillshade/emblem PNGs from the
   CPU reference, so terrain and art can be reviewed as images.
5. **Live read-only smoke (opt-in):** territory count, a sample of registry facts, readiness for a few
   public player wallets. It never sends transactions.
6. **Rendered screenshots:** Xvfb + lavapipe (CPU Vulkan) + `--write-movie` should work in the cloud
   container, but the permission system blocked it this session. Either the user allows it, or the
   user runs locally (F5) and shares screenshots. **Every visual WP ends with a screenshot review by one
   of those routes.**
7. **Wallet flows:** each phase that adds a write ships a short manual test checklist for the user
   (a fresh wallet and an onboarded wallet), because signing needs a real browser wallet.

---

## 7. Risks & mitigations

| Risk | Mitigation |
|---|---|
| Julia terrain turns out jagged or unwalkable | previews first (2.1); blur + slope clamp + terraces; fallback: keep Julia only in shading/filaments, with low-frequency relief derived from the same numbers |
| GDScript too slow for heightfields | `WorkerThreadPool`, on-disk cache, 257² default with 513² optional; a GPU readback path as plan B |
| Deep Field port drifts from the site (FNV over hex string formatting, 160-bit ops) | golden vectors generated by the real JS; tests over every territory |
| WORLD launch specifics are unknown (argument order, `tx.origin` path, guards) | simulate before any send; the launch kit is a separate WP run at deploy time |
| Public RPC throttling | Multicall3, ≤ 8 in flight, backoff, caching of immutable data, site accelerator |
| A tiny player base makes the world feel empty | history as presence: columns for everyone who ever reacted, room walls of past lines, founding replay, Void scroll |
| Scope | milestones are independently shippable; M1 needs no wallet at all |

---

## 8. Decisions needed (defaults in **bold**, used unless you say otherwise)

| # | Decision | Default | Alternative |
|---|---|---|---|
| D1 | Visual direction | **Deep Field in 3D** (fractal ground, black/ice palette, Eris sky) | keep lunar realism with Deep Field accents |
| D2 | Cut list (weapons, vehicle, creatures, minigames, pub/tomb/antenna/pad/pipes, weather events, vegetation) | **cut all** | keep some as off-chain fun, clearly labelled |
| D3 | Backend | **chain-direct + systm0 as an optional accelerator; no new game server** | revive a game backend (needs Redis/DB + wallet-signature auth) for XP/flags/alliances |
| D4 | Realtime multiplayer (Supabase is gone) | **drop for now; presence = chain history** | rebuild live presence later on a new service |
| D5 | AFFECTION ops | **keep as a small, honestly labelled reactor in the Void** | remove entirely |
| D6 | Avatar | **clockwork LAU bear** (original, lore-based) | the site's creature avatars (orb/crystal/ghost/…) |
| D7 | Platforms | **desktop native** (Win/macOS/Linux; the wallet runs through the system browser) | a web export later (needs CORS/CSP changes on the site + an in-page wallet) |

---

## 9. Later / out of scope for v2

- Nym (needs its address).
- Folklore cartridges.
- Mobile.
- `WORLD.Distribute` governance UI.
- Deterministic/signed release builds and the AI-agent verification endpoint (from the Feb spec).
- Re-hosting the old off-chain features.
