# Research: how a LAU should look, whether LAUs are characters, and what kind of game Dysnomia is (2026-12-05)

The player asked: are the chip creatures how a LAU should look according to Maria's documents, are LAUs meant to be
characters at all, and is the game meant to be an open world? Read: every text file under
`entropy-ai-pulse/sources/maria/` (books, notebook, auncient, principia, videos), the mirror of Maria's own frontend in
`entropy-ai-pulse/atropa/frontend/` (our copy of the upstream atropa_pulsechain frontend), `data/games.js`, every intake
note in `entropy-ai-pulse/docs/intake/`, `SOUL.md`, `SOUL-ATROPA.md`, `docs/dysnomia-game/`, `lore.html`, and this
repo's spec, REWORK_PLAN and LEARNINGS. Quotes below were checked against the files.

## 1. What a LAU is, in Maria's files

- An identity contract: "User Soul & Identity Token (`11_lau.sol`…)" (tsfi2 notebook, DAO_DE_QING…81_PROGRAMS.md:199);
  "Root identity" (TSVOS Vol. 13:414); "(YUE Chi, LAU UserToken)".
- A role: "ORDER 1 GUARDIANS / LAU", an "Effort Source" in her bond-graph model (auncient taichi_bondgraph…lau_guardians
  proof, p. 1).
- A package: "`LAU` as both a `CLASS` and a `PACKAGE`" (TSVOS Vol. 2:119); "4 × 16-pin QFNs (LAU, QING, YUE, 骨GWAT)"
  (Vol. 10:164). In QFN.md the LAU is one bank (the west) of the package, not a whole one.

## 2. Does Maria draw a LAU as a character? Yes: a bear, grown out of the LAU's own curve

- **The LAU's sigil is a hypotrochoid** (her emails: each LAU rendered as a hypotrochoid, e.g. R=19, r=7, d=5), with one
  hard rule: "however it's drawn, the owner must be able to make out their Shio and both Sha" (Jun 26; our intake
  `maria-harvest-2026-12/README.md:25-28`). `sources/maria/sigils/` holds her textured hypotrochoid of her own LAU.
- **The curve becomes a "Tardibear"** (a tardigrade-bear) in her own pages: `atropa/frontend/lau_gallery/index.html`
  ("Auncient LAU Signatures Gallery": the YI Lissajous, then "LAU coordinate path (Hypotrochoid)", then "Phase 3: Perfect
  Tardibear locked pause (with anatomy warp and organic breathing)", :498-520); `yi_lau_evolution_dashboard.html`
  ("YI/LAU Evolution & Tardigrade Telescopic Classifier": stages "LAU Hypotrochoid Alignment" → "Tardigrade
  Photorealization", :1165-1168; its geometry read live from the SHA at `LAU.On().Mu`: `View()` and `Dynamo()`, :780-786).
- **LAUs as bears:** `twinning_dashboard.html:436-441` `LAU_BEARS` = "Judge Bear", "Witness A/B", "Juror 1/2", each a LAU
  address (Witness B is her own LAU), with nine emotions JOY…CONFUSION; `emulation_studio.html:1325-1332` logs
  "Character Soul Resolved: LAU(wallet).Saat(1)" and sets a teddy's fur colour, scale and fur length from it. Her repo's
  lore: "the five clockwork stuffed bears sit in their solemn semi-circle"; her notebook: "Chibi Vaesen kr0wZ Plush Teddy
  Bear (FurMaterial Mocha-Umber, Obsidian-Violet Crow Wings, Cyan/Magenta eyes, Crimson Cardioid /SewnHeart)"
  (qfn44_canon_v5:5698-5700). Her own 3D games are bear games: `teddy_bear_tournament_3d.html` (an arena tournament of
  bears), `evolved_bear_space.html` ("Evolved Quaternion Bear Space Flight").
- **Her LAU-class organisms** (Principia): plate 32 "ANIMATRONIC LARVA (LAU)" (an antlion larva), plate 28 "SHOOTS 4
  ATROPA (LAU)". These are organisms of the LAU class, not the LAU itself.

## 3. Her chip mascots are not players

- Her "uwu" QFN mascots are named for organisms and model roles ("Cute QFN-02 Cranchiid mascot guards typestate=3
  output"; Cedar Bog "SS(6) Sun", "SS(1) Plant"…; JOE at the post office), drawn "purely with S -> S_ / S# Bezier + FET
  Verlet discharge turtle primitives" (repro proof pp. 1-2, 7). **Not found anywhere:** a mascot named or described as a
  LAU, a player, a user or a wallet.
- So the game's chip creatures (WP 12.3, LEARNINGS §41) are **our blend** of her mascots and "LAU as PACKAGE". They are
  built from the *wallet's* derived package, not the LAU's Shio, Rod and Cone, so as "the way a LAU is drawn" they
  probably fail her one drawing rule. "Clockwork LAU bears" was the game's own phrase (LEARNINGS §12); "Court of Nine
  Emotions" is the site's lore.html wording; both match her twinning dashboard.

## 4. What kind of game: not an open world in her files

- Her texts contain no "open world", "explorable", "metaverse", "third-person" or "Astroneer" (0 hits).
- Where she says "game", she means:
  - **text and MUD worlds:** "inventory items wanna be minted and transformed in-game via interactive prompts …
    ZMachine (> TAKE RECEPTACLE), SCUMM (PICK_UP WITH)" (QFNs Book vol. I, txt:2311-2313); her "World" controller
    `auncient/WorldController.tex` ("ROM24+ZM+Maniac+FluffOS/DGD verified", `Rom24Rooms`, `command`/`map`/`glkEvent`);
    her Pitchfork IF transcript; `zmachine.html` ("'look', 'take gold', 'go north'") beside a live Void chat feed;
  - **an arcade and emulation catalogue:** `data/games.js` "System0 Game Platform status (2026-06-12) — 46 titles"
    (browser DApps, DATAMOST emulations, native builds), `gauntlet.html`;
  - **cards and tabletop RPG:** the NoNukes cards ("the simplest general TTRPG card game"); the QFNs Book's subtitle "…
    Mongolian Zurag & Vaesen RPG Compendium of TSFi2 Dysnomia VM";
  - **claiming cells on a map through contracts:** WORLD on HECKE's lat/lon cells (Deimos "opens the active [qlat ± Yeo,
    qlon ± Yeo] horizon window on WORLD", TSVOS Vol. 5:93); "Games" as one `CHAN.OptIn` domain with "Arena Settlement";
    the roadmap terra → firma (personal GWAT) → life;
  - **simulations she runs:** GASP IV / Cedar Bog, MONIAC.
- **Her own Dysnomia frontend is a dashboard**, with an onboarding wizard: "Deploy LAU via Factory", "Enter CHO",
  "Start YUE Contract", "Activate Play & Mint YUE" (`atropa/frontend/nonukes_dashboard/index.html:98-169`).
- **The walkable 3D world is the project's own idea:** `SOUL.md:105` "a stubby astronaut on an alien moon — the design
  is explicitly Astroneer-inspired", `:133` "This game is built by a community member, not by the Dysnomia protocol
  developer", `:165-167` "The answer was: build a world." The v2 plan (2026-11-22) kept the walkable 3D land; later
  owner requests restored walking between territories (REWORK_PLAN:195, 2026-11-24), the arcade, fair, vehicles, golf.
  `SOUL-ATROPA.md:354` (the project's reading of her contracts): "Territories are not levels or zones. They are
  communities that exist on a mathematical map."
- Nothing of hers forbids a 3D world, and nothing of hers reacts to this game; it is simply not her design.

## 5. What follows (recommendations; the player decides)

- **The LAU's look.** Most faithful to her: a **Tardibear grown from the LAU's own hypotrochoid**, with its geometry
  from the LAU's SHA (`LAU.On().Mu` → `View()`, `Dynamo()`) and the Shio, Rod and Cone legible on it (her rule). A
  middle way: keep the chip creatures but build them from the LAU's Shio/Rod/Cone and show the three on the body.
  Either way, a player without a LAU has no LAU look yet (which fits "you are nothing until you enter").
- **The kind of game.** Her own pointers are text/MUD worlds with typed verbs, an arcade of small games, cards, and a
  map of cells claimed through contracts. The 3D world can stay (it is the project's, and the owner asked for it), with
  her forms living inside it: the Void terminal's parser story (done), the arcade cabinets (done), a card table, and,
  when WORLD launches, claiming cells.
- **The onboarding idea ("The Nothing")** fits both: her own wizard has the same steps, her lore says "Enter the Void.
  Get a Soul.", and she wants items "minted in-game via interactive prompts": the beginning could be walked in the dark
  with typed verbs (> FORGE LAU, > ENTER CHO) that each sign the real call.
