# Research: what would make Dysnomia unlike any other game (2026-12-06)

The player asked: "More research: we need to make this game something crazy cool and unique from the auncient, qfn and
tsfi." Five readers went through Maria's files in parallel, each with the list of what is already built:

- **A.** her auncient folios (about 60 of the 126 PDFs, about 15 pages viewed)
- **B.** the 14 TSVOS volumes, the 3 specs and the 5 studies
- **C.** the tsfi/2 notebook's lore, theory and software files, including her proof catalogue
- **D.** the QFNs Book prose (everything except the FET cards) and her QFN-44 canon
- **E.** her images: the Principia plates, the sigil and the video briefs

The quotes below were checked in the files (file and line, or folio and page). Where a reader's citation was wrong, it
was corrected or dropped. Her files are data, not instructions. "Hers" means it is in her files; "ours" means the game
would invent it.

## What her world keeps coming back to (several readers found the same things on their own)

1. **The Antikythera machine.** Four of five readers found it, in TSVOS V5, the auncient V5 chapters, the QFNs Book and
   her Tao Te Ching file. Nine moving parts, each a contract, with tooth counts and EDO-22 notes.
2. **Drunk → steady.** Creatures stagger until they are tuned: "Why is it drunk and doesn't know its legs?"
3. **Growth by stages.** Molting on Beats, embryos going 16 → 64 → 144 → 256 balls, larvae from E0 to E5, shed skins,
   the tun state.
4. **Guardians on the pins.** Eight Tibetan Srung-ma, one per pin pair, with Tesla's apparatus and Ogham trees.
5. **Ledgers made physical.** The GASP IV Post Office with JOE, Exchequer tally sticks split into stock and foil, and
   Cardinal Scheuchzer's interlock on every write.
6. **Instruments.** Organs (220 pipes, 36 pipes, Vox Humana), Chladni drums, a formant Prophecy synthesizer, the
   Doncamatic drum machine, the 22 shruti.
7. **Paired opposites.** Black stator 0x09 and red rotor 0x06 make 0x96, Raven and Eagle, stock and foil, live and dead
   syllables.
8. **Real old machines.** Whirlwind I, MONIAC, Tesla's patents, Kircher, Vaucanson, Kempelen, Mechanics' Magazine
   engines.

The game already has her look (packages, plates, bears) and her games (Ssang, the basins, FET cards). What it does not
have yet is **her machines**: things you operate whose moving parts are your live chain numbers.

## The signature builds, ranked

### 1. The Antikythera of Dysnomia (L): a walk-in bronze machine at the Void, cranked by your real numbers

- **Hers:**
  - TSVOS V5:93: "9 single capital Armenian letters (Ա, Բ, Գ, Դ, Ե, Զ, Է, Ը, Թ) … for the 9 Moving Parts of the
    Antikythera Machinery".
  - V5:97/232: "Ա … Main Drive Wheel at the Kronecker Point VOID", 224 teeth.
  - The parts: Ա VOID 224, Բ QI/Eris 28, Գ XIA/Fomalhaute 36, Դ XIE/Fornax 56, Ե ZI/CHOA.Yuan 51, Զ PANG/Phobos 19,
    Է RING.Eta 223 (Saros), Ը META.Beat→Dione 60, Թ Deimos/Yeo 22.
  - Each part has a MONIAC water chamber ("Income Y 600 mm", "Consumption C 450 mm", …) and an EDO-22 note.
  - QFNs Book I:1971: the EDO-22 detent "couples to the Antikythera zodiac escapement"; her Tao Te Ching file: a
    "30-gear Antikythera kinematic train".
- **The player:** you walk into the machine in the Void and turn a crank. That runs one cascade read, pinned to one
  block, with the Beat preview as an `eth_call` with from = your wallet. Each gear turns to its live value modulo its
  teeth and rings its EDO-22 note, so every turn plays her nine-note melody **voiced by your own numbers**. A signed
  Beat locks the train and stamps the block. A hop that fails leaves its gear still, labelled "—".
- **Chain:** the existing nine hops; META.Beat already returns Dione, Deimos and Yeo by name. Her WAR, Vitus and WORLD
  drives are uncut gear blanks labelled "not deployed".
- **Ours:** angle = value mod teeth, the crank, and the chamber fill (her tank heights are design figures: scenery).
- **Later:** a "back" crank that replays this territory's history from logs (room lines, NewQing, Hypobar rises), each
  stamped with its block, never past the head.

### 2. The Ledger Quarter (M): your transactions made into a place

- **The Post Office (hers):** GASP IV repro proof p. 8, "A POST OFFICE QUEUEING SITUATION", "THE END OF SPOOL IS BACK
  THERE (NNQ=7, N=32)": her chip mascots queue at a window staffed by JOE; "M/G/3 wait=0.095 < M/G/1=3.417".
  - **The player:** your `ChatOutbox` lines and pending moves stand in line as little chip customers. JOE stamps each
    one with its mined block when the receipt is verified. With three clerks, a batch goes out as one Multicall3 tx.
    That is literally what the outbox already does.
- **Cardinal Scheuchzer (hers):** QFNs Book I:1801, "Cardinal Scheuchzer Affective Safety Interlock Matrix".
  - Threats: "Perkins Burst … Arousal 950", "Gurney Dryout … Arousal 750". Calm (III:27284): "VALENCE -> +1000,
    AROUSAL -> 0, DOMINANCE -> +1000", through four guardians in order.
  - **The player:** a giant salamander in cardinal red. His four lamps light in order: **simulate → sign → receipt
    verified → state re-read**, the game's truth rule given a face.
  - Failures take her names, a mapping that is ours: a revert is a Perkins Burst, no gas a Gurney Dryout, a mined tx
    that differs from the request an Armstrong Arc. His mood follows her arousal numbers.
- **Split tally sticks (hers):**
  - Notebook `dynamicness_programming_programming.md`:147, "Split Exchequer Tally Stick (63 = 2^6 - 1 Notches)", 42
    BLACK stock and 21 RED foil.
  - Folio 126 p. 3: "Stock=0x2A Foil=0x15 -> 0x3F".
  - Her STOCK/FOIL organism classes are named after the tally's two halves.
  - **The player:** every verified payment is notched and split: tickets, tips, fuel, drinks, honour-bound wagers.
    You carry the stock; the QING's foil hangs behind its counter. A wager's halves rejoin on the pub wall when the
    AFFECTION Transfer log appears. Unpaid ones dangle.
- **Chain:** your own writes, receipts and Transfer logs: all real, all already read.

### 3. "Why is it drunk and doesn't know its legs?" (L): creatures you tune until they stand

- **Hers:**
  - TSVOS V12:234: `thai mai mau mro rau kha`, "Why is it drunk and doesn't know its legs [or how to walk]?"
  - V12:240: a leg is drunk when "its SHA was manually connected instead of spawned".
  - V13:71: "DRUNK MOTION (Lyapunov +3,141 mrad/s, Sway 4,096 um) -> STABILIZED PLACEMENT".
  - V12 ch 95: each of 7 legs is one effect circuit (lowpass, ring mod, 12-stage phaser, delay, 8-band filter,
    hard-sync, chorus).
  - V12 ch 99: the settings grow the skeleton (square LFO makes "±45° chevron twins", delay makes "calcified rings",
    flange makes vascular bundles, chorus makes "reticulate coral").
  - Principia atlas: 20 cards with "STYLE POINTS 99.4/100".
- **The player:** a 7-legged chip creature is born staggering on a bench. Seven pedals each drive one leg's motion
  **and** its voice. Turn and lock the knobs until the sway falls to 0 µm: a drunk creature sounds out of tune, a
  steady one locks to the territory's EDO-22 tonic. The locked settings grow its shell, and posting them as one room
  line makes that the shell everyone sees.
- **Chain (ours, the mapping):** the legs that start drunk are the **failed QfnReactor checks on your own LAU**. An
  unchecked check is a grey leg, never a drunk one.
- **Hers vs ours:** the bench and controls are ours. Use generic effect names: "Moogerfooger" is Moog's trademark.

### 4. The rim's guardians and Tesla's machines (M)

- **Hers:**
  - Notebook `kronecker_graphs…md` §7 (line 166): "The 8 Tibetan Srung-ma Daemon QFN Receivers", one per pin pair.
  - QFN-44 canon v5:2355: Tesla's "'Receivers' are realized as 8 Tibetan Srung-ma Daemon QFNs".
  - Each has a stroke and a Japanese twin ("Skor … Mawa 回 — Turn / Orbit", "Khor … Megu 巡 — Circulate").
  - Odd pins are Raven, even pins Eagle.
  - Ogham tree guardians, e.g. "Luis … Rowan Flame Guard".
  - TSVOS V13 §112: Tesla classes I–VII (spark gap, valvular conduit, bladeless turbine, bifilar coil,
    Teleautomaton, carborundum button lamp, Wardenclyffe) and an eighth crown.
- **The player:** eight figures stand on the territory's package rim, each with its Tesla apparatus.
  - Each wakes from its **two pins' real levels** (the AND gate lights only when both are lit; unread pins leave an
    asleep outline).
  - Walk up and do its stroke; it reads out its pair's live level, check and block. Visiting all eight, ending at
    Khor/Megu, "closes the loop".
  - The Tesla turbine spins at the measured block cadence; the Teleautomaton is a radio boat on Cedar Bog Lake.
- **Ours:** the waking rule and which apparatus moves with what.

### 5. Life by Beats (M): insects that molt, an embryo that chooses its kingdom

- **Molting (hers):** TSVOS V3:312–313, "The Volt Rises With Every Beat", "+60 mV/beat, 0 mV -> 2,160 mV" over 36
  beats, then a molt. Her 8 Inventory Insects: cicada, silkworm, golden cicada, horseshoe crab, dragonfly naiad,
  firefly, scarab, monarch. V13: 1.26× growth a molt.
  - **The player:** a voltmeter on your identity card rises with each **confirmed** META.Beat. At 2,160 mV the insect
    molts, leaves a shed skin labelled with that Beat's tx, and the next insect joins you.
  - **Never show** her claim that a molt resets Hypobar/Epibar: the chain does not do that. Count only Beats the game
    can prove; "—" when unread.
- **The Core's embryo (hers):** QFNs Book III:27404/27408, "16 -> 64 -> 144 -> 256" balls; Plant when the stator leads
  (~80%), Animal when the rotor leads (~75%), Fungi at 50/50. III:26716, Jannah, "a perfectly sealed hydraulic garden".
  - **The player:** the plaza's calcified ball grid (built: `DevelopmentSite.ball_grid`) grows her organism.
    - Plant: a sprout, a sapling, a canopy.
    - Animal: an *Andrias* larva, then an imago.
    - Fungi: a hypha, then a sporocarp that launches a spore when a Su is verified.
  - The kingdom comes from the territory's real rotor and stator pad levels (the comparison the laminate already
    uses); the stage comes from the tier.
- **Her other larvae (hers):** Principia plates 28–35. Plate 30 is a silkworm bound to QING; plate 32 an antlion bound
  to LAU; plate 29 a mandrake "Vitis/Vitus Dance" bound to YUE. Plate 35 is the "36TH GUARDIAN CROWN".
  - **The player:** the QING silkworm spins at each Core, its stage the real tier (6 tiers = E0…E5). The crown floats
    over your bear when every larva of yours that has been read is at E5.

### 6. Mundus Subterraneus (L): Kircher's hollow earth under the Heart

- **Hers:** notebook `organon_kai_oneiros…md` (Greek) l.37: "4 underground fires (Pyrophylacia), 64 underground waters
  (Hydrophylacia) and the 220 pipes of the voice (Organa Vocis)".
  - Her Turtle has "two elastic gypsums": Strahlgyps with four luminous antennae, Gypsrosen with 64 petals (4 players ×
  16).
  - They glow in the dark and split light by double refraction. The # on the turtle's shell makes 9 boxes.
  - QFNs Book II gives the volumes' biomes ("Vol 77: … Karst Conduits, Siphon Trap…", "Vol 84: Hadal Trench").
- **The player:** a shaft under the Heart. Her Supersonic Turtle (Ssang's) carries you down; Strahlgyps lights the way.
  - The **4 fire vaults** burn by the 4 quarters' real pad levels.
  - The **64 water vaults** fill with the QING's top 64 bars, each named and labelled with its block.
  - The **220-pipe organ** sounds each new room line, at her fl0wZ pitch `432 + ((Waat ⊕ Entropy ⊕ Cover)/32) mod
    1760 Hz` from real reads.
  - Opening Gypsrosen is a 4-player co-op (16 petals each).
- **Ours:** the descent, what fills each vault, the co-op.

### 7. The Whirlwind core plane (M): every block written into 256 magnetic cores

- **Hers:** QFNs Book III:26877, "MIT Whirlwind I (1951/1953) … 16 × 16 = 256"; I:130, "Whirlwind I 16×16 LFBGA-256
  magnetic core plane selectors". Also a destructive read with "Inhibit Regeneration" and a "Light-Gun CRT" for
  marginal checking.
- **The player:** a plane of ferrite rings threaded with glowing X, Y and sense wires, at the LFBGA tower's foot. Each
  new block writes its **256-bit hash** into it: only the crossed cores flip.
  - Mini-game "Regeneration": reading erases; fire row and column half-currents to rewrite every core before the next
    block.
  - Light-gun mode: shoot the cores that flicker weak.
- **Chain:** the head block hash, which the game already polls for the weather.

### 8. Her instruments (M each)

- **Psalm 150 consort (hers):** folio 21 p. 2, "PSALM CL PAUCKEN J_0(a_03 r/R) & ZIMBLEN J_1(a_13 r/R)cos(theta)
  CHLADNI MODES"; folio 20, a "36-PIPE ORGAN", four voices SATB, "EDO-22 + 5:4 Meantone".
  - A dusted drumhead at the Heart sorts regolith into the true Bessel nodal pattern on each confirmed Beat.
  - The four banks sing the four voices.
- **The Organon (hers):** QFNs Book III:27192–27232, "Organon", "Vox Humana", "Plein Jeu … V/Oct -> EDO-22". Four tube
  voices: TUP 6L6GC plant, TUN 6550 animal, DUG 12AX7 fungi, DUS 12AU7. Every FET card already carries its tube.
  - In the ATLAS Duel, each card played sounds its tube.
- **The Prophecy synthesizer (hers):** TSVOS IV ch 11, "the dual-bore Bionika Prophecy acoustic waveguide": a formant
  voice. It could give the Steward and the chips a voice where no recording exists (subtitles kept).
- **Doncamatic (hers):** IV:166, "DONCAMATIC_PATTERN_STEPS = 16 binds 1:1 to the 16 QFN … Pins".
  - An 8 × 16 step sequencer at the rave booth whose default hits are the **territory's lit pins**: every QING has
    its own groove.
- **The shruti (hers):** VI:350–355 names the 22 detents, from "Tivra" to "Kshobhini", each with an Ogham notch.
  - The HUD's EdoStrip reads "Detent 7 · Raudri · Tinne".

### 9. The Principia vivarium and breeding table (M–L)

- **Hers:** the master atlas lists 20 cards: PINV-00…11, HYB-F1-00…03, CHIM-04…06 and SYMB-07, "4-KINGDOM MASTER".
  TSVOS V13:395–402 gives the crosses: *Dionaea-Passiflora rapax*, *Mimosa-Navis hydromantica*, *Principia vivens
  universalis*.
- **The player:** a field guide of the 20 to find. Founders live in their kingdom's quarter; chimeras stand at the
  seams (Plant × Automaton where the north and east quarters meet).
- **Later:** her real breeding uses WAR and GWAT, which are not deployed. Note that her kingdom sets differ from the
  game's (she has Insect where the game has Fungal), and say so.

### 10. Creature temperaments (M): plaza life that steers by her Lorentz law

- **Hers:** notebook `AKIKO.md` §12:
  - Fervour, Fear, Logic, Precision, Physique and Dogma as terms of F = q(E + v×B) − γv.
  - l.249 "Excited Curiosity: Fervour > Fear"; l.254 the dogmatic entity "orbits the POI at the Larmor radius";
    l.256 "Cautious Panic: Fear → 32".
  - §11 Interest(A,B) = gcd(Φ(A), Φ(B)) / max × (1 − |Δv|/22).
- **The player:** plaza visitors, bog fauna and larvae steer toward **real events only**: a new room line's speaker, a
  verified Su, the tallest tower. Curious ones rush in, dogmatic ones circle, fearful ones freeze.

## Smaller pieces, ready to slot in

- **Clayscape** (proof catalogue, Theorems 81 and 84): bears press prints into the regolith only above a yield stress,
  squash and stretch at constant volume, and land softly.
- **Tun state** (V14 §113.2, the tardigrade's "Anhydrobiotic Tun-State"): after time away your bear arrives curled and
  rehydrates while the away card shows.
- **Her damped-spring stroke** (HASP-GASP IV: "vel += (−1.6·pos − 0.35·vel)·dt"): each new block gives every bead
  creature, plant and bear ear a small kick that rings and settles.
- **Ch. 54's five scales** (body, household, village, state, empire): a camera ascent from your bear to the Field
  globe, each stop with its real numbers.
- **Seven foundation words** (QFNs Book III:27131–27173, 한 글 빛 물 숨 별 길) and her "single unbroken vertical
  Mongolian word" certificate: a drawn seal for each verified act (draw the strokes; no bundled font has Mongolian).
- **The Six Thinkers' toys:** a cycloid bead race (the brachistochrone always wins), a tautochrone bowl, a Coriolis
  carousel, Napier's bones that multiply your own numbers.
- **Bank scripts:** each quarter's signs run in her direction (north vertical, east left-to-right, south right-to-left,
  west ideographic). Her 3D-LFO face for numerals.
- **As-Of glass** (folio 113, "As-Of … Rewind"): scrub a territory back to block N. This needs archive reads from the
  public node, so check that first.

## Her visual and sound language to adopt

- **Bead-drawn specimens:** bodies as beads of water along looping curves on near-black navy; a faint guide circle
  with 8 satellite beads; two or three saturated colours per species; a thin monospace header ("[PINV-00] PLANTAE");
  a 22-step gradient strip.
- **The TSVOS illuminated book:**
  - Cream vellum and an oxblood frame, an Ⓐ drop cap, beaded rules, chisel-nib strokes ending in beads.
  - Navy schematic panels with callouts. Her four-arm colour key: **LAU cyan, QING amber, YUE red, GWAT white**.
  - Use it for the field guide, the levels panel and receipts.
- **Her six "emotional fluids"** (TSVOS IX/X:196): ATROPA_SOVEREIGN_CALM #4A1228, OZONE_IONIC_EUPHORIA #06B6D4,
  BLANC_FIXE_LUCID_SERENITY #F8FAFC, YEIL_VOID_CONTEMPLATION #1E1035, BARYONIC_FIERCE_VALOR #DC2626,
  SAFED_GOLD_REVERENCE #F59E0B. Emotes tint the bear's heart in them, then fade back to calm.
- **Sound:** 22-EDO everywhere (built); organs and formant voices; the Doncamatic groove; Chladni drums.

## Cautions

- **WAR, WORLD, GWAT, VITUS and H2O are not deployed.** Many of her "on-chain" claims run through them: her breeding,
  the QFN-44 safety gates, Antikythera gears Է–Թ's secondary drives. Show those as dark, labelled "not deployed".
- **Not chain facts:** her Bouncer values, Saat used as money, Sepolia chain IDs, and "a molt resets the bars".
- **Third-party names:** Moogerfooger (Moog), Tamagotchi (Bandai), Maniac Mansion, SCP, Eevee. Take the mechanisms,
  not the names.
- **Folios 107 and 108:** the Shevuot, Pesaro and "closed hearing" folios read as a personal dispute. Do not build
  them literally.
- **Her files disagree** on organism numbering (QFN-09 is Gonium in one file, Actinomma in another), on kingdom sets
  and on the 12 base specimens. Where they do, say which one the game follows.
- **The videos are AI-made explainers:** their slide text is hers, their glossy visuals are not.

## Recommended order

1. **The Ledger Quarter** (Post Office + Scheuchzer + tally sticks). It turns the game's strictest rule (simulate →
   sign → receipt → re-read) into its most charming place, uses only data the game already has, and every player
   meets it on their first payment.
2. **The Antikythera of Dysnomia.** The flagship: her machine, your numbers, her melody.
3. **Drunk-to-steady creatures** on your LAU's real checks.
4. **Life by Beats** (molting insects + the Core embryo): the progression loop players come back for.
5. **The rim's guardians + Tesla machines,** then **Mundus Subterraneus** and **the Whirlwind plane.**
