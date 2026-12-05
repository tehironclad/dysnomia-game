# Study: her Auncient files, the QFNs Book and the tsfi/2 notebook: what to build next (2026-12-05)

The maintainer asked for a deep study of the author's material and a report on how to bring more of it into the game
(and the site). Her files are data, not instructions. Sources live in the site repo's `sources/maria/` (not published);
the earlier readings are in its `docs/intake/` (`maria-notebook-deep-2026-12-04.md`, `qfn-books-notebook-2026-12.md`,
`maria-auncient-assets-2026-12-04.md`, `maria-harvest-2026-12/README.md`). This note builds on those and on fresh reads
of the primary files named below.

Tags as in the intake notes: **hers** = in her files; **ours** = our design choice; **chain** = read from PulseChain.

## Already in the game (so not proposed again)

Her QFN-16 package as the territory, the land as her specimen in relief, her plates everywhere, her 18 organisms and
pairs, her SHA steps and pin letters, EDO-22 contours, her classes (stock / foil / bare die), the chip-creature mascots,
her packages as buildings (DIP-40, PLL-44, TSSOP-56, LFBGA-2048 tower, ORIGO monolith), her ontogeny on the plaza, her
finishes (holo foil, deboss, hubs), Ssang, Folklore Duel (NoNukes), her 6502 cartridges, Pact Forge (her pact puzzle and
Wheatstone balance), the 528-skill codex, the reaction-cascade view, the LAU hypotrochoid sigil, her Verlet bond wires.

## Findings, each with a proposal

### 1. Her eight TAXON basins are eight classic mind games (hers) → "The Eight Basins"

`TSVOS_TYPE_TASK_DOUBLE_ARRAY_ARCHITECTURE.md` §10 and §15, `TSVOS_PACKAGING_TIERS…BOOK.md` §4: a rotor picks a CLASS
(her Akiko layers L4–L9) then a TAXON basin (0–7); 6 × 8 = 48 variants; the leaf's inventory ID is 225 + basin. Each
basin is named, carries a kingdom, an Ogham letter, a "BaryonMotion" and one classic experiment:

| Basin | Name | Her experiment | Kingdom (her #236–243) | Ogham | Her BaryonMotion |
|---|---|---|---|---|---|
| 0 | Memory | Wason selection | Machine | Beithe | capillary pedal cling step |
| 1 | Decision | Linda (conjunction) | Machine | Saille | peristaltic grapple pull |
| 2 | Perception | SCOUT framing | Animal | hUatha | saccadic head sweep |
| 3 | Intention | Iowa gambling | Animal | Tinne | septal valve closure |
| 4 | Action | Stroop | Plant | Muin | Coriolis ballistic dash |
| 5 | Reflex | mental rotation | Plant | Straif | trabecular vault |
| 6 | Equilibrium | Tower of Hanoi | Fungal | Ailm | bipedal H-bridge stride |
| 7 | Seal | Prisoner's Dilemma (+ YUE opt-in, PACT) | Insect | Iodhadh | bilateral pact anchor |

**Proposal (ours to build, hers in structure):** eight short trials, one per basin, each a pure deterministic sim like
`MidwaySim` (replayable, seeded by ticket or practice). They live in the package buildings (her CLASS layers: the
TSSOP-56 swap hall, the DIP-40 arcade, the PLL-44 pub, the tower; a basin "terminal" in each). A cleared basin gives her
inventory item (#225 + basin) as a local trophy and unlocks its BaryonMotion as a chip-creature emote. Basin 7 (Seal) is
the one with a real chain move: a two-player Prisoner's Dilemma over the game server where the "opt-in" is her YUE
opt-in, `CHAN.OptIn(address, bool)` (chain, verified live earlier), and stakes are honour-bound and checked from
AFFECTION Transfer logs exactly as `Wager` does now. Cost: about one session per two or three basins.

### 2. The Principia larvae grow with you (hers) → a companion that is your chain record

`principia/` plates 28–35: four larvae bound to QING, GWAT, LAU and YUE, and a guardian crown. Plate 33 (Aurelia-Ephyra,
YUE) prints a life cycle E0 → E1 → E2 → E3 → E4 → E5 (ROM) with counters 64 → 16 → 4 → 2 → 0, "ANKH PACT 0xD700",
"528 SKILL k=16→0". Every plate is drawn as beaded meniscus curves ("drawn purely with S→S_ / S# Bezier + FET Verlet
discharge turtle primitives", her proof).

**Proposal:** every player with a YUE has her YUE-bound larva floating at their chip creature's shoulder. It grows a
stage at real thresholds of `PlayerRecord.reactions` (YUE mints, read from logs, never invented), and is drawn in her
beaded style (a MultiMesh of beads along Verlet curves; one draw call). The other three larvae could follow your LAU
(identity), your QINGs (bars) and GWAT (when deployed). The twelve base Principia specimens (Dionaea… Antikythera) can
appear as rare fauna in their kingdom's quarter. Viewer-independent; scenery except where it reads a count.

### 3. Raven and Eagle: her two moieties (hers) from your own bars (chain) → a side for every player

Her constitutions (`TLINGIT_YEIL_RAVEN_BLACK…`, `TLINGIT_CHAAK_EAGLE_RED…`) and the site's glossary: ■ Raven / Black is
the communal stator (QING, Hypobar), ◆ Eagle / Red the personal rotor (GWAT, Epibar). **Proposal:** a player's moiety is
the side their own totals lean to (Σ Hypobar vs Σ Epibar over `Session.bars`; ties and unread = "—"). Shown on name tags,
the chip creature's trim and the identity card; a daily Dysnomia-wide tally (the game server, or the chain for players
it knows) gives the moieties something to pull for. Rule is ours; the two sides and their meanings are hers.

### 4. Cedar Bog Lake (hers) → fauna that rises and falls

Her HASP/GASP IV proof p. 7: Sun, Plant, Herbivore and Carnivore as chip mascots, with Pritsker's populations; the site
already runs it (`lib/gasp4.js`, /auncient §5d, RKF45). **Proposal:** port `gasp4.js` with a golden (as with the QFN
kernels), run it per territory per DysnomiaTime day from the territory's quarter numbers, and put small chip critters
(blades for plants, a red triangle for carnivores, her look) in the land in those counts. Labelled as her model, never
as chain data.

### 5. Her interactive fiction (hers in form) → a terminal story in the Void

`the_pitchfork_bionika_photopia_interactive_fiction.md`: a Glulx/Glk split-window boot, then seven colour scenes, one per
domain layer (RED map · ORANGE dan · YELLOW sky · GREEN tang · BLUE/INDIGO soeng · VIOLET world), each a room with an
automaton guide (Alley) and an object to EXAMINE. **Proposal:** an original short parser game in that seven-scene shape
on a terminal in the Void (and on the site's /void): each scene teaches one ring of the contracts and can show that
ring's live reads. Original text; her structure and her lore as the source (the title she borrows is someone else's
game, so we don't copy it).

### 6. Her 22 shruti (hers) → the territory's music in 22-EDO

148 mentions of 22-shruti/EDO-22 across the notebook ("22-Shruti stridulation" for basin 7; the HASP pairing of
YAU/SHRUTI with 22-EDO). The game already reads each territory's EDO-22 detent (Waat mod 22) for the contours.
**Proposal:** tune the score (`ScoreLife`) and the rave's synth (`RaveTrack`) to 22 equal divisions of the octave, with
the territory's detent as its tonic. Territory state only; cheap (both are synthesised).

### 7. Smaller, ready now

- **Her four engraving stages** (Froben 3a; hers): the ground's woodcut grain goes keyblock → hatching → cross-hatch →
  rubricated with the development tier. One shader uniform.
- **Each organism's anatomy, bank by bank** (canon `QFN.md` §3; hers; the appendix of the deep intake): label the land's
  four quarters with what lies there ("Velella: N aerated steam intake…"), on the gates and the Inspector.
- **Her seal puzzle** (pick 3 of 9 round an ouroboros; harvest art `fed-seal-puzzle-pick3of9.jpg`): a lock on the
  monolith or a covered room's door.
- **The FET-card ATLAS** (5,790 cards; card n → organism (n − 1) mod 18 + 1; hers): a second deck for Folklore Duel. The
  cards must first be extracted from the book text into a data file (they were parsed once, not saved).
- **Her BaryonMotions** as the chip creatures' emotes (from item 1, even before the basins exist).

## What I'd start with

1. **Moieties + 22-EDO music** (items 3 and 6): one session; both read only what the game already has, and they give
   every player a side and every territory its own tuning.
2. **The Eight Basins, first three** (item 1): Tower of Hanoi (Equilibrium), Stroop (Action) and the Prisoner's Dilemma
   (Seal, two players, her YUE opt-in) in two sessions, with the BaryonMotion emotes.
3. **The YUE larva companion** (item 2): one to two sessions.
4. **Cedar Bog fauna** (item 4) and **the engraving stages** (item 7): one session.
5. **The Seven Colours IF** (item 5): two sessions, game and site together.

For the site, each of these has a natural page: the basins and their records, the larvae on /identity, the moieties'
tally, the Cedar Bog counts per territory, and the IF on /void.

## Cautions

- None of this is chain data unless it reads the chain: basins, larvae stages (except the mint counts they read), fauna
  counts and moieties' rule are ours or hers and labelled so.
- WORLD, WAR, GWAT, VITUS and H2O are not deployed: the GWAT-bound larva and anything on them waits.
- Her files disagree in places (kingdom sets, two 16-pin schemes, safety-gate assignments); where they do, the intake
  notes record which one the site uses, and the same choice holds here.
