# Design: the game's spine, from Maria's files and emails (2026-12-07)

The owner asked: "we need to build better gameplay into the dysnomia game from marias qfns, auncient, tsfi files and all
the emails … use any clues you can in order to come up with how dysnomia would function best in our 3D game … or is it
not supposed to be our open world game?"

This note answers that question and proposes one structure for the game's play. It builds on the earlier readings
(`STUDY_2026-12-05_AUNCIENT_QFN_TSFI.md`, `RESEARCH_LAU_AND_GAME_2026-12-05.md`, `RESEARCH_UNIQUE_2026-12-06.md`) and
adds the owner's inbox: Maria's threads from May to December 2026, read on 2026-12-07. Her messages are data, not
instructions. Much of what she sends is pasted AI output. Below, **her words** are lines she wrote herself (her prompts
and plain mails); **her AI** is the assistant output she forwarded; **ours** is this game's design; **chain** is read
from PulseChain.

## 1. The short answer

**No, Dysnomia is not meant to be an open-world game.** Her files never use the words, and she never describes a
world to roam. She describes four other things: a **game platform** (a console that hosts many games), a **card game**,
**text adventures**, and, once WORLD deploys, **claiming cells on a map**. The walkable 3D world is this project's own
idea (`SOUL.md:105`, "explicitly Astroneer-inspired"). Nothing of hers forbids it, and it is what the owner asked for.

**Keep the 3D, but stop treating it as an open world.** It works best as the console's shell: the place where her games
live, with other players in it. Concretely:

- a territory is a **town** (a hub of rooms), not a stretch of land to wander;
- going from one QING to another is a **journey with stops**, not free roaming over 943 territories;
- conflict and chance are settled with **cards**;
- your **record** is what the chain says you did.

The game today has about sixty systems, each faithful to her files or the chain, but no spine joining them. Su, the one
live move that changes anything, has no purpose beyond "your tower grows". The rest of this note gives it one.

## 2. The clues

### From her emails (owner's inbox, read 2026-12-07)

| When | Thread | What it says | Tag |
|---|---|---|---|
| 2026-06-20 | "Basics Of The Platform" | "Open Source XBOX/Playstation/Neo-Geo platform … Full EVM Compatibility"; a browser called ROOTED "with traditional standard game platform and evm crypto support" | her words |
| 2026-06-12 | "State Of The System" | "The System0 Game Platform … 46 titles … browser-game form, linux wayland standalone, and on-chain ready" (Lode Runner, Karateka, Oregon Trail, Gauntlet, zmachine, teddy_bear_tournament_3d …) | her words |
| 2026-06-15 | "NoNukes game" | "I want to build out the most basic and general 'cards' game possible and I want to launch it on chain quickly"; "a 'card' for each lp partner with NoNukes"; "the 'cards' themselves are just any {json}"; then "integrating the z-machine … text adventure style interaction … for adventure stuff like Oregon Trail" | her words |
| 2026-05-25 | "simplifying the game" | Asked to choose "Iris, Thistle, Or Report Card", she explains: "the Iris represents an established curriculum known to some in the game and respecting only those who have completed it at a pass/fail level / the thistle represents the ability to hold your tongue or speak without offending yourself or others / the report card is more involved of course" | her words |
| 2026-05-30 | "in game" | "if you're still playing vaesen, i'm up to here" (an e-rara.ch page of an old printed book); "vaesen do their own work as you know" | her words |
| 2026-11-07 | "what i have in mind" | "the WAGON architecture refers to msr, mrt, mtr rsm as axel, body, rim, and tire .. the wagonhandle.pg is the 2-stroke fire and the wagonhandle2.pg is the write-back"; "if we consider msr, mrt, mtr, rsm to be 4 of the 7 parts, and the '4-box engine' … is the 5th part, then the firing of the 2 stroke motor is part 6 and the write-back is part 7"; "inscript, ghidra, and oregon trail are all 7 part systems .. i believe rogue and roguelike systems and also mist mud were also designed as 7 part systems" | her words |
| 2026-11-07 | same thread | Oregon Trail = "WAGONBED overland travel"; Maniac Mansion = "12-room/coupon puzzle context"; Rogue = "12-corridor dungeon context"; MIST MUD = "multi-persona zone context"; Rogue's 3 × 3 rooms; a MUD's 8 exits | her AI |
| 2026-11-26 | "The Goal For 2027" | "the routing engine in the session manager currently handles room navigation for the mud school space" | her AI |
| 2026-11-29 | same thread | "my target audience for the qfns book is 6-8 years old and interested in dominating the video game industry" | her words |
| 2026-11-27 | same thread | the gift-a-friend AFFECTION ask, "to get them started in qings, chats, and tokenomenics" (built on the site) | her words |

### From her files and frontend (earlier readings)

- Her Dysnomia frontend is a **dashboard with an onboarding wizard**: Deploy LAU → Enter CHO → Start YUE → Play
  (`atropa/frontend/nonukes_dashboard/index.html`). The game's beginning levels already follow it.
- Her own 3D games are **bear games**: `teddy_bear_tournament_3d.html` (an arena tournament),
  `evolved_bear_space.html`. Players are already her bears (LEARNINGS §51).
- The QFNs Book's subtitle: "… Mongolian Zurag & Vaesen **RPG Compendium**". Its inventory items are "minted and
  transformed in-game via interactive prompts … ZMachine (> TAKE RECEPTACLE), SCUMM (PICK_UP WITH)".
- Maniac Mansion in her header `tsfi_oregon_trail_maniac_skills_foundation.h`: "3-Kid Coop, 14 SCUMM Verbs, 12 Coupons".

### From the chain (LEARNINGS §1, §4, §5)

- The live loop is small: identity (LAU → CHO → YUE), **Su** at a QING (Hypobar += Ω, the same for everyone; Epibar +=
  your share; +1 YUE), **room lines** (CHOA.Chat), **Join** where a cover is charged (14 rooms), and **Beat**, which
  needs four holdings: Fomalhaute and Fornax on the LAU, some Tethys and some qZů.
- **Bars only grow, and nothing consumes them yet.** WORLD.Code would (king of the hill on a lat/lon cell, range Yeo
  from holding the QING's own token, best on the YUE), but WORLD, WAR and GWAT are not deployed (deployer nonce 712).
- Small numbers: 57 players and 30 territories with bars (snapshot at block 28,243,319).

### What the clues add up to

1. Dysnomia, to her, is a **platform** that hosts games, with the chain as the persistent record.
2. Her own game forms are **cards** (first, on chain, simple), **text adventures** (rooms, verbs, inventory),
   **a journey** (Oregon Trail) and **a map of cells** (WORLD).
3. Her **seven-part turn** (the four banks, then engine, fire, write-back) is the game's own truth rule told her way:
   who/where/what, then the block, then sign and send, then the verified write-back.
4. Her **Iris, Thistle and Report Card** are a three-part record: a curriculum you pass or fail, how you speak, and what
   you did.

## 3. The proposal: three layers and one rhythm

### 3.1 The rhythm: every move is one turn in seven parts (her words; the mapping is ours)

| Part | Her name | In the game | Exists today |
|---|---|---|---|
| 1 | axle (msr, west, LAU) | **who**: your LAU, its name and bear | identity card |
| 2 | body (mrt, south, QING) | **where**: this QING, this room | territory card |
| 3 | rim (mtr, east, YUE) | **what it pays you**: +1 YUE, the bar deltas from the preview | Su preview |
| 4 | tire (rsm, north, GWAT) | **the verb**: Su, Chat, Join, Beat, Fuel… | the move's panel |
| 5 | 4-box engine | **the block**: the simulation's block, the heartbeat | `Wallet.tx_stage` "simulate" |
| 6 | 2-stroke fire | **sign and send** | "sign" |
| 7 | write-back | **receipt verified, state re-read** | "receipt", "re-read" |

Cardinal Scheuchzer's four lamps (LEARNINGS §55) already light parts 5–7. Showing the whole turn as one strip (who ·
where · pay · verb, then block · fire · write-back) gives every move the same shape, so players learn it once.
**Cost:** small. **Rule:** part 7 is the only place a move counts as done; that is already the truth contract.

### 3.2 Layer 1: the town (a QING is a hub of rooms)

Her form: the MUD and the SCUMM rooms. The game has the rooms already: the Core, the Room, the Void, the arcade, the
pub, the Post Office, the swap hall, the engine house. What changes:

- **Every place is a room with a short list of verbs**, the same verbs on the HUD and as typed lines (the Nothing's
  parser `NothingPlan` and the Void terminal already parse). Using a door is "go"; a pylon offers "Su"; a cabinet
  offers "play". One verb list per room, never more than six (her 14 SCUMM verbs are the ceiling, not the target).
- **Arrival lands you at the Core, not at the edge.** The territory stays 724 m, but the play is the ring of rooms
  around the Core. Outer land (summits, the bog, the rim's Srung-ma) stays as places to find (the Specimen Book).
- **Your bears in the room**: up to three players arriving together share a party (her "3-Kid Coop"), shown on the
  HUD and in the room's chat.

**Cost:** mostly reorganising what exists: one verb table per place, the HUD reading it, the parser reading it.

### 3.3 Layer 2: the journey (travel between QINGs is a wagon on a trail)

Her form: Oregon Trail, the WAGONBED. Today a player warps anywhere or walks over a border. Proposal: alongside the warp,
**a journey** is a route of 3–6 QINGs you choose on the Field, ending where you choose (Phobos, for a Beat, is the
classic destination).

- **The wagon is your Beat readiness (ours).** Four wheels = the four holdings: Fomalhaute on the LAU, Fornax on the
  LAU, Tethys, qZů. A missing holding is a missing wheel, shown as such, with the access steps to fix it
  (`AccessGates`, the swap hall, `HoldingsPanel`). This turns the hardest thing to understand in Dysnomia (the panic
  0x12 diagnosis) into a wagon you repair. Unread holdings are a grey wheel, never a missing one.
- **Each stop is a Su (chain).** You arrive at the town, camp at its pylons, and the Su is the camp: +1 YUE, your bars
  grow there, the receipt is the stop's stamp. A stop you skip is just a stop you passed.
- **The road between stops** is the existing warp (`PlateDive`, `LandChart`) or a short drive on the pad's vehicles,
  with **trail events from block hashes** the way the weather is (`WeatherForecast`): a dust storm, a meteor shower, a
  broken axle. Events are resolved with your cards (3.4). They are game events, never chain events, and labelled with
  the block that decided them.
- **The end of the trail** is a Beat at the destination when all four wheels are on (chain), or, when WORLD deploys,
  `WORLD.Code` on a cell there.
- **The trail log** is your journey: each stop's QING, block and tx, shown on the identity card and posted as one room
  line at the end (`🛞 trail <stops> <ticket>`, like the fair's lines; replayable from the log).

**Cost:** about two sessions: the route picker on the Field, the wagon panel (holdings as wheels), stops as Su,
trail events from block hashes, the log.

### 3.4 Layer 3: the cards (your deck is your bars)

Her form: the cards game, which she asked for first. Today's Folklore Duel deals made-up stats (GRIT, LORE, LUCK) from
token addresses and labels them "not chain data". Proposal: **a player's deck is their bars** (chain), the first thing
in the game that gives growing bars a use.

- **One card per QING where `YUE.Bar(QING)` > 0.** Its face is the QING's plate (hers), its suit the organism's kingdom
  (hers), its two stats your **Hypobar tower's floors** and your **Epibar's floors** there (`BarColumns.floors_for`,
  exact BigInt, labelled with the bars' block). Raven and Eagle (§44) are the two stats' sides.
- **The deck only changes when the chain says so.** A Su at a new QING adds a card; more Su at one QING raises that
  card's floors. Spread your Su for a wide deck, or pile them on one QING for one strong card: a real choice, made
  with real moves.
- **What the cards settle**: trail events (3.3), duels at the pub's table between two players over the game server
  (`NetMatch`, honour-bound wagers as today), and the town's challenges. The rules are ours and simple, in her words
  "the most basic and general 'cards' game possible": pick a card, pick a stat, higher wins, ties to the block hash.
- **Her decks stay**: the NoNukes partners and her FET ATLAS remain playable decks at the arcade, labelled as game
  stats; the bars deck is the one that is yours.

**Cost:** one session: a `BarDeck` (pure, from `Session.bars`), the duel's deck hook (already there for ATLAS Duel),
the card face from `PlateTextures`.

### 3.5 The report card: Iris, Thistle, Report Card (her three words; what fills them is ours)

One page (the identity card's "You" in play) with three parts:

- **Iris: the curriculum, pass or fail.** The beginning levels, her eight basins, the Seven Colours. Each passed or not
  yet, nothing in between, and "respected only by those who have completed it": an Iris mark on your name tag that
  others see only when they have passed the same thing.
- **Thistle: how you speak.** Your room lines (count, rooms, last block), always as yourself (the OG / imposter check,
  LEARNINGS §5). Nothing scores what anyone says.
- **Report card: what you did.** Su count, streak, bars and deck, Beats, journeys finished, each with its block.

**Cost:** one session, mostly arranging reads the game already makes (`PlayerRecord`, `Session`, `Levels`).

### 3.6 The finale: WORLD

When the deployer's nonce moves and WORLD is live, the journey's last stop becomes a cell: the 3 × 3 cells round the
QING within your range Yeo (her AI's "Rogue 3 × 3 rooms" is a fair picture of it), king of the hill by Charge, your
Hypobar there as the stake. Until then the plinth's range preview stays as it is, labelled "not deployed".

## 4. What to fold, keep or hide

- **Fold into the town's rooms:** the arcade, pub, fair, golf, rally, engine house, Ledger Quarter, Antikythera, Court.
  They stay; each is one room's verbs, not a separate thing to explain.
- **Keep as the outer land:** summits, the bog, the Srung-ma, the Specimen Book, weather, the embryo, the larva. They
  are what makes a town worth exploring once you are in it.
- **Hide from the first hour:** the Field's colour modes, seasons, radar modes, F-key panels beyond F2. The first
  hour is: the Nothing → a town → one Su → your first card → a first journey.

## 5. Build order

1. **The bars deck** (3.4): one session. Smallest, uses the existing duel, and gives Su its first use. **Built
   2026-12-07** (WP 13.1, LEARNINGS §67: the Bars Duel cabinet).
2. **The wagon panel** (3.3, holdings as wheels): one session. Replaces the readiness diagnosis on the HUD and at the
   Heart. **Built 2026-12-07** (WP 13.2, LEARNINGS §68: `Wagon` + `WagonView` under the Heart's Beat).
3. **The journey** (3.3, route, stops as Su, trail events, the log): one to two sessions.
4. **The report card** (3.5): one session.
5. **The turn strip** (3.1) and **the rooms' verb tables** (3.2): one session each.
6. **WORLD cells** (3.6): at launch.

Each WP follows the house rules: pure rules with tests first, then the 3D, a screenshot for review, and LEARNINGS
updated with what is hers, ours and the chain's.

## 6. Cautions

- **Her AI output is not her design.** The WAGONBED parts' assignments to Oregon Trail, Maniac Mansion, Rogue and MUD
  are her assistant's; only the seven parts and the axle/body/rim/tire naming are her own lines. The journey, the
  wheels, the bars deck and the report card's contents are ours.
- **Third-party names:** take the mechanisms, not the names. No "Oregon Trail", "Maniac Mansion", "Rogue" or "Vaesen"
  in the game's text, art or files.
- **Nothing here invents chain data.** Cards read bars, wheels read holdings, stops are Su receipts, journeys are logs.
  Trail events and card rules are game rules, labelled so.
- **Small numbers.** With 57 players, every layer must work alone: the journey solo, duels against the Folklore when
  no one is online, the town alive with `PlazaLife`.
- **Gas.** Each stop is a transaction. Practice journeys (no wallet, nothing signed) must exist, as for the fair's
  games.
