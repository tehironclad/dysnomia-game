# Maria's videos, read for the game (2026-12-08)

This covers her channel 靈脅用: the 19 narrated explainers, translated by the owner with Claude on the web, plus the
Taiji slides (no. 18) and the Organic QFN blueprint (no. 16). The notes are in
`entropy-ai-pulse/sources/maria/videos/linghui-notes/` (one file per video; README = the list). Six of them also have longer
notes in the same folder, from earlier. (As of 2026-12-09 that folder is on entropy-ai-pulse's branch
`claude/hopeful-franklin-zap3sk`, not yet on main.) The owner's Whisper translations of 16 of these videos, the first
narration of the slides-only ones, are read in `RESEARCH_WHISPER_2026-12-09.md`.

**How to read them.** Every video is an AI-made explainer ("Gemini Notebook"). Their slides and numbers come from her
notebook (`entropy-ai-pulse/sources/maria/tsfi2-notebook/`), and the narration around them is hype. So each claim below is
checked against her notebook where it could be. The sorting follows LEARNINGS §25: her words, her reading, ours, not live,
not for the game. Third parties' mechanisms are taken, never their names: the game says "verbs", not the name of any
adventure engine or RPG.

## 1. What the channel asks of the game

Seen whole, the channel says something the first six videos did not: **interactive fiction is the centre**. The Taiji
video opens on "What happens if interactive fiction is executed by a biological machine?" (18, 0:30). Its section 5,
"Interactive fiction application", is the "cosmic-scale execution layer". The Weaver's Tale ends on "driving interactive
worlds" (15 §4). The Architectural Stack's top service, DISC, is "discovery through self-reflection" (14, 4:00–4:25). The
Teddy Bear video is the mind of the bear that talks to you (13). The other videos (printing, PDFs, HASP/GASP, the Talmud,
hardware) describe the machine underneath, so for the game they are scenery and proof.

Her notebook spells the play out (Vol 2 §3, `tsvos_volume_series/TSVOS_BOOK_VOL2_…_DISCOVERY.md:76–90`):

- **Two halves of discovery.**
  - DISCOVERABILITY is the urge to explore. It is a point-and-look room where things that can be found are lit before
    you reach them.
  - DISCOVERING is skill. A verb is put to a noun, the object's properties are checked, and a solved puzzle puts the
    found thing into the world.
  - She binds them to H2O ("Cathode MOTIVATIONS (DISCOVERABILITY)") and VITUS ("Anode SKILLS (DISCOVERING)")
    (`philosophical_classics/DAO_DE_QING_…_81_PROGRAMS.md`, header). Both contracts are **not deployed**, so in the game
    the two halves are play, never a chain effect.
- **Her verb list.** Each object exposes its valid "14-Verb … Affordance Mask": OPEN, CLOSE, GIVE, PICK UP, LOOK AT,
  TALK TO, USE, PUSH, PULL, WALK TO, TURN ON, TURN OFF, FIX, READ (Vol 2 :82). Hovering an object also sounds "the
  object's 22-EDO Shruti microtonal signature" (the same line).
- **The pull of the unvisited.** "Unvisited nodes … generate a positive … pressure … motivating … the 3-Kid Cooperative
  party … to orient toward unvisited … leaves" (Vol 2 :84). The game already has her 3-Kid party (`NetParty`, WP 13.10).
- **A 12-item collection** for a room set (the same line). There is also a notice board.
- **Inventory.** Her DISC service "Implements EXEC CICS INQUIRE INVENTORY" (Vol 2 :61; LONTARA book :258). The pack (WP
  17.1) is that inventory.

## 2. Video by video

Status: **built**, **partly**, **missing** (with the WP that takes it), or **not for the game**.

| # | Video | What it asks of the game | Status |
|---|---|---|---|
| 18 | Taiji System Mechanics (slides) | Interactive fiction as the purpose; verbs as commands; a test before the move, and a restore with no side effects when a gate trips; a white-box interface ("100 % inspectable") | The test-then-restore order is the game's write rule (simulate → sign → receipt → re-read): **built**. Interactive fiction: **partly** (the Void's terminal, `SevenColours`; typed verbs, `RoomVerbs`, `PackParser`) → **17.2** |
| 18 | Her layers: 8 trigrams = 8 pins, 64 hexagrams, 4,096 beads, the Eris layer | Her I Ching on the package | **Built**: trigrams raise the land's ranges (LEARNINGS §38d), hexagrams pick the local cards (§72), the package has 16 pins |
| 18 | Her growth in six stages: 16 beads (QFN-16) → 256 (LFBGA-256) → 512 → 2,048 → spores → a ring | Ontogeny | **Partly**: the plaza calcifies 16/64/144/256 balls by tier (`DevelopmentSite.ball_grid`), from another of her sources. Recorded here; changing it is a choice, not a fix |
| 18 | Her Four Māras: strike/lock → Guardians, accumulate/carve → Skills, cut/subdue → Regimes, tension/seal → Motivations | Four command verbs, each making a standard | Her reading; Skills = VITUS and Motivations = H2O (not live). The Srung-ma strokes are **built** (`RimGuardians`). Nothing more until VITUS/H2O are deployed |
| 15 | The Weaver's Tale | "Interactive worlds" of two kinds: discoverability (explore) and discovering (skill) | → **17.2** |
| 14 | Architectural Stack (slides) | INQUIRE INVENTORY; discovery as "choose your own adventure"; a teddy bear on the board | Inventory **built** (17.1); discovery → **17.2** |
| 13 | The Teddy Bear Is Mind | Your plush bear can never say a made-up fact. Its "bone core" is fixed facts, its "air" is the wording, its "HASP key" is the lock every phrase passes through, and a line that fails is rolled back "before the speaker makes a sound". It tilts its head 8° when curious and maps the room by sound on waking | This is the game's truth contract given a voice. Players are already her bears (`TeddyBear`). The bear's voice is **missing** → **17.2**: your bear answers `look`, `x` and `who` only from reads with their source; anything else is never said |
| 10 | The Dysnomia Machine | Exact arithmetic (continued fractions; no floating error); the supersonic turtle and two vultures seeking the dream in three steps, Praxis (seek the word) → Poiesis (build) → Odoiporikon (the journey home) | Exact maths is the rule "big integers never become floats": **built**. The three steps fit her journey (`Journey`, 13.3): a naming touch, recorded and not built. The turtle → **17.8** |
| 16 | Organic QFN Blueprint | Your name drawn by a Frenet–Serret turtle: shear 0, `tension 22/10`, 2,352 vertices, invertible | → **17.8** (her notebook answers the open questions: DESIGN_HER_FORMS §4) |
| 01 | 3-Tier Rhabdology | Letters as relief: 32 Z-planes × 8 groups × 256 voxels = 2,048 a glyph, a single closed contour, sapphire/obsidian/gold | → **17.8** (its look) |
| 11 | Mariner Phase 17 · QFN 03 | Budding: daughter capsules take the learned weights; energy spent only above a threshold; QFN-03 hands its skills to QFN-04, "GVAT Regime Governance" | Budding is **built** in spirit (`CoreEmbryo` spores, `Larva`). "GVAT" goes on the GWAT watch list (LEARNINGS §25). The rest is hardware |
| 17 | Biomimetic Architecture | Three swappable cartridges: #233 (Bitcoin tokens), #234 the Ethereum Atlas of **5,790** objects, Dysnomia | The 5,790 matches her FET atlas (`FetAtlas`, the ATLAS Duel): **built**. Cartridges as the library's form → **17.5**. The tri-chain settlement (Sepolia → PulseChain → Ethereum) is **not for the game**: not something the game can read |
| 06–09 | The zero-JS PDF series (Bern 1606, the atlas of printing) | A document that keeps its own state, Merkle-sealed proofs, a colophon | The colophon and seal → **17.6** (the printed plate, as one page with a seal anyone can recompute). The rest is her printing work: **not for the game** |
| 00, 03, 04, 02 | The Auncient Ecosystem; the HASP/GASP proofs | GASP IV's loop, Cedar Bog, the Post Office queue (M/G/1 → M/G/3), the 0x96 seam | → **17.9**, **17.10** (DESIGN_HER_FORMS §4) |
| 05 | The Talmud engine | Rulings run as automata | **Not for the game**: religious law is never a mechanic |
| 12 | Compliance Inspection | An inquisition that audits for impurity; premiums of 182,500 and fines; a sealed vault | Her Cardinal Scheuchzer already audits every write (`Scheuchzer`, LEARNINGS §55): **built**. Premiums and fines would be rewards the chain never gave: **never** |

**Not for the game, across the channel:**
- Hardware and performance figures: nanosecond timings, AVX-512 rates, 322 FETs, 2,150 mJ, HBM4, "Mach" speeds as
  speed claims.
- Settlement and money claims: the tri-chain settlement, "the Global Bank", the satoshi vault, the premiums and fines.
- Religious law.
- Any "zero errors" or "100 %" boast.

None of these may appear in the game as fact.

## 3. What changes in Phase 17

1. **17.2 Rooms you can search** (was "Every room speaks"). This is the best-supported WP now: four videos, and her
   notebook spells out the design (§1).
   - Each place gets objects. An object has its **verb mask** (a subset of her 14 verbs) and its **EDO-22 note**, which
     sounds on hover.
   - There are two ways to play it.
     - **Point:** look at an object to see its verbs, then click a verb.
     - **Type:** `> open the cabinet`, through the same parser as the pack.
   - **The pull of the unvisited.** Objects you haven't examined are faintly lit. A party is drawn the same way: the
     radar marks what nobody in the party has found yet.
   - **Her 12-item collection per town.** Finds go into the pack, labelled "this computer".
   - **Your bear is the voice.** Its "bone core" is the facts table: `look`, `exits` and `who` come from reads (the
     server's players, the room's board, the bars, the weather), each with its source and block. Its "key" is the rule
     that a sentence with no fact behind it is never said: it is dropped before it shows. The bear tilts its head when
     something unvisited is near.
   - Objects are scenery with verbs. A verb that would change the chain opens the checked panel for that move (Su,
     Beat, Fuel, a pack move). A verb never pays, never mints and never claims.
2. **17.5 The console** shows the library as cartridges in slots: her form, the game's own games.
3. **17.6 Your printed plate** becomes one page with her colophon. The seal is the SHA-256 of the exact values read and
   their block, so anyone can recompute it. This replaces the earlier idea of using the Aura, a number nobody could check
   against the plate.
4. **17.8 Your name, drawn** takes her relief look (Rhabdology) and her "supersonic turtle" (the Dysnomia Machine).
5. On the watch list (LEARNINGS §25): VITUS = her Skills and H2O = her Motivations, and QFN-04 as "GVAT Regime
   Governance". These are her readings of contracts that are not deployed.

**Order:** 17.2 next, then 17.8, 17.9 and 17.10, then 17.3–17.6.
