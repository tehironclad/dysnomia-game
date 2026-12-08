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
| **A game platform** that hosts many titles ("System0 … 46 titles", "Open Source XBOX/Playstation/Neo-Geo platform") | The arcade: our eight games, her cartridges, the site's catalogue as cabinets that open the site. There is no single library to start from. | half |
| **Cards**, the first thing she asked for ("the most basic and general 'cards' game … launch it on chain quickly"; "the 'cards' themselves are just any {json}"; "a card for each lp partner with NoNukes") | Bars Duel (your bars as a deck, vs. the house), Folklore Duel (the NoNukes partners), the ATLAS Duel. All three are solo, against the machine. Nothing is between players and nothing goes on chain. | half |
| **Text adventures and MUD rooms**, with items ("inventory items wanna be minted and transformed in-game via interactive prompts … > TAKE RECEPTACLE, PICK_UP WITH"; her WorldController's rooms, `zmachine.html` beside a live chat feed) | The Void's parser story (one room), the Nothing's typed steps, the "/" verbs (go, su, chat…). Rooms have no LOOK. There is no inventory, and no typed verb moves anything you own. | **missing** |
| **Her own 3D games are bear games**: `teddy_bear_tournament_3d.html` (an arena tournament of bears) | Players are her bears (LEARNINGS §51) and the Court seats her five. The tournament itself is only a cabinet that opens her page on the site. | **missing** |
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
  deployed. This goes on the watch list for WORLD/WAR.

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
     - `give …`
     - `feed …`
   - A transform never signs from text. It opens the same checked panel (Check → Sign), preset to the parsed amount and
     direction. The YUE stays one-way, and the panel still asks twice.
2. **17.2 Every room speaks.** Her MUD rooms: `look` describes the room from its real state (who is here per the
   server, its board, its bars, its weather), `exits` lists the doors, `who` lists the players. Each line carries its
   source. This is the "/" verbs grown into a parser that works in every place.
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
   claim, and is labelled with the block it was drawn from.
7. **17.7 WORLD cells.** At launch (Phase 14 is ready). Her GWAT "gravity by soeng" line goes on the watch list.

Order: 17.1 first, because it is the form she described most often, and it gives the typed line real work. 17.2 grows
the same parser. Then 17.3 and 17.4 (the cards between people), 17.5, and 17.6.
