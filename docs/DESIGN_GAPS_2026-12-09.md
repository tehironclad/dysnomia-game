# What the game still misses: her files read again (2026-12-09)

The owner asked for one more pass over everything of hers we hold (the video notes and the new Whisper
translations, the QFN books, the Auncient files, the tsfi2 notebook, her emails) for what the game still lacks in
gameplay, the chain, Dysnomia and design. Seven readers went through it in parallel:

| Reader | What it read |
|---|---|
| notebook | the tsfi2 notebook outside the TSVOS books: her interactive fiction, her harvest's C files, lore, periodicals |
| tsvos | the fourteen TSVOS volumes and the technical specs |
| qfn-books | *The QFNs Book* I–III (prose and all 5,790 card identifiers) and her Principia plates |
| auncient | the Auncient folios, atlases and proofs (rendered where the text was thin) |
| videos | her channel's notes (both readings: the captions and the Whisper translations) and her machine page |
| emails | her emails, read-only; design and contract content only |
| chain | every deployed contract's functions and events, against what the game and the site call (§2b) |

Every "the game has nothing" below was checked by a search of `scripts/` and `docs/`. The top items' quotes were
checked again in her files before they went in here; where a reader over-claimed, §6 says so. Hers vs ours is
marked throughout, as always. Nothing here changes the truth contract: unread is "—", a write is simulate → sign →
receipt → re-read, WORLD/WAR/GWAT/VITUS/H2O are not deployed.

**News that bears on all of it:** on 9 Dec 2026 she deleted her YouTube channel and her Google AI. The copies in
`entropy-ai-pulse/sources/maria/videos/` (the notes, the slides, the Whisper translations) may now be the only ones.
Links to her channel in our docs may stop working.

## 1. What several readers found on their own

These came up from different files, by readers who did not see each other's work. They are the strongest signals.

- **Her instruments.** The tsvos reader found her Doncamatic sequencer's eight tracks carry exactly the names of
  the game's eight Srung-ma, with an exact 16-step grid (TSVOS Vol. 4:197–204, "Track 0 (#244 Gzhi-rtsa) :
  [X][.][X][.]…"). Each track names its tube voice: TUP, TUN, DUG, DUS. The qfn-books reader found the same four
  as her Organon's four voices (Vol. III:27186–27245: TUP a windchest, TUN a siphon with Vox Humana, DUG ring
  modulation, DUS a Plein Jeu coupler on EDO-22). The auncient reader found her Bessel roots for drums and bells
  (Bern 1606 specimen:95, J0 2.4048, 5.5201, 8.6537; J1 3.8317, 7.0156, 10.1735). RESEARCH_UNIQUE §8 asked for her
  instruments on 12-06; none is built. One WP now covers all three: **20.3**.
- **Praxis → Poiesis → Odoiporikon.** Her three gates of a word's journey (her root prompt in the notebook, :96–98;
  the "Mariner" narration; machine.html:157 "return from 40 stations"). The notebook reader proposed a word book,
  the videos reader a search of the room's history. Her "40 stations" are 8 taxons × 5 classes (root prompt :98),
  which answers an open question in the machine intake. **20.7**.
- **Life by your contracts.** Her Principia plates 28–35 (a creature per contract, each with E0…E5), her instar
  ladder (Vol. 3:322–324: L1–L4 the four holdings, L5 chrysalis on RING.Eta(), L6 imago on META.Beat), her molt
  ratio 1.26× (Vol. 13:139), her mineral cabinet (Vol. 9:274–277: selenite LAU, zinc vitriol YUE, copper vitriol
  QING, iron vitriol GWAT). Only plate 33 (the larva) is built. **20.8**.
- **Who may move your YUE.** The tsvos reader from her books (Vol. 2:367), the emails reader from her March 2025
  CHAN draft and her June 2026 release ("all user rights begin exclusively upon explicit opt-in"). Both checked it
  on chain: `CHAN.OptIn`/`OptedIn` are deployed and the game reads neither. **20.1**.
- **Reading the machine itself.** Three readers, three of her texts, one idea: the chain's own structure as a
  place. The descent VOID → SIU → YANG → YAU → ZHOU → ZHENG → YI → SHIO → SHA (Vol. 5:67–68), the six fixed
  numbers of her reactions library (her email of 20 Feb 2025: "data that could be displayed in relation to any LAU
  token"), and striking your own Rod and Cone with SHA.React as a read. **20.6**.
- **The bear.** The videos reader (her bear wakes, traces "the Lisijo envelope", tilts its head eight degrees), the
  emails reader ("the synthesizer projects through your LAU as a lissajous", her "Teddy Bear 303"). **20.4**.
- **Her interactive fiction.** Alley talks back (her IF text :182–185), the Pitchfork as a puzzle, SAVE and
  RESTORE with a seal (her Glulx folio :262). **20.5**.

## 2. The chain: live calls the game does not make

All read-only unless marked. New selectors go into `Contracts.SELECTORS` and `tests/golden/selectors.json`.

| What | Where it lives | Checked | The game today | Proposal |
|---|---|---|---|---|
| `CHAN.OptIn(address,bool)`, `OptedIn(address,address)` | site `data/contract-guide/identity.js:970–990`; her Vol. 2:367 | deployed (fcfcea45, d70d37e6, block 28,261,548) | a comment in `basin_pact.gd:4` | **20.1** "Keys to your YUE": who may draw from your YUE, read at one block; opt out only |
| `CHAN.TransferYue`, `LAU.addOwner`, `renounceOwnership` | site `apps/transfer.html` (the four steps) | deployed | nothing | stays on the site (§2b: irreversible; the readers disagreed) |
| Room lines of every QING (`TOPIC_ROOM_CHAT`, no address filter) | her email of 28 Feb 2025: "one event monitor" | — | every scan passes a room list (`alerts.gd:351,551`, `away_read.gd:200`, `chat_log.gd:139,168`) | **20.2** The Wire |
| VOID.Nu() … SHIO.Rod(): the eight-hop descent | her Vol. 5:67–68; site `data/rings.js:52` (read live there) | site reads them | `dysnomia_rings.gd` names rings, reads no hop | **20.6** eight landings under the Void |
| COREREACTIONSLIB `0x8704…cCc4`: BLACK, HYUN, SHUTTER, BRIGHTNESS, HUE, WHITE | her email 20 Feb 2025; site `core.js:2092` | live, fixed (BLACK 235,517,540,188,641 … same at 25.69M and 28.26M) | not in `Contracts` | **20.6** her six reactor lights in the Void |
| `SHA.React(uint64 Pi, uint64 Theta)` as an `eth_call` | site `core.js:786–792` (Eta = Pi^Channel mod Theta, Kappa = Pi^Theta mod Channel) | — | only QI/MAI reacts known | **20.6** strike your Rod and Cone; **never sent** (a sent React mints to the SHA, not to you) |
| QING `Withdrawal(uint64 Soul, uint64 Aura, address Token, uint256 amount)` and `QING.Withdraw` | site `abis/all.js:429`; her email 27 Feb 2025 ("you will be able to Withdraw() the cover charges") | not checked whether any QING ever emitted one | only WPLS's Withdrawal known | **20.10** the till: past withdrawals from logs on the town board; Withdraw in the Venue panel only when a simulate from the wallet passes |
| Reads at a past block ("as of block N") | her folio 113:678 "As-Of … Rewind" | the node serves archive state (LEARNINGS) | single-block reads exist; no stepping | backlog |

### 2b. From the chain reader's survey

The chain reader matched every deployed contract's dispatcher against the site's ABI and the game's selectors: of 308
functions, 77 are used by the game, 104 by the site only, 115 by nobody, and 12 are listed in `Contracts` but never
called. All figures below are its read-only calls near block 28,261,486 (gas in PLS at that day's price, which moves).

| What | Live | The game today | Proposal |
|---|---|---|---|
| `MAP.New(address Integrative)` (0xddb59200): found your LAU's own QING, "[token name] QING", its caller its staff | simulated OK for a LAU without one (~3.64M gas); on a LAU that has one it reverts `QingAlreadyExists(address token, address qing)` (0xc0136ba1) naming it, so an `eth_call` is a free lookup; 50 of 57 known players' LAUs have one | nothing ("a QING of your own" is a Su bar) | **20.13** "Your LAU's QING" on the identity card; "Found it" (simulate → sign → receipt → `NewQing` → registry → re-read); then `DO.Take` and the founder's venue open |
| Your SHIO's own lines: `LogEvent(uint64,uint64,string)` emitted by `LAU.On().Shio` ("Added to Yi.Nu", "Cone Installed In Zheng Sigma", "Username set to …", "Left Play", "Alias[…] set to …", "Withdraw Of …"); `SHIO.Log(Soul, Aura, line)` (0xdaeee482, ~33k gas) | read on a sample SHIO | the topic is read only from Fomalhaute (the Void's chat) | **20.14** your journal: every line your contracts wrote about you, from the LAU's birth block, each with block and tx; "write a line" (public, said before signing) |
| `CHO.GetAddressBySoul(uint64)` (0x60844f9d, view) | Soul → wallet resolved | speakers keyed by name and Soul; a wallet only for known players | **20.15** who spoke, exactly: tap a speaker for wallet, LAU, organism and tower; `GetUserBySoul` only ever as a call (it rewrites Entropy) |
| Her system tokens in your wallet (YI, MATH, CHAN, CHEON, VOID…); each answers `GetMarketRate(AFFECTION)` = 1e18 and `Redeem` simulates 1 → 1 Ⓐ | across 20 players: YI 33,455, MATH 117,932, CHAN 32,279… | the pack shows nine tokens | **20.15** the pack lists them at the same block, "from her contracts"; any Redeem through the holdings panel, warning that Fornax, Fomalhaute and Tethys are wagon wheels; never worded as cashing out |
| `LAU.Alias(address, string)` / `Alias(address)` (0xed70e46c; `AliasNotFound` 0x5f2c73e5) | ~232k gas | aliases are local only (`token_alias.gd`) | **20.15** "keep this name on my LAU" (public, simulated); the game names a token by your on-chain alias first |
| libStrings `RandomAcronym(uint8)` (0x7dbbd60f) and `CheckAcronym(string, string)` (0x01158b0c) | as a call at a pinned block every player gets the same letters ("IJZ" at one block, "GJJ" the next); `CheckAcronym("DYS", "dancing yellow stars")` = true | nothing | **20.16** her acronym game in the room: the letters read at a named block, answers as `🔤 nym <block> <phrase>` lines, every client refereeing with her `CheckAcronym` |
| QING `Withdrawal` logs | 173 across the QINGs (51,520 Ⓐ out of one at block 27,510,545) | not read | **20.10** (above) |
| `QING.Chat(address LAU, string)` sent straight to the QING | ~186k gas vs ~897k through `CHOA.Chat`; no CHOA → YUE transfer, so the bars do not grow and MoveLog/Thistle would not count it | posts only through CHOA | backlog, with care: a "say it cheaper" mode that says plainly the bars won't grow; one per transaction until a simulation shows Multicall keeps the speaker |
| `YI.React(Bao, uint64 Pi)` (0xcb4157bd) | free as a call; as a tx it mints on the SHIO, Rod and Cone | nothing | **20.6** with the strings: "ask your reactor" at the head block (Omega mod 22 on EDO-22, ours) |
| `AFFECTION.View()` (48 words) | — | unused (a comment in `contracts.gd` says otherwise: SHA's `View()` is the one used) | backlog: the pub's dial before and after a drink, at the receipt's block |
| `RING.Eta()` (from = wallet) | listed, never called | — | WalletDiagnosis: "why Beat fails" from its four answers; and 20.8's chrysalis |

**One correction to the readers:** the site's contract guide names `OptedIn`'s first argument `Wallet`; the site's
identity page and its intake say the YUE. Checked live: for the opt-in at block 27,566,791, `OptedIn(origin,
contract)` is false and `OptedIn(yue, contract)` is true. It takes the YUE. Of the 126 opt-ins ever logged, 73 name
CHEON.

**Two readers disagree on moving a LAU to a new wallet.** The emails reader proposed the site's four steps
(addOwner → TransferYue → CHO.Enter → renounceOwnership); the chain reader put `TransferYue` on its "do not" list (it
hands a YUE away for good). The game will not do it: the site's transfer page already does, with every step simulated
and the irreversible ones marked. 20.1 is opt-out only.

**Housekeeping:** the territory snapshot is missing recent LAU QINGs ("Everest92 QING" among them): rerun
`update_snapshot.gd`. Add `QingAlreadyExists`, `AliasNotFound` and `MinimumLength3` to `Contracts.ERRORS`.

## 3. Gameplay

Ranked by what they give players. Each line: what it is · hers · effort.

1. **The Wire** (20.2): the front door's "TALKING NOW" (QING, lines, last block; click warps), from one log read
   over every room, keeping only emitters in the registry (anyone can emit the same event). Explore and the
   radar's DYSNOMIA mode use it when no game server answers. Hers: the wish. S–M.
2. **Your bear wakes** (20.4): on arrival its paw traces its own YI Lissajous (from `LauEvolution`'s registers at
   the block already read) while three EDO-22 notes sound and the nearby search motes flash nearest first ("maps
   the room by sound"); it tilts its head eight degrees toward the nearest unread thing; other players' bears play
   their own figure when they arrive (you learn friends by ear); a "pat" emote. Unread registers: one plain tone, no
   curve. The bear acts her lines, never speaks her poetry. Hers: the waking, the envelope, the tilt. M.
3. **Seven Colours, v2** (20.5): `ASK ALLEY ABOUT <noun>` (her HermitActorState → InConversationState; topics are
   the room's objects and the terminal's read facts, each quoted with its block or "—"); Alley follows you until BYE;
   the frame brightens a seventh a scene (her 115000 → 805000 duty). The Pitchfork (her three prongs: below, equal,
   above the pivot) sorts your own `BarDeck` cards. SAVE writes the moves with a SHA-256 seal; RESTORE refuses a
   broken seal. The site's `lib/seven-colours.js` changes first, then the port and its golden. M.
4. **Seek** (20.7): `> seek <word>`: Praxis lights the shaft while the room's history is read in `eth_getLogs`
   chunks (no batches); Poiesis opens a petal of her 64 for each line found (speaker, block, tx); Odoiporikon
   carries one line back up 40 landings (8 × 5, hers; the drawing ours), to quote as a new room line (the full
   write path) or keep in the pack. Nothing found: "no line says 'X' in blocks A–B"; partial: "searched A–B; the rest
   —". A word book alongside: words caught from real room lines, written in your own posted line (counted at its
   receipt), carried to another QING; "this computer". M–L.
5. **The town's post** (20.10): a wall of her 704 boxes in the post office (her "704 Boxes", repro proof :818);
   yours (wallet mod 704, ours) glows when the away card or alerts hold something for you; Use opens them there,
   each letter with its block. Unread: dark and "—", never "empty". With the owner's till (§2). S–M.
6. **Three of you, one errand** (20.11): with a party of three in a town, three roles (find the key among the cels,
   open a locked thing indoors, walk a four-stop timed route); each undo touches only your own steps (her "undo
   isolated", repro proof :1101, :1124); progress goes over the server as op names only. And her rule from 11 Nov
   2026 ("pick stuff up in one room and put it down in another"): `> put cel 3 here` leaves the find where you stand,
   on this computer, with an optional free `📦 left …` line. Reward: a book page and a party note. M.
7. **The ATLAS's own suits** (20.9): her identifier grammar (Vol. I:159) gives each of the 5,790 cards a duality
   D1–D7 (her seven engines, ~827 each), a verb (CAR 917, CDR 518, CONS 528, EVAL 940, APPLY 512, QUOTE 902, LAMBDA
   530, DEFUN 943), one of four guardians (Scheuchzer's lamps) and a half (Zorse 'a' or Turtle 'd', 2,895 each).
   `fet_atlas.json` keeps none of it. Suits = her engines, home suit = the land's engine (`EngineSim`); verbs become
   actions (QUOTE freezes a round, CAR/CDR pick stator or rotor, CONS pairs); the halves make two-player decks. M.
8. **Backlog, gameplay** (each sound, none urgent): Ssang for two (her Zorse 30 'a' vs Turtle 32 'd', Vol. I:319–335;
   S hot-seat first); her six thinkers' toys (a ball thrown on the carousel curves in your seat's frame; a cycloid
   bowl where every marble arrives together; machine.html's corrected attributions; M); the Cedar Bog's 999 days
   (Play / Pause / Seek to her six frames D000…D999 and her six-part pyramid, labelled "her model, day N"; S–M); a
   QING's motto (`📜 motto` / `📜 aye <tx>`, replaced only by strictly more backing LAUs AND strictly more of their
   Hypobar here, the old one kept as "stood from block A to B"; her two-measure rule and tombstone, none of her ruling
   names; M); keeping lamps (eight acts, each lit by the block of your last one, fading, no penalty; her eight care
   registers; M); a stop of the day from her 81 (DailySeed mod 81, her organism pair, stamped by arriving at a QING
   of either; M); "Print my journey" as panel pages (her chapter designer; M); growl lessons at the Court (shape a
   synth to your bear's curve; her Growl Teacher; M); a breeding table as a keepsake (her `dna_breeder.html`
   crossover, two read bears, seeded by a named block hash, never a token; M); a three-question key in the Specimen
   Book (her dichotomous key, [000]…[111]; S–M).

## 4. Dysnomia: her world, made real

1. **Her instruments, voiced** (20.3): at the Core each awake Srung-ma plays its own row of her grid; the 16 steps
   are the 16 pads and a step sounds only if its pad is lit (the levels already read for waking); a sleeping guardian
   is silent; unread: silence and "—". Its voice is its tube (TUP/TUN/DUG/DUS) synthesised as her Organon describes;
   the Beat's kick becomes a kettle drum on her J0 ratios (1 : 2.295 : 3.598), a cymbal on J1 (1 : 1.831 : 2.655),
   tuned to the land's EDO-22 detent; her Plein Jeu sounds at the Heart on a confirmed Beat. Hers: the rows, names,
   voices, roots. Ours: the synthesis, tempo, pad gating. M.
2. **The descent and the machine's own numbers** (20.6): the Void's lift goes on below the MONIAC deck to eight
   landings; each is one `eth_call` made on arrival (the block pinned at the first), its plaque the contract's name,
   the address read and what it makes; a failed hop shows "—" and the lift stops there. Beside it, her six reactor
   lights as a six-swatch plate (numbers → colours ours, said so), and a pair of strings: strike your LAU's Rod or
   Cone with Pi (the head block's number, or typed), read `SHA.React(Pi, Theta)` as a call, ring the two answers as
   EDO-22 notes. S–M.
3. **Life by your contracts** (20.8): first the wagon (her instar ladder: each sound wheel moults the insect a stage,
   its shell × 1.26; cracked = a split shell; grey = an outline; chrysalis when `RING.Eta()` answers with from =
   wallet; imago when a Beat is proven by its receipt; she names Eris where the game's fourth holding is qZů: say
   so). Then the brood: a companion per contract you hold, from plates 28–35, its stage from a real read (thresholds
   ours), the GWAT dragonfly dark and "not deployed", the crown only when every read member is at E5; unread = no
   stage, never E0. Her mineral cabinet's first three drawers light from your LAU, YUE and first bar; the fourth says
   "GWAT not deployed". M then L.
4. **Small truths** (20.12): her four red foils' morphology lines and home banks on `QfnAnatomy` (§6); her six stage
   names beside the six lines (done in 19.1); this land's hexagram ball lit among the plaza's 64 (her "each of the 64
   micro-balls maps 1-to-1 to a canonical YI Hexagram", Vol. I:~1669); a faint planetary ring round a Capital's Heart
   (her Stage VI); the shruti names on the EDO strip (her Vol. 6:350–355, proposed 12-06, unbuilt); her Velella's
   four pads by name on the package's slopes (Umbo Hinge, Pallial Meniscus, Adductor Myostracum, Ventral Commissure;
   the order is our reading of her table, said so). S each.
5. **Backlog, Dysnomia:** the Whirlwind core plane at the tower's foot, written by each head block (XOR, only the
   changed cores flip; her four stations; Vol. III:26877–26948; RESEARCH_UNIQUE §7, still unbuilt; M); the spider
   that spins each Antikythera wheel's web after a crank (her eight webs pair with the wheels Բ…Թ, Vol. 6:142–149;
   the web's reach = that wheel's number mod its teeth; S); every verified act running as a light to its bank's pads
   (her "every action … is the physical signal of the machine"; the act→bank mapping ours; S–M); her seven engines'
   driven machines and the sealed garden that grows a word and a metal per engine run (Vol. I:1844, Vol. III:26719;
   M); live and dead syllables (her live segments flow, her dead ones snap on a real event; 9 of 18 have her
   syllables; M); the Principia vivarium (her 20 specimens; L); qTRSI's town (`0x0448…7428`, the only real QING her
   books name, Vol. I:2886) with demoscene copper bars, territory state only (S); her Kircher plumb bob (S–M); your
   LAU's QINGs as budding fronds on the identity card (M).

## 5. Design: look and sound

- **Done right, still thin:** her relief letters are on your name's tile only; the town's name over the Core and its
  sign are flat. Her `TurtleFont` strokes extruded, one material per QING from its laminate (never from rank). M.
- **Failure you can see:** when a simulate reverts, a disk stack beside Scheuchzer's lamps swings its arm back and
  spins its platters backward; the turn strip reads "nothing signed" (her "recovery is the time machine of the
  hardware"). S.
- **Her wagon, built:** her parts list (folio 113:674: body, axle, two handles, rims, tyres) as a 3-D wagon at the
  pad; handle 1 lights on the turn strip's "fire", handle 2 on "write-back" (her email of 7 Nov 2026). Pairs with
  20.8. M.
- **Machines behind doors for newcomers:** her "the normal user never sees the antikythera or the moniac" (17 Nov
  2026): the Void's glass machines open after `FirstHour`. S.
- **Scripts as written:** per-script minimum sizes and Mongolian names upright on the banners (her July 2025 notes). S.
- **Photo mode's painter's kit:** her five tools and six inks (Vol. 10:190–196, with their hex colours), named in
  plain words. M.
- **Chat:** her pipe colours `|00`–`|15` (QFN.md:261) in the dock, never on lines with a system glyph (✓ 🎪 🎁 📅). S.
- **Sound, smaller:** a resonant "303" line in the rave on EDO-22 (her "Teddy Bear 303"); her room tone (432 +
  ((Waat ⊕ Entropy ⊕ Cover)/32) mod 1760 Hz, labelled hers); her damped spring for the towers' pulse; a skippable
  ten-second intro of our own (her "leet cracktro").
- **Plaza life:** visitors with her six temperaments around real points of interest (a fresh room line's echo, a
  meeting beacon, a crater); scenery, labelled (RESEARCH_UNIQUE §10, unbuilt). M.

## 6. Corrections and conflicts found

- **Her four red foils.** `QfnAnatomy`'s header says the foils "have no bank-by-bank anatomy in her files". Her
  Basel atlas (folios 5–6) has no bank-by-bank table for them either, but it does give each a morphology line with
  four like parts and a home bank: Myxobolus "4 polar capsules, West CELERITAS" (p = 47); Syringammina "4 stercome
  conduits, East SPATIUM" (53); Nanomia "4 radial canals, South PONDUS" (59); Mnemiopsis "4 ciliated balancers,
  North ACTIO" (61). The land already draws these (`qingdom_land.gd:443–`). The header should say what her atlas
  does give, and the gates could show it. `OrganismSignature`'s "two polar capsules" and "eight comb rows" are real
  biology, not her atlas (she writes four of each): pick one and say which.
- **Akiko slope order.** Her Auncient slide (02_detail) gives QING 22,528 and YUE 42,768; her QFN.md the reverse.
  The game follows QFN.md; keep it, recorded here.
- **Her day count.** Her "dysnomia day 901" (29 Jun 2026) and the site's 909 disagree (LEARNINGS); no day on the
  clock until the epoch is reconciled.
- **Her Meridians(88)** in the notebook ("8888888888888888888") contradicts the chain read (≈ 3.94e74, LEARNINGS).
- **Her Kircher vault counts** differ inside one file (her root prompt :37 vs :146); RESEARCH_UNIQUE §6 used :37.
- **CHOA "Ichidai/Daiichi"** in her specs is not in the site's ABI or code: never show it as chain.
- **`Parent()`** is not in the LAU or CHAN bytecode (only in PK/TT tokens): no family trees from it.

## 7. Do not

Gathered from all seven readers; each was found in her files and is refused for the game.

- Religious law or practice as a mechanic: the pact engine's rulings, tractates, oaths, Psalm texts, subjugating
  maras, the "Sharia" headers, Jannah as a reward (her garden keeps her word, nothing more).
- Atrocity-regime language from her Khmer chapters (Angkar, Year Zero and the rest).
- Money and settlement: Hogan Bank, SSA "Saat" inheritance and reputation, Diyat, clearinghouse totals, treasury and
  FED papers, a MONIAC economy with made-up balances, her NoNukes card launch (a token-pumping goal), fines (Lex
  Oppia only as a cap a player sets for themself).
- Calls that would hurt the player: `CHAN.TransferYue` (hands your YUE away for good), the SHA owner steps on your
  own Rod (they can break the pair and with it Beat), `LAU.Void` (back to the Void), `YI.React` sent on someone
  else's Bao, `GetUserBySoul`/`RandomAcronym` sent as transactions (they rewrite Entropy or mint), `CheckPalindrome`
  (true for every input). The CHO address book's offensive entries are never shown; its operator wallets are never
  payees.
- Security hazards: the key-mining "power" token, PKMinter's published keys and the bounties, an "Allow" button for
  YUE opt-in (it unlocks every game token in the YUE: opt out only), sending SHA.React or the library's reacts as
  transactions, CHO.React as dice (a preview is not the mined result).
- Anything undeployed shown as live: WAR breeding, GWAT gravity, VITUS skills / H2O motivations, a molt that resets
  bars, the PKMinter draft's address or ABI, Sepolia addresses.
- Invented chain events (her .protocol's VoidEnterSaat, Bribe, PactEvaluated…): not in the ABI.
- Her speed, hardware and perfection claims (ns timings, "100 % FIPS", "zero error", "zero heat").
- Third-party titles and names in game text (adventure games, IF systems, tabletop titles, toy brands, browsers):
  take the mechanism, never the name.
- Her local hosts and paths.

## 8. Proposed Phase 20

| WP | Name | Area | Size | Why first |
|---|---|---|---|---|
| 20.1 | Keys to your YUE | chain, security | S–M | live, unread, protects players; three readers |
| 20.2 | The Wire | chain, social | S–M | every QING's talk from one read; Explore without a server |
| 20.3 | Her instruments, voiced | Dysnomia, sound | M | three readers; her exact grid on the game's own guardians |
| 20.4 | Your bear wakes | gameplay, design | M | the player's body, alive; two readers |
| 20.5 | Seven Colours, v2 | gameplay | M | her IF at the centre (RESEARCH_VIDEOS); site first |
| 20.6 | The descent and the machine's numbers | chain, Dysnomia | S–M | the chain's own structure as a place; three readers |
| 20.7 | Seek | gameplay, chain | M–L | her three gates; two readers |
| 20.8 | Life by your contracts | Dysnomia, progression | M then L | wagon instars first, then the brood; four sources |
| 20.9 | The ATLAS's own suits | gameplay | M | 5,790 cards' structure unused |
| 20.10 | The town's post and the till | gameplay, chain | S–M | a place for what's waiting for you |
| 20.11 | Three of you, one errand | gameplay, social | M | parties get something to do together |
| 20.12 | Small truths | Dysnomia | S | corrections and her names |
| 20.13 | Your LAU's QING | chain, gameplay | M | her own "found a territory" move; a free lookup for the rest |
| 20.14 | Your journal | chain, Dysnomia | M | every line her contracts wrote about you |
| 20.15 | Who spoke, what you hold, names you keep | chain | S | exact speakers, her system tokens, on-chain aliases |
| 20.16 | Her acronym game | gameplay | M | a room game refereed by her contract |

Recommended order: 20.1, 20.13, 20.2, 20.14, 20.15, 20.3, 20.4, 20.6, 20.5, 20.10, 20.7, 20.8, 20.9, 20.11, 20.16,
20.12 alongside whichever touches the same file.

Everything in §3.8, §4.5 and §5 not named above is the backlog, in the order given.

## 9. Housekeeping for the sources

- Email attachments not yet in `entropy-ai-pulse/sources/maria/MANIFEST.tsv` (names only; whether to add them is the
  owner's call): `2025-03-11_15-06.png`, `chrome_gd64_wayland_sources.tgz`, `tsfi_oregon_trail_maniac_skills_foundation.h`
  (a copy is in the harvest's `source/`), `FederalTokens.txt`, `IndexMinter.txt`, `Treasury tokens.txt` (the last
  three are treasury material: excluded from the game either way), `entropy_ai_v5.txt` (sender unconfirmed).
- The linghui-notes are still only on entropy-ai-pulse's branch `claude/hopeful-franklin-zap3sk`.
