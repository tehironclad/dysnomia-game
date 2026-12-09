# Are we building her game? A scorecard and Phase 17 (2026-12-08)

The owner asked: "are we accomplishing any of the goals mentioned? according to marias files there is more to this game
than just a DoD style of game … we need to really break it down and implement".

This note checks the game against what Maria herself said Dysnomia's games are. Sources: the design spine
(`DESIGN_SPINE_2026-12-07.md`), `RESEARCH_LAU_AND_GAME_2026-12-05.md`, LEARNINGS §25, and her threads read again today,
including the newest ("Showtime", 2–8 Dec; "here it is", 1 Dec). Tags as before: **her words**, **her AI** (assistant
output she forwarded), **ours**, **chain**.

## 1. The honest answer

Partly. Phase 13 built the spine from her files: the turn in seven parts, the town of rooms, the journey, the deck that
is your bars, the wagon, the Iris/Thistle/Report Card, the party. Phases 15 and 16 were polish and retention (alerts,
meetings, seasons, golf lanes, weather). They made the world better to be in. They did not add any more of her forms.

Her own words name five kinds of game. Two of them only exist in the game as side cabinets or link-outs. One of them,
the typed-verb world with items, exists in a single room (the Void terminal):

| Her form (her words) | Where it stands in the game | Verdict |
|---|---|---|
| **A game platform** that hosts many titles ("System0 … 46 titles", "Open Source XBOX/Playstation/Neo-Geo platform") | The console (WP 17.5, LEARNINGS §106): every game in the town in one library, drawn as cartridges in slots: where it lives in this QING, what it costs, and Go walks you there (Esc menu, `/games`, the front door's GAMES door). | done |
| **Cards**, the first thing she asked for ("the most basic and general 'cards' game … launch it on chain quickly"; "the 'cards' themselves are just any {json}"; "a card for each lp partner with NoNukes") | Bars Duel (your bars as a deck, vs. the house, and since WP 17.4 between two players over the game server), Folklore Duel (the NoNukes partners), the ATLAS Duel. A deck goes on chain as one room line, `🃏 deck {json}`, checked against YUE.Bar at its block. | done |
| **Text adventures and MUD rooms**, with items ("inventory items wanna be minted and transformed in-game via interactive prompts … > TAKE RECEPTACLE, PICK_UP WITH"; her WorldController's rooms, `zmachine.html` beside a live chat feed) | The Void's parser story, the Nothing's typed steps, the "/" and ">" verbs. Your pack (WP 17.1: `> i`, `> put 5 fornax in lau`, each move opening its checked panel) and rooms you can search (WP 17.2: `/look`, `/exits`, `/who`, her 14 verbs on the town's objects, her 12 cels a town). Objects inside the places: WP 18.4. | **built** |
| **Her own 3D games are bear games**: `teddy_bear_tournament_3d.html` (an arena tournament of bears) | Players are her bears (LEARNINGS §51) and the Court seats her five. Her arena is a room of the town (17.3, LEARNINGS §104): up to eight bears, the bars here at one block, the hash, a room line anyone replays. | done |
| **A map of cells claimed through contracts** (WORLD, at launch) | The war table, cell reader and lattice are prepared and wait on the deployer (Phase 14). | ready, not live |
| **A curriculum, a manner of speaking, a record** ("Iris, Thistle, Or Report Card") | F9 report card (Phase 13.4). | done |
| **The seven-part turn** (axle, body, rim, tire, engine, fire, write-back) | The turn strip over every write (Phase 13.5). | done |
| **The wagon** (msr, mrt, mtr, rsm as axle, body, rim, tire) | The wagon and its repair shop (13.2, 16.1). | done |

## 2. New in her threads since the spine (read 2026-12-08)

Almost everything since 1 Dec is about her printing and hardware work (Interpress, Mylar laminates, Napier multipliers,
book binding). Under LEARNINGS §25 that is "hers, not ours". The game should ignore it, and should never act on the
exploit and surveillance claims in the same thread. Three lines touch the game:

- 2 Dec, **her words**: "imagine money you could print, scan and use but it would always be subtly unique because of
  the specific qfns you choose to use … it's like ethereum wallet technology but for PAPER MONEY". The game can only
  take the harmless half of this: a printable plate of your own specimen, unique to you. It must never be money, and
  never anything that holds a key.
- 6 Dec, **her words**: "the 'currency' 'token' of Interpress is called DAWG". No such token is known on chain. It is
  not for the game.
- 8 Dec, **her words**: "gravity is when you post on a gwat the effects depend on which soeng you use". GWAT is not
  deployed. This goes on the watch list for WORLD/WAR. Read against the contract: the effects come out of the fixed SOENG
  chain (`Gwat(qing, lin)` → `WAR.Faa`), so "which soeng" means which inputs you bring (your Soul, which QING); nobody picks
  one (LEARNINGS §25).

## 3. Phase 17: her forms, played

Each work package takes one of her forms from "a cabinet" to "a way to play the whole game". The house rules still
apply:

- pure rules with tests first;
- no chain-shaped invention;
- every write is simulate → sign → receipt → re-read;
- take a third party's mechanism, never its name.

1. **17.1 Your pack: items you hold, moved by typed verbs.** Her "inventory items … transformed in-game via interactive
   prompts".
   - The pack is what you really hold (chain), read from the same `PlayerState` as the holdings panel. The tokens on your
     wallet, LAU and YUE are its items, each with where it lies and the block it was read at.
   - Your finds from play (basin trophies, Specimen Book finds, fair prizes) are labelled "this computer", never chain.
   - Typed lines are parsed by one pure parser:
     - `i`
     - `x fornax`
     - `put 1.5 fornax in lau`
     - `take all fornax from lau`
     - `drop 1 fornax in yue`
   - A transform never signs from text. It opens the same checked panel (Check → Sign), preset to the parsed amount and
     direction. The YUE stays one-way, and the panel still asks twice.
2. **17.2 Rooms you can search** (her discovery, `docs/RESEARCH_VIDEOS_2026-12-08.md` §1, §3). Her MUD rooms:
   - `look` describes the room from its real state (who is here per the server, its board, its bars, its weather).
     `exits` lists the doors and `who` lists the players. Each line carries its source.
   - Objects carry her verb masks (from her 14 verbs) and an EDO-22 note on hover. They play two ways, by pointing or by
     typing.
   - What you haven't examined is faintly lit. There is a 12-item collection per town, and finds go into the pack.
   - Your bear is the voice (her Teddy Bear Is Mind): it says only what a read backs, and a line with no fact behind it
     is never shown.
3. **17.3 Her tournament.** Her bear arena:
   - Up to eight bears enter a bracket in a QING: players present, or her five Court bears as the house.
   - Each round is settled by bar cards (the Bars Duel rule) and tie-broken by the block hash.
   - The bracket is posted as room lines and replayable by anyone.
   - The arena is a room of the town.
4. **17.4 Cards across the table.** A Bars Duel between two players over the game server (`NetMatch`, honour-bound as
   pool is). A deck can also be posted as one room line, her "any {json}" card. Anyone can check it against
   `YUE.Bar` at its block.
5. **17.5 The console.** Her platform as one library: every game in the town, in one menu, with where it lives and what
   it costs. Starting a game walks you there. The front door gets a "Games" door.
6. **17.6 Your printed plate.** Her 2 Dec idea, kept to a keepsake: print your LAU's specimen card (her plate, your Shio,
   Rod and Cone) as a high-resolution PNG. It is unique because your QFNs are. It is not money, carries no key and no
   claim, and is labelled with the block it was drawn from. From her videos (§4): its finishes (foil or stock, the lit
   pins) come only from chain state, and it ends in her colophon: block, checks passed of 8, and a seal. The seal is
   ours: the SHA-256 of the exact values read and their block, which anyone can recompute. Your name, drawn (17.8), is
   on it. The plate prints as one page.
7. **17.7 WORLD cells.** At launch (Phase 14 is ready). Her GWAT "gravity by soeng" line goes on the watch list.

8. **17.8 Your name, drawn.** Her Organic QFN blueprint (§4): your LAU's Username, as read from the chain, drawn as her
   S# turtle plate. The letters' strokes become a METAFONT-style path with her six transform parameters, shear 0
   (t_xy = t_yx = 0) and `tension 22/10`. A Frenet–Serret turtle walks it in 3D in exactly 2,352 vertices (her 6 stalks
   × 392). It is stored as curvature and torsion plus its first frame, and redrawn from them losslessly (the
   fundamental theorem of space curves; a test does the round trip). It is shown on the identity card and on your
   printed plate, and her turtle walks it. Unread name: no drawing.
9. **17.9 Her combined case at the Bog.** Her GASP IV loop (performance measures → system description → design
   alternatives → assessment), played at the Bog's Sun station. You set the alternatives yourself: a time event (the
   STOCK period, T + DT) and a state event (the SPRAY threshold, found by KROSS bisection). The real `Gasp4` runs her
   Cedar Bog model; you read the measures and her GPLOT trace with its event counts, then revise. It is her model,
   labelled hers, and needs no chain.
10. **17.10 The Post Office's windows.** Her M/G/1 → M/G/3 ("mean wait ~3.4 s → 0.095 s"). JOE's window is the queue
    of your room lines. When `ChatOutbox` batches several lines into one Multicall3 transaction, two more windows open.
    Each letter shows its measured wait from signing to receipt, and the hall shows the mean, as in her comparison. The
    receipts are the chain's; the moment you signed is this computer's, and is labelled so.

Order: 17.1 first, because it is the form she described most often, and it gives the typed line real work. Then 17.2,
which the whole channel and her notebook back best (rooms, verbs, the bear's voice). Then the other video forms: 17.8
(your name, drawn), 17.9 (the Bog's case), 17.10 (the windows). Then 17.3 and 17.4 (the cards between people), 17.5 (as
cartridges), and 17.6, which carries 17.8's drawing.

## 4. Her videos (the notes in `entropy-ai-pulse/sources/maria/videos/`, read 2026-12-08)

There are seven AI-made explainers from her channel 靈脅用: the Auncient Ecosystem, the QFN-Talmud Engine, HASP/GASP IV
(the reproduction and the proof), the Auncient HASP GASP proof, 3-Tier Rhabdology, and the Organic QFN Blueprint (the
owner's brief, saved as `brief-organic-qfn-blueprint.md`). The slides are the reliable part; the narration is hype.
Every `brief-*` copy except `brief-auncient-ecosystem.md` is byte-identical to its full note.

**What they show.** These first seven are about her simulation and drawing stack. The whole channel (19 videos, read
the same day: `docs/RESEARCH_VIDEOS_2026-12-08.md`) puts interactive fiction at the centre: her rooms, verbs, inventory
and the bear's voice. That backs 17.1 and 17.2 directly. What these seven ask of the game:

| Her form, in the videos | Where | In the game |
|---|---|---|
| The GASP IV loop, its time and state events, the GPLOT trace with event counts | Auncient Ecosystem :385–389; Repro Proof :155–176 | built: `BogCase` + `BogCasePanel` at the Sun station run the real `Gasp4` with her events and draw her GPLOT (**17.9**) |
| The Cedar Bog state: Sun, Plant, Herbivore, Carnivore, Organic, Ooze | Repro Proof :195–210 | built: `CedarBog`, `BogFauna`, `BogKeeper` |
| The Post Office queue with JOE (NNQ=7); M/G/1 → M/G/3 | Repro Proof :223–229; HASP GASP proof :35, :170–180 | built: `LedgerPlace`'s queue; `PostWindows` opens the side windows for a batch and shows each letter's measured wait and the means beside hers (**17.10**) |
| "Same engine runs both" (the lake and the queue) | HASP GASP proof :170 | after 17.9 and 17.10: one board showing both |
| Her six organisms and their shapes; the four Akiko/4 slopes | Auncient Ecosystem :104–107, :206–213 | built: `OrganismSignature`, `Qingdom`, LEARNINGS §37 |
| Finishes (holo, platinum, gold, ruby foil, wax, dichroic) as "a verifiable one-to-one reflection of the digital state" | Auncient Ecosystem :157–182 | built: `qfn_plate.gdshaderinc`, `OrganismClass`; the printed page's laminate rules and lit pins come only from the read (**17.6**, `PlatePage`) |
| The colophon: volume, checks, "Qed.", seal | Talmud :126–127 | built: the printed plate's colophon (block, checks passed of 8, the seal = SHA-256 of the read as text, "Qed."; **17.6**, `PrintedPlate`) |
| A nine-pillar status grid, all PASS | Talmud :94 | partly: the eight `QfnReactor` checks on `IdentityCard` |
| HASP I: no title bars, five verbs only; the Cranchiid guards the output | HASP Reproduction :36–38 | partly: `FictionPanel`, `RoomVerbs` → **17.2** |
| Your Operator's name drawn by a Frenet–Serret turtle: shear 0, tension 22/10, 2,352 vertices, invertible | Organic QFN Blueprint parts 4–5 | built: `NameTurtle` on the identity card (**17.8**) |
| Relief letters (sapphire, obsidian, gold; a single closed contour) | Rhabdology :21–26, :169 | your name's plate only (`NameTurtleTile`, 17.8); elsewhere flat labels |
| The 0x96 seam (ZHOU 0x09 / YAU 0x06) | HASP Reproduction :45, :145 | partly: `Moiety`, the Polarize check |
| "8 Demon Tibet" syncing the turtle, with the Antikythera's gears | Organic QFN Blueprint part 4 | built: her eight Srung-ma (`RimGuardians`) and her Antikythera. Reading "Demon Tibet" as the Srung-ma is ours |

**Her notebook answers the blueprint's open questions:**
- **Six parameters:** "every METAFONT 2D affine `transform` has exactly 6 parameters (t_x, t_y, t_xx, t_xy, t_yx, t_yy)
  with strictly 0 shear (t_xy = t_yx = 0)" (`tsfi2-notebook/sources/qfn_documentation/QFN.md:172`).
- **Tension:** "`draw z1 .. tension 22/10 .. z2 …`" is METAFONT's tension 2.2 (valid: at least 3/4), and her
  "Mach 22/10" ties it to EDO-22 (the same line).
- **2,352 vertices:** "6 LIVRPS Stalks x 392 Cells = 2,352 Desktop Turtle Vertices" (Vol 11 :278), the S# plates
  (S, S′, S″).
- **The round trip:** "every S# … Turtle Graphics illustration … is losslessly invertible" by the fundamental theorem
  of space curves (Vol 4 §16.3).
- **The "digestive tract":** Knuth's own anatomy of TeX (eyes and mouth, gullet, stomach, output), mapped onto her
  pins (QFN.md, the same section).

**Not for the game:**
- Her printing and hardware: foils and wax as physical work, the drain in mJ, AVX-512 throughput, fabrication.
- Performance and security claims: SipHash rates, "zero pixel errors", replay-attack lines, the unlabelled 0.995.
- The Talmud video's "swap that zeroes out obligations": it would fake a chain effect.
- Rulings of religious law (Hillel/Shammai, Rashi/Ramban): never a game mechanic. If anything, only the shape, two
  readings side by side.
