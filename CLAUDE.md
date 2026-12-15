# Dysnomia game — notes for Claude sessions

**Start here:**
- [`docs/REWORK_PLAN.md`](docs/REWORK_PLAN.md): the v2 plan. Phases and work packages, with a status
  board to tick as WPs land.
- [`docs/LEARNINGS.md`](docs/LEARNINGS.md): the facts. Addresses, selectors, formulas, coordinates, RPC
  rules, the truth contract, and the Deep Field visual rules.
- `dysnomia-game-spec.md` is the v2 spec (2026-11-23); LEARNINGS still wins on facts.
- [`docs/IDEAS_2026-11-29.md`](docs/IDEAS_2026-11-29.md): ranked ideas to attract and keep players (first five
  minutes, simulation, graphics, interactions, controls, menus, sound, retention), each sized for a session.
- [`docs/DESIGN_HER_FORMS_2026-12-08.md`](docs/DESIGN_HER_FORMS_2026-12-08.md): the scorecard against her own forms and Phase 17.
- [`docs/RESEARCH_VIDEOS_2026-12-08.md`](docs/RESEARCH_VIDEOS_2026-12-08.md): her channel's 19 videos read for the game (notes in
  `entropy-ai-pulse/sources/maria/videos/linghui-notes/`, on its branch `claude/hopeful-franklin-zap3sk` until merged):
  interactive fiction at the centre, her verbs, her bear's voice.
- [`docs/RESEARCH_WHISPER_2026-12-09.md`](docs/RESEARCH_WHISPER_2026-12-09.md): 16 of them heard again (Whisper translations,
  `entropy-ai-pulse/sources/maria/videos/whisper-small/`; trust the slides first): her six lines = her six stages (WP 19.1).
- [`docs/DESIGN_GAPS_2026-12-09.md`](docs/DESIGN_GAPS_2026-12-09.md): all her material read again by seven readers: what the game still
  lacks (chain calls it never makes, gameplay, her world, design), the corrections found, the "do not" list, Phase 20.
- [`docs/DESIGN_SEASONS_2026-12-09.md`](docs/DESIGN_SEASONS_2026-12-09.md): **the game's motive (Phase 21)**: raise a town (a Su adds its
  Ω; tiers rise in 3-D), stoke (N Su in one signature), the season's Motivation (Hypobar gained since the season's first block),
  fuel, crowns; measured facts (27 of 943 towns have Ω; 4 towns grew this season). Weigh new work by what it gives a player.
- [`docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md`](docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md): every Auncient file of hers, one row each
  (what it holds, what it gives, or "nothing"); her words for the bars (Hypobar = Motivation, Epibar = Skill), her four orders, corrections.
- [`docs/DESIGN_SPINE_2026-12-07.md`](docs/DESIGN_SPINE_2026-12-07.md): the game's spine from Maria's emails and files
  (not an open world: a town of rooms, journeys between QINGs, a deck that is your bars, her Iris/Thistle/Report Card).
- [`docs/BUILDING.md`](docs/BUILDING.md): checks, every tool, perf budgets. `docs/WALLET_TESTS.md`: the manual
  signing checklist. `docs/RELEASE_CHECKLIST.md`.

**Hard rules:**
- **Never fabricate chain-shaped data.** Loading, empty, unavailable and zero are different states; a
  failed read shows "—". Every number carries its source and block.
- **Every write goes:** simulate (`eth_call` with `from` = wallet) → sign → verify the receipt from the
  chain → re-read state. Never trust the wallet page's "confirmed".
- **Wallet security** (`docs/SECURITY_AUDIT.md`, LEARNINGS §22): exact approvals only, sign only the game's own
  texts, the mined tx must equal the request, never take a payee from chat/server/site text.
- **`tx.origin` reads need `from` = wallet** (Su, Beat, Eta, Yuan, Power…). `META.Beat` takes a **Waat**.
- **Big integers never become floats.** Coordinates are ~240-bit int256.
- **No JSON-RPC batches** (the public node serialises them). Use Multicall3
  `0xca11bde05977b3631167028862be2a173976ca11`.
- **Maria's WORLD/WAR/GWAT/VITUS/H2O are not deployed.** Entropy World (the launch kit's copy: eWORLD/eWAR/eGWAT/eVITUS/eH2O,
  not Maria's) is, since 2026-12-13, pinned in `assets/data/world_launch.json` and believed only as the reviewed build
  (LEARNINGS §167). Never hardcode guessed addresses.
- **Site API** (an optional accelerator only): `https://enterdysnomia.com` (`Contracts.DEFAULT_SITE_API`;
  `systm0.vercel.app` redirects there). `entropy-dysnomia.vercel.app` and the Supabase project are gone.
- **Territory visuals depend only on territory state**, never on the viewer.
- **No "Her …" in what players read** (the owner, 2026-12-11: "unnecessary"): name things plainly ("the Court", "Growl
  Teacher", "DNA BREEDER"); where a caption says where something comes from, it says "From Maria's <file or work>:". Code
  names (HerGamePanel, HerVerbs…) and the internal docs keep their words.

**Verify:**
- Godot 4.6.1 is not installed. Download it into the scratchpad:
  `https://github.com/godotengine/godot/releases/download/4.6.1-stable/Godot_v4.6.1-stable_linux.x86_64.zip`
- `GODOT=<path> tools/check.sh` runs three steps: import; `tools/compile_check.gd`, which compiles
  every script with the autoloads present; and `tests/run.gd`, the unit tests (no network).
  Per-script `--check-only` gives false "Identifier not found" errors for autoloads; don't use it.
- `godot --headless --path . -s res://tools/live_smoke.gd` runs read-only live chain checks. It also
  prints the deployer nonce, which is the WORLD launch signal.
- `godot --headless --path . -s res://tools/update_snapshot.gd` refreshes
  `assets/data/territories.json` from the chain.
- `godot --headless --path . -s res://tools/live_development.gd -- --snapshot=$PWD/assets/data/development.json`
  refreshes the development snapshot (`DevelopmentSnapshot`): the world builds at each territory's measured
  tier (labelled with its block) at once, before or without the live read, which replaces it when it lands.
- `node tools/golden/gen.js <entropy-ai-pulse> <qing-registry.json>` regenerates the test goldens.
- `node tools/golden/qfn_package.js <entropy-ai-pulse>` and `node tools/golden/qfn_reactor.js <entropy-ai-pulse>` regenerate the
  QFN goldens from the site's own `lib/qfn.js` `of()` and `lib/qfn-reactor.js` `build()` (`tests/golden/qfn_*.json`).
- `godot --headless --path . -s res://tools/boot_territory.gd` loads a real territory from the chain
  (read-only), enters the world headlessly and prints the HUD territory card. It catches runtime
  errors, and should print none.
- `godot --headless --path . -s res://tools/preview_emblems.gd -- --out=<abs dir>` CPU-renders Deep
  Field pictures to PNG. You can view them without a GPU.
- `godot --headless --path . -s res://tools/preview_terrain.gd -- --out=<abs dir> [--n=257] [--qing=0x…,…]` writes
  previews of the qingdom land (her plate's look + a relief sheet) and prints each territory's organism, four forms
  with their pin levels, compute time and slope stats.
- If a headless run hangs with no output, a script probably failed to parse: run `tools/check.sh`
  first. A class that doesn't compile makes `-s` tools hang instead of erroring.
- In `-s` tool scripts, don't reference by name any class that uses autoloads (Chain, Registry…). At
  the tool's parse time the autoloads aren't registered yet, so it fails with "Identifier not found".
  Use `load("res://…").new()` inside a deferred function instead. Godot's stdout is buffered when piped:
  redirect to a file to see errors from killed runs.
- `GODOT=godot tools/e2e_wallet.sh` runs the payment path end to end (real bridge + real `wallet.html` in
  Playwright Chromium with a mock EIP-1193 wallet; real receipts; nothing broadcast). Payment failures print
  `[Pay]`; the HUD `WalletChip` shows wallet state + stage; F2 → "Test my wallet" is `WalletDiagnosis.run()`.
- `godot --headless --path . -s res://tools/live_readiness.gd [-- --n=12]` prints identity + WORLD
  readiness for real players (read-only).
- `screenshot.gd -- --session=<wallet>` views any wallet's identity read-only. Nothing is signed.
  Add `--view=hud --open=su|beat|world|steward` to render a move's panel (preview only; the room and the Void are places: `--scene=res://scenes/places/…`).
- `godot --headless --path . -s res://tools/live_moves.gd [-- --wallet=0x… --qing=0x…]` runs the Phase 5
  previews against the chain (Su, Beat, door, room and Void lines, World watch). It is read-only.
- `tools/perf.gd` samples draw calls, objects, primitives and object growth (under Xvfb), or script cost
  (headless; `--disable=<node>` to profile). Pass `--quality=3` (the budgets are for High; shadows
  count). `tools/perf_breakdown.gd [--by-shadow]` says which subtrees the objects and sun casters come
  from. Under the Core, `DetailCull` gives every prop a screen-size visibility range and a shadow LOD,
  `LegibleLabels` keeps billboard labels readable or ends them; creature heads are one baked mesh
  (`AvatarHeads.bake`). Label3D: a left-aligned label *starts* at its position.
- Her organisms' traits (`OrganismSignature`, LEARNINGS §50): each named chip creature (players: the wallet's organism; the
  Steward: its land's) carries its organism's signature part (sail, bell, spines…); NPCs none; ORIGO none.
- Players with a LAU are her plush teddy bears grown from their LAU's curve (`TeddyBear` + `Tardigrade.design` + `TardigradeBook`,
  LEARNINGS §51: her kr0wZ plush (mocha-umber fur, violet crow wings, cyan/magenta eyes, crimson sewn heart), shaped and tinted by
  her formula on the Rod SHA's View()/Dynamo(), the curve stitched on its back, the Shio in its heart, Rod/Cone on its flanks);
  until read, guests and NPCs: the chips below. Sheet: `avatar_sheet.gd -- --mode=bears --lau=0x…`. Her YI → LAU → bear timeline
  (`LauEvolution`, LEARNINGS §53): "YOUR BODY" on the identity card (`LauEvolutionTile`), the forming in the Nothing
  (`LauEvolutionView`; shot `--evolve=<t>`).
- Characters are her QFN chip creatures by default (`ChipCreature`, LEARNINGS §41: the wearer's package standing on its pins,
  her face on its top, her plate on its back; `chip_creature.gdshader`; one skinned mesh on the same rig). `Config.characters`
  "people" brings back the bodies below; `HumanAvatar.chip`/`set_form`; tests that check outfits set `chip = false`.
- The avatar is `scripts/player/human_avatar.gd`: regular-proportioned bodies dressed in outfits, on the
  Quaternius CC0 Universal rig, animated by the UAL clips in `assets/characters/quaternius/` (same 65 bones).
  Outfits (`outfits.gd`: 8 designs, palettes, `for_identity(wallet)` = what everyone sees, `local_choice` = the
  player's own pick, this machine only) are sewn by `outfit_tailor.gd` into ONE skinned mesh per (body, design),
  cached: Quaternius "Modular Character Outfits – Fantasy" parts (`assets/characters/outfits/`, merged per atlas
  with their import LODs) plus generated coats/robes/collars/ties/bands. `outfit.gdshader` re-colours the
  atlases from `T_*_Mask.png` (`tools/outfit_masks.gd`). API: `wear_identity(wallet)`, `set_outfit(kind, seed)`
  (the hook for a network-synced choice), `set_suit_colors`. No human head: creature heads (and the "human"
  helmet) ride `neck_01`. Crow and flames: `avatar_extras.gd`.
- Places (`scripts/places/`): `qing_hall.gd` (the room, built from `assets/buildings/scifi`, Quaternius
  Modular Sci-Fi MegaKit, CC0, 4 m grid) and `void_place.gd`; both use `ChatController` (history, live tail,
  post, Join) and `SpeakerEchoes`. Render: `screenshot.gd -- --scene=res://scenes/places/qing_hall.tscn --qing=0x…`.
- Games (`scripts/games/`, LEARNINGS §14): `ArcadePay` (1 Ⓐ a play → the QING, receipt-verified),
  `TableBook` (pool and Twenty-One as room lines; signer = tx.from; honour-bound wagers checked by
  Transfer logs), `PoolSim`/`EightBall` (integer physics), `Duel21` (cards from block hashes). The arcade
  library is `scripts/arcade/` (ArcadeGame, eight original games, her Ssang, the Folklore 6502 cart player,
  ArcadeCatalog; `ArcadeCatalog.site()` = the site's catalogue as cabinets that open the site, `studio()` = her eight studio apps; her 5,790 FET cards (`FetAtlas`, `assets/data/fet_atlas.json` from `tools/fet_atlas.py`, with her identifier's duality = her engine, LISP verb, Zorse/Turtle half and guardian, LEARNINGS §129) play as the ATLAS Duel cabinet (home suit = the land's engine wins ties; CAR/CDR/CONS/QUOTE act; you Zorse, the ATLAS Turtle); `ArcadeCatalog.hall()` boxes similar games into eight cabinets, picked in the dive menu (`ArcadeCabinet.select`, `ArcadeDive.rebind`), LEARNINGS §42). Places: `arcade_place.gd` (every territory, door `ArcadeFront` on the plaza) and
  `sunny_pub.gd` (TehSunFlowrScioety QING), both on `GamesPlace`. Cabinets are dived into
  (`scripts/arcade/dive/`: `ArcadeDive` transition + overlay, one `ArcadeWorld` per original game that
  only reads the 2D game's state, `DriftTrack` from QING.Entropy() + a block hash, `ArcadeScores` local
  board). Render a dive: `screenshot.gd -- --scene=res://scenes/places/arcade_place.tscn
  --dive=void_lanes|entropy_drift|bar_raiser|motzkin_sieve|qing_orbit|yue_courier|ssang|cart_… [--dive-phase=push|warp|inside|menu] [--classic]`.
  `sunny_pub.gd` (TehSunFlowrScioety QING), both on `GamesPlace`.
  Prices live in ONE table, `scripts/games/prices.gd` (`Prices`); never write a price literal. Plays are MINTED, not
  spent (LEARNINGS §115): a ticket is the player's own `AFFECTION.Upsilon(code, false)` (`MintTicket`: the uint64 = magic +
  QING tag + plays + item; gas only, 1 Ⓐ into AFFECTION's reserve; proof = receipt + the call's input, `FairBoard.
  ticket_receipt`); older transfer tickets still verify (`MintTicket.of`). Payments by nature stay Ⓐ transfers: the round
  for the house, tips, gifts, wagers, Fuel, cover; a drink is its own call. Ticket strips (LEARNINGS §14): `TicketCode` holds the items, strips and
  seeds (and the older tickets' amount code: A Ⓐ + plays·100 + item wei), `ArcadePay.buy(qing, label, item, plays)` mints
  and records it (`ArcadePay.mint`: no credit, a ride), play i is seeded by SHA-256("<tx>#<i>") and room lines
  name `tx#i`; `TicketChoice` is the stall's buy popup. Shots: `--fair=<game> --fair-phase=buy|strip`.
  Pool and Twenty-One are played seated in first person (`scripts/games/seat/`: `TableSeat`, `PoolSeat`,
  `CardSeat`, pure maths in `PoolAim`). Previews: `screenshot.gd -- --seat=pool|cards
  --seat-phase=aim|roll|overhead|seated|enter` (practice: nothing posted), `--near=<cabinet id>` (the
  floating title), and `--view=cabinets` in the arcade place and the pub.
- Rave arcade (`scripts/places/arcade/`, LEARNINGS §14 "Rave"): `RaveHall` (UV paint `rave_uv`, beat floor `rave_floor`,
  lasers/cones `rave_beam`, mirror ball, DJ + dancing crowd on `HumanAvatar`, no shadow casters) driven by `RaveMusic`
  (AudioStreamGenerator from the booth, Music bus, ducked in a dive; beat clock `beats()`/`beat`), the track is `RaveTrack`
  (pure synth, 16-bar cycle; `tools/rave_wav.gd -- --out=<wav>` to listen), the look/tempo/crowd `RaveStyle` (territory
  only). Shots: `--view=rave|dj|dancers [--rave-bar=5]` (the drop). One prompt rule: `GamesPlace.pick_spot` feeds the HUD
  prompt, the floating title and Use (cabinets reach `ArcadeCabinet.REACH`, Use walks you up); `tools/probe_prompts.gd`.
- Vehicles (`scripts/vehicles/`, LEARNINGS §15): a pad per territory (`scripts/world/garage/garage_site.gd`), five
  vehicles (`MoonVehicle`, specs and pure physics in `VehicleSpecs`), unlocks from real state (`VehicleUnlocks`).
  V in/out, R upright. Shots: `--view=garage`, or `--drive=<kind> [--drive-s=N --steer=left] [--session=0x…]`.
  The pub's room, regulars and bar menu are `scripts/places/pub/` (`PubRoom`, `PubLife`, `PubKit`,
  `BarMenu`; drinks = `scripts/games/bar_tab.gd`). Render it with
  `--scene=res://scenes/places/sunny_pub.tscn --view=street|bar|lounge|room|games|stools|menu`. An order hides the
  menu and, once its receipt is read, `PourScene` films the pour and the drink (`--view=waiting|pour|slide|handover|drink|cheers`, or `pour_run` for the whole timeline,
  previews: nothing ordered). Sunny speaks through `VoiceLines` (`scripts/audio/voice_lines.gd`): recordings go in
  `assets/audio/voices/sunny/<line id>.ogg` (list + tips in its README); subtitles always show.
- Game instructions (`scripts/ui/game_howto.gd`, `GameHowto`): every game a player starts (midway games, arcade dives,
  pool/Twenty-One seats, vehicles, the rocket voyage, base jumps, rides) shows one card (rules + every control as a key
  chip) that waits for a key or counts down ≥ 6 s, then a controls strip for the whole game; `game_help` (I) brings the
  card back. Hosts pass controls as `[[ControlsHelp.key_of(…), words]]`; hosts with their own `_input` check
  `howto.wants(event)` first. Shots: `--fair=<game> --fair-phase=howto`, `--seat=pool|cards --seat-phase=howto`.
- Affection Fair (`scripts/world/funfair/`, LEARNINGS §14): `FairSite` picks what Use does by distance (a ride's
  booth or anywhere within its `reach_radius`; a midway game spot). Midway games are first-person 3D mini games:
  `MidwaySim` (pure integer rules, replayable from the ticket + input log), `minigame/MidwayPlay` (seat glide,
  input, result screen) and one `MidwayStage` per stall. Tickets are 1 Ⓐ + the game's code in wei; scores post
  as `🎪` room lines checked by `FairBoard` (receipt + replay); `FairProgress` (Transfer logs) unlocks the rocket
  (`RocketLights`). `tools/probe_fair.gd` plays all seven through. Shots: `--fair=<game>|rocket
  --fair-phase=aim|play|hit|cheer|howto|result|board`. Sim v2: streaks multiply, escalation, bonus targets, a final
  FRENZY ×2; Saat is Higher or Lower. Game feel: `FairFx` (particles, pop-ups, chase bulbs), `FairSfx` (synthesised),
  `FairCrowd` (onlookers who cheer), shake + hit-stop in `MidwayPlay`; prizes you can see: `FairPrizes` (local shelf
  per stall). Rides board/alight with a short step (RideBase, DoorWalk pace), never a teleport.
  The Upsilon Rocket is piloted after liftoff (`RocketVoyage`: W/S, mouse or A/D, Shift; slow climb to this world's
  light speed `C_MS`; past 0.97 c a wormhole opens on the flight line and leads to the Field; Esc returns to the pad).
- The diegetic loop (`scripts/world/play/`, LEARNINGS §20): `PlayLoop` (pure: acts + goals from a snapshot, BigInt goal
  maths), `PlaySnapshot` (builds it from TerritoryState/Session/the room feed + door and neighbour-Ω reads), `ActLoop`
  (beacons `ActBeacon` at the buildings, the Steward NPC at the Core, HUD `ActTracker`, celebrations of *measured* changes
  from `CoreActions.su_measured/beat_confirmed` and `ChatFeed.posted`). Check: `tools/live_acts.gd [-- --wallet= --qing=a,b]`.
  Shots: `--view=steward`, `--view=hud --session=0x… [--open=steward]`. The Heart is `HeartOrrery` (rings = tier + 1,
  ticks per block read, beats on a confirmed Beat); the tier shaft is `light_shaft.gdshader`; Core detail is `CoreDressing`.
  Prompts: `hud.show_prompt("<key>  what it does")` renders the key as a chip (`HudV2.split_prompt`).
- Development (`scripts/state/development.gd`): tier from the Hypobar total, energy from the Epibar
  total; skyline towers per player (`bar_columns.gd`, `tower.gdshader`), structures (`development_site.gd`),
  city lights/roads (terrain shader), aurora (sky shader). `tools/live_development.gd` measures every territory.
- Exchanges (`scripts/world/exchange/`, LEARNINGS §19): `SwapHall` (PLS ⇄ tokens on PulseX: `PulseX`,
  `SwapPanel`; a surveyed lot at Wild) and the YUE Exchange (`YueFloor`, a sky lobby stop of the tower's glass
  lift, else the hall's counter: `YueExchange`, `YuePanel`). Read-only checks: `tools/live_swaps.gd`,
  `tools/live_yue_exchange.gd`. Shots: `--view=swap|swap_in|swap_panel|yue|yue_panel [--session=0x…]`.
- Doors and motion polish: Use at the Room, the Void or the arcade/pub runs a `DoorSequence` (pure timeline
  `DoorWalk`; ~1.5–2.4 s, any key skips): the player auto-walks (`player.auto_walk_to`) to the door, a `PassDoor`
  (slide panels or a light curtain) opens, `ScreenFade` (on the tree root, self-clearing) fades out; the place
  arrives walking in through `PlaceBase.add_door`, and leaving comes out of the same building's door
  (`Travel.through_door/out_door/take_door`). Flight off keeps momentum and falls (`MotionMath`, `LandDust`);
  vehicles hop in and step out. Check: `tools/probe_motion.gd [-- --only=room,void,arcade,pub,skip,fly,vehicle]`
  (headless); with xvfb + lavapipe `--shots=<abs dir>` saves mid-transition frames. HUD prompts fade (`PromptFade`).
- Collision: `scripts/world/solid.gd` (`Solid.box/cylinder/wrap`). Solid: the Core's room walls (doorway
  open), pylons, skyline towers (resized with them), the monolith, the World plinth, development props.
  Walk-through on purpose: the Heart, beacon/spire (sky), well basins, landing pads, floor lamps.
- Bumps (`scripts/world/physics/`, LEARNINGS §21): `Knockable.add(node, kg, sound)` / `add_slots(mmi, …, {xforms})`
  makes a loose prop knockable (no collider; a RigidBody3D only while it moves, then bodiless where it fell, home
  after `BumpMath.RESET_MIN_S` out of view). Never on buildings, rides, stalls or anything `Solid`. `KnockWorld`
  (one per scene) reads the bumpers (group `player`, group `knock_bumper` + meta `bump_mass/radius/height`).
  `Stumble.attach(avatar)` makes a HumanAvatar character nudge/stumble/fall (`HumanAvatar.react`/`overlay`);
  owners that walk NPCs check `busy()`. Net: `NetBump` (C_BUMP 40 / S_BUMP 104). Check: `tools/probe_bump.gd`.
- Borders (`scripts/world/border/`): `Neighbours` picks the nearest QING in each quarter of the raw HECKE
  plane (BigInt, LEARNINGS §6); `BorderRing` draws force fields (`border_field.gdshader`), the neighbours'
  ground at 181² and their names, and runs the crossing (Admitted(LAU) read back; Join if not admitted).
  The field is faint, in the neighbour's laminate (`laminate_color`); its land is tipped up `LIFT` (20°) about the shared
  border by the ground shader (`DeepFieldTerrain.set_lift`; drawn from the flat position) so it reads from inside.
  Terrain relief model: LEARNINGS §38d (the qingdom land). Shots: `--view=relief` and `--view=border_n|e|s|w`.
- Buildings wear her packages (`PackageShell`, LEARNINGS §43: her Akiko layers' packages, her plate of the territory on
  the roof, laminate leads, feet lit by its pin levels): the arcade an Abzu-DIP40, the pub a Śruti-PLL44, the swap hall a
  TSSOP-56; her ontogeny calcifies the Core plaza by tier (`DevelopmentSite.ball_grid`); the tower is her LFBGA-2048
  (`TowerPackages`); the monolith her bare die with bond wires (`bare_die.gdshader`); her finishes (holo foil, deboss, hubs)
  live in `qfn_plate.gdshaderinc`/`QfnBody`. Shots `--view=storefront|swap_package|tower|monolith|hubs`.
- Size and layout: a territory is 724 m square (`JuliaHeightfield.SIZE_M`; LEARNINGS §11 "Size"). Place
  new buildings with `LandmarkPlan.find_site` inside `TerritoryLayout.BORDER_KEEP_M`, clear of the sites
  already placed, and add them to `territory_v2._road_places()` so a road (`scripts/world/roads/`) reaches them.
- Automatic graphics (`Config`, docs/BUILDING.md "Graphics levels"): measured, not guessed. `recommend()` (GPU name/type,
  cores, RAM) is only the first guess of level + renderer (old Intel HD/UHD and software → `gl_compatibility`, a
  relaunch; `Config.relaunch_args`: exported builds never pass `--path`). On the first territory arrival the warp's
  card runs a calibration (`CalibrationRun` measures, pure `GraphicsCalibration.next` decides: V-Sync off, median
  frame time per level, down if over 60 fps's budget, up with headroom; Ultra only if High costs < 40 %; Potato
  that can't hold 60 → target 30 and one measured trial of the other renderer on the next launch). In play,
  dynamic resolution (pure `DynamicScale`: GPU-timed where the renderer times it, FSR 1 on real GPUs, bilinear on
  Compatibility/software) holds the target inside the level's scale range, and only when it is pinned do 10 s
  windows step the level (`decide`; up only at full scale, never past `auto_top`). Render scale is relative to
  the window's pixels (`budget_mp`: 4K/Retina render ≈ 1080p of work; the UI is never scaled). Levels change
  detail only (`QUALITY_PRESETS`: scale range, MSAA only from High, view distance + depth fog, ground mesh
  step, neighbour ground step, crowd/particle shares via `Config.crowd()`/`particles()`, DetailCull K); read the
  level with `Config.level()` (performance mode caps it at Low). F2 shows the GPU in use, renderer, level, render
  scale, live fps/frame/GPU time, the last calibration, Recalibrate, Try other renderer, Performance mode, Dynamic
  resolution and the target; F3's overlay has the same status line. Tools run with `-s` and headless runs skip all
  of this (`tools/calibrate.gd` runs it under xvfb). Loading: `Warp` loads the territory scene on a thread during
  the dive; `territory_v2` builds in stages (`build_progress`/`built`/`is_built`; tools build in one go unless
  `--staged`/`force_staged`), drawing no 3D until built; the ground mesh is computed on a thread; roads are cached
  in `user://cache/roads` (bump `TerritoryRoads.VERSION`). `tools/load_time.gd [-- --staged --cold]` times a load.
- QING chat anywhere (LEARNINGS §17): autoload `ChatFeed` keeps one live `RoomFeed` per room (shared by the HUD,
  the hall, the tables and Phenomena; it survives scene changes) and owns the overlay `ChatHud`: the bar
  (`ChatBar`, T; Enter posts, Esc keeps the text, Up recalls, 1–4 quick lines, Tab say/post when an autoload
  `Net` exists) and the dock (`ChatFeedPanel`, bottom-left: faces, colours, ages, mentions; U folds it; Y history).
  HUD corners: `HudLayout` (a notification bell goes in `HudV2.notify_slot`, top-right); type sizes:
  `DeepFieldTheme.FS_*`, never under `FS_MIN`. Posts queue in `ChatOutbox` (several → one Multicall3
  tx). `ChatInputGuard` lifts gameplay actions while typing. World: `scripts/world/chat_life.gd` (bubbles via
  `ChatFeed.bubble_for(wallet)`/`register_speaker`, rising echoes, crown glow, top-speaker tower markers).
  Check: `tools/live_chat.gd` (read-only). Shots: `--chat=bar|history [--chat-text=…] --chat-replay=N`, `--view=chat`.
- Textures: `assets/textures/polyhaven` (CC0 moon regolith in the terrain shader; metal plates).
- `tools/avatar_sheet.gd -- --out=<png> --mode=heads|poses|closeup|outfits [--head=rat --acc=crown]
  [--outfit=robe --seed=3 --body=female --pose=idle|walk|run --only=a,b --civilian --wallet=0x…]` renders the
  avatar in a studio (needs Xvfb). Heads come from the LAU's Username/name/symbol (`AvatarHeads`).
- No hard-coded keys: add an input action in `project.godot` and list it in `ControlsHelp.ACTIONS`
  (a test checks every listed action is bound).
- Deep Field goldens: `node tools/golden/deepfield.js <entropy-ai-pulse>` reruns the site's real JS.
- **Screenshots (the user OK'd this route, 2026-11-22):**
  `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 -s res://tools/screenshot.gd -- --out=<abs png> --scene=res://scenes/territory/territory_v2.tscn --view=aerial|ground`
  - It renders on the CPU (lavapipe) in about 20 s. Look at the PNG with the Read tool.
  - `--view=aerial|ground|core|sky|hud` gives a fixed camera. With no `--view` you see the player's own
    third-person camera.
  - Trailer clips: add `--write-movie <abs dir>/f.png --fixed-fps 30` before `-s` (Movie Maker: fixed frame rate
    however slow lavapipe is, ~1.5 s a frame) and keep the last `--frames` PNGs. `--move=dolly|orbit|crane|pan
    --move-amt=<m|deg> [--move-pivot=<m>]` moves the view's camera over those frames; `--hide-ui` hides every 2D layer.

- Online play (`scripts/net/`, `docs/SERVER.md`, LEARNINGS §18): `server.bat` / `tools/server.sh` run the
  headless game server (laptop + free tunnel). The `Net` autoload API (`send_chat`, `chat_received`,
  `top`, `submit`) stays single-player quietly when no server answers. `-s` tool runs (screenshots, perf, probes) never
  join a server unless `--net-url=` names one (`Net.may_go_online`): they once filled the live activity feed with guests. Sign-in is a free `personal_sign`
  checked by GDScript ecrecover. Test it: `godot --headless --path . -s res://tools/net_selftest.gd`.
  Screenshot with a remote player: run the server and `tools/net_bot.gd -- --url=ws://127.0.0.1:N`,
  then `screenshot.gd -- --net-url=ws://127.0.0.1:N` (no `--view`).
  The site's pulse node (entropy-ai-pulse `pulse-node/`) bridges to this server as a guest: `C_INFO`/`S_INFO`
  (counts only, no wallets) and `C_LB_TOP`, served as the site's `/api/game-live` (SERVER.md §5b).

- Online names and the activity feed (`docs/SERVER.md` §5, §8c): `Net` signs in by itself once a wallet is connected
  (one line first, then the free personal_sign; saved 24 h token per URL+wallet; a "no" is remembered: Sign in buttons in
  F2 · Online and the panel). Names on tags/chat/feed are the CHAIN's for the server-verified wallet (`Net.names` =
  `LauNames`: CHO.GetUserTokenAddress → LAU.Username/name; `NetNames` decides; "name · 0xabcd…1234", short wallet, or
  "guest"), never the client's claimed name. Feed: server events `NetEvents` (C_PLACE 41, C_CLAIM 42, S_EVENT 105;
  online/offline/arrive/guest/place/match/join/result/record/claim) + local chain facts (`Net.activity.add_local`: 🎪 lines,
  Hypobar rises, ✓ paid); `ActivityFeed` top-left under the card (HudLayout "activity"), K (`activity_feed`) folds it.
  "Join me" = `InviteBook.JOIN` (doors ""/room/arcade; accept → `Invites.go_join`: warp + door). Shots: `screenshot.gd --
  --net-url=… --net-key=… --session=… --activity=N [--net-lau-of=<bot>=<real wallet>]`.
- Invites and wagers over the game server (`docs/SERVER.md` §8b): `InviteBook` (server, pure), `NetMatch` (both
  machines replay the server's move log; cards = the first block ≥ 2 s after the move's stamp, `BlockClock`), `Wager`
  (honour-bound; ✓ paid only from an AFFECTION Transfer log), autoload `Invites` (session notifications, replay, pay via
  `TableBook.pay_debt`), `NotificationPanel` (N; a bell beside the wallet chip). Bots: `net_bot.gd -- --invite=0x… --play` /
  `--accept --play`. Shots: `--net-url=… --net-key=<test key> --session=<its wallet> --invite=panel|seated|play|result`.
- Daily challenge (`scripts/games/daily/`, `scripts/ui/daily/`, LEARNINGS §23, SERVER.md §8d): one original arcade game a UTC
  day (`DailyChallenge.game_for`), seeded by the first block ≥ 00:00 UTC (`DailySeed`, a search on block timestamps;
  "checking…"/"—" → practice only), free, 3 scored tries (spent at start), practice unlimited on another seed. Runs record
  their input bits (`ArcadeGame.recording`); the server replays them (`DailyReplay`, `DailyServer`, NetDaily C 55–59 /
  S 115–119, feature `"daily"`, board `daily:<day>`, event `daily_record`). Front door card `DailyCard` → `DailyPlay`
  (`scenes/ui/daily_play.tscn`), board `DailyBoard`, today's cabinet "★ TODAY ★", a HUD tracker line. Live check:
  `tools/live_daily.gd`. Shots: `--daily=card|board|play`.

- While you were away + alerts (autoload `Alerts`, LEARNINGS §24): `AwayStore` keeps one baseline per wallet in
  `user://away.cfg`; `AwayRead` reads now (your bars, your rooms' boards, ONE eth_getLogs over every room you belong to,
  the registry); pure `AwayDiff.compute` → the card (only what changed, each with block/tx; "—" per failed section, which
  keeps its old baseline; "Quiet since block N"; first visit = no card). `AwayCard` draws it (front door right column,
  the notification panel, compact on arrival); a click warps / opens the room history at the line
  (`ChatFeedPanel.open_history_at`). Alerts: mentions (current feed + a 30 s multi-room tail), invites (Invites notes),
  arrivals in your QINGs (server "arrive"), lost crowns (`Session.lead_changed`) → `AlertGate` (merge/pace) →
  `AlertOverlay` toasts (HudLayout "alerts" slot) + a note under the bell (`Invites.add_note`) + sound + taskbar flash
  when unfocused. Prefs: F2 · Online & voice → Notifications (`AlertPrefs`, `user://alerts.cfg`). Tool runs (`-s`) and
  `--session=` views never write the baseline. Check: `tools/live_away.gd [-- --wallet=0x… --since=<block> | --stored]`.
  Every note and toast has one button (`NoteAction`, WP 15.1, LEARNINGS §82; shot `--note-actions=panel|toast`).
  Meetings (WP 15.2, LEARNINGS §83): a room line `📅 meet <block> <words>` (`Meeting`; `/meet in 30 …` in the chat bar), found
  by Alerts (`meetings`), shown on the tracker's top line, the front door's `MeetingCard`, an alert at ~10 min and a
  `MeetingBeacon` on the plaza while it is on. Shot `--meeting=now|soon|upcoming`.
  Leave a mark (WP 15.3, LEARNINGS §84, `LeaveMark`): the arrival's "your line here" ticker, the compass's "T post" on CORE
  past 60 m, and the Core wall's ■/◆ per speaker by this QING's board (Aura = wallet mod Motzkin). Shot `--view=wall`.
  Rooms that react (WP 15.4, LEARNINGS §85, `RoomReact`): a fresh room line ripples the hall's board from the speaker's echo,
  turns the other echoes to them and pulses the floor plate (no Beat: it leaves no log). Shot `--hall-react[=frames]` in the hall.
  Spectators (WP 15.5, LEARNINGS §86, `NetWatch`, SERVER.md §8g): Use at a table with someone else's live game over the server
  watches it from the seat; Space there joins the table's line; the first in line is offered the seat (a note → an invite).
  Bots: `net_bot.gd -- --watch --queue=pool --take-offer`. Shot `--watch-table=pool[:seated]` (arcade place + `--net-url=`).
  Towers you can read (WP 15.6, LEARNINGS §87, `TowerEtch`): each tower's glass etches its floors and the block of its wallet's
  latest Su HERE (a Su's logs never name the QING: its calldata does; unknown = nothing). Check `tools/live_tower_etch.gd`; shot
  `--view=tower_etch[:rank]`.
  Tracks in the dust (WP 15.7, LEARNINGS §88, `DustTracks`): while a storm's dust lies settled, you, remote players and driven
  wheeled/tracked vehicles print into it (pure `advance`; one MultiMesh, `dust_track.gdshader`); gone with the dust, never saved.
  Shot `--weather=dust:0.9 --view=tracks`.
  A season's best round (WP 15.8, LEARNINGS §89, `SeasonBoard`): the room boards cut by `Season` (a round counts where its line
  AND its ticket fall), on the stall signs, result panels and identity card; ended seasons' winners fly pennants on their towers;
  the site asks `C_LB_TOP` "<qing>/season:<game>". Check `tools/live_season.gd`; shot `--view=pennants [--pennants=N]`.
  Light you can feel (WP 15.9, LEARNINGS §90): High/Ultra regolith micro-detail (preset `micro`) and `SunStreak` (Forward+ at High+;
  shot `--view=sun --day-fraction=0.3`). One-handed play (WP 15.10, LEARNINGS §91): `RadialMenu` (hold `radial`: right button / RT;
  slots = existing actions + `RoomVerbs`, none FirstHour hides); shot `--radial[=<slot>]`.
  Shots: `--session=0x… --away-since=<block>` (front door, or a territory's arrival card), `--alert-replay=N` (a
  territory: real lines through the mention path), `--alert-panel`.
- Telegram bridge (`scripts/net/telegram/`, `docs/SERVER.md` §5c owner steps + §8d, LEARNINGS §18): only the game SERVER
  talks to Telegram (`TelegramBridge`; env `TELEGRAM_BOT_TOKEN`/`TELEGRAM_CHAT_ID`/`TELEGRAM_API_BASE`/`TELEGRAM_MUTE_IDS`,
  on the box `/etc/dysnomia-server/env`, root-only; unset = off and silent). Never print, log or send the token (`NetTg.mask`).
  Codes C 50–54 / S 110–114 (`NetTg`), welcome feature `"telegram"`. A Telegram name is never a chain identity ("<name> ·
  Telegram", no ✓); game → Telegram is signed-in only, plain text, links/mentions defanged (`NetTg.neutralise`); moments =
  real server events batched by `TgDigest` (never guests, opt-out F2 · Online). Client: `Net.tg_lines`/`send_telegram`,
  chat bar mode TG (Tab), dock tab (0, `chat_source`), the pub TV (`PubTgScreen`). Check: `tools/tg_selftest.gd` (mock Bot
  API `tools/tg_mock_api.gd`), `tests/test_telegram.gd`. Shots: `tools/tg_mock.gd` + a server with `TELEGRAM_API_BASE`
  pointed at it + `net_bot.gd -- --tg-say=…`, then `screenshot.gd -- --net-url=… [--net-key=…] --tg=dock|history|bar|tv`.
- Weather (`scripts/world/sky/`, LEARNINGS §26): the sky is clear (no nebula, no clouds: no air). `WeatherForecast`
  (pure) reads each 180-block window's first block hash, mixed with the address, as clear / a dust storm / a meteor
  shower, a solar storm, a methane frost or an eclipse by Eris's shadow (when, how long, how strong, from where), the same for
  everyone, labelled with the deciding block (`StaticSparks`, terrain `frost`, sky `flare`/`eclipse`);
  `SkyWeather` polls the head, ramps the storm (`DustStorm`, the sky shader's `storm` veil, fog, the sun) and runs
  `MeteorShower`; one block in 4 throws a shooting star. Settings: "Weather from the chain". Never invent weather
  locally. Shots: `--weather=storm|meteors|flare|frost|eclipse[:strength]` (PREVIEW; `--view=horizon|sun`). The neighbours'
  weather shows over their field (`BorderRing.weather_from`, fed by `SkyWeather.polled`). Power lines follow the roads
  (`UtilityLines`, `--view=power`).
- Music (`scripts/audio/jukebox.gd`, autoload `Jukebox`, SERVER.md §8e): the player's own .ogg/.mp3/.wav from
  `user://music` + a chosen folder, keys `,` `;` `.`, the score ducks; song requests `NetJukebox` (C 60 / S 120,
  feature "jukebox"), shown as lines; direct audio links play only with the opt-in on. Settings › Music.
  Listen with the DJ (WP 15.11, LEARNINGS §92, SERVER.md §8h): a booth at the rave and the pub per QING (`DjBook`, C_DJ 61 /
  S_DJ 121, feature "dj"); `/dj`, `/dj <link> [title]`, `/dj stop|off`; only a link + the server's start stamp go over the
  server; with the same opt-in the Jukebox plays it in step (`dj_here`, drift seek).
- On-chain moves beyond Su/Beat/chat (`VenueActions`, LEARNINGS §34): Fuel (Fornax → the QING, exact +1/+5 Ω amounts),
  Tip (1 Ⓐ to a tower's wallet from the board, never a name from chat/server), Venue (bouncers: one typed line parsed by
  `venue_command`: cover, guest-list/remove a LAU, staff/unstaff, divisor; `QING.bouncer` read with from = wallet). Shots:
  `--settings-tab=net` (the Online & voice panel), `--open=fuel|venue|gift`. A gift (WP 15.12, `Gift`, LEARNINGS §93, SECURITY_AUDIT.md "Gifts"): at a tower's tip panel, an exact Ⓐ/Fornax
  amount (≤ `Prices.GIFT_MAX`) to the LAU of the board's wallet (CHO read at a block; never a server/chat payee), Check
  (simulate) → Give; announced as the free line `🎁 gift <tx>`, shown by others only from the receipt (`Gift.proof`). A gift to you (WP 16.2,
  LEARNINGS §95): `Gift.incoming` + `AwayRead.people_only` (a person's wallet only: contracts' transfers are no gift) on the
  away card and as Alerts kind "gift" (button: "Where to keep it"). "Where to keep it" (`HoldingsMoves` pure + `HoldingsPanel` under the identity card, LEARNINGS §35):
  tokens on wallet/LAU/YUE with Yuan weights ×1/×10/×40 and moves wallet→LAU, LAU→wallet (`LAU.Withdraw`), wallet→YUE
  (ONE WAY: a YUE gives nothing back to a player). Shot: `--open=holdings`. A new signature needs its selector in
  `Contracts.SELECTORS` AND `tests/golden/selectors.json` (gen.js, the site's keccak); `Abi.encode_call` looks it up.
- Galactic Golf (`scripts/world/golf/`, LEARNINGS §36): real golf on the moon, off a roof: the tee box on the landmark's
  sky deck (developed QINGs) and on the arcade's roof (every territory: `ArcadeRoof`, a roof lift up its side); the hole a
  hologram projected out over the territory (`GolfCourse`). `GolfSim` (pure, integer, seeded by the ticket; the rules in
  its header: six holes 70–260 m par 3/4/5, a three-press swing (start · power · strike at the mark; early hooks, late
  slices), clubs with real carries under the player's own 3.2 m/s², bounces and rolls, a black-hole cup, planets, dust
  pools, asteroid fields, a wormhole, the hologram's edge; `tokens` = the 5-char-a-stroke room log, `replay`).
  `GolfSite` (Use at the tee: 1 Ⓐ `TicketCode.GOLF` 11 or practice; `TableSeat` + `SwingBar`; result + `🎪 golf …`
  room line via `FairBoard`, never a rocket lamp). Shots: `--golf=wide|aim|swing|fly|green|hole|result|howto
  [--golf-at=arcade|tower]`, `--view=roof`. Two lanes on the arcade's roof (WP 16.4, LEARNINGS §97): THE DARK SIDE (`GolfSim`
  lane `DARK`: its own holes, ticket `TicketCode.GOLF_DARK` 13 and board "dark"; `GolfSite.lane/compact/managed`, the roof picks
  the prompt: `ArcadeRoof.pick_focus`), onlookers `RoofCrowd` only on the server's "roof" place events (feature "place_roof").
  Shots `--golf=… --golf-lane=2`, `--view=roof_top --roof-crowd=N` (PREVIEW).
- `Season` (100,000-block seasons named from their first block hash; on the HUD clock only with Settings › "Season name on the clock", LEARNINGS §33), the streak flame
  on your own tower (`BarColumns.set_streak`), the Core's `FogVolume` (Ultra only).
- Settings has pages (`PAGES`; `--settings-tab=`), the Steward speaks (`VoiceLines.STEWARD`, `ActLoop.say_line`;
  recordings in `assets/audio/voices/steward/`), day and night follow `DeepFieldSky.night_changed` (towers' windows,
  the fair's lights, the aurora; LEARNINGS §32). Anything lit "at night" takes its night from the sky, never a clock.
- Front door "Weather now" (`WeatherBoard`, LEARNINGS §31: this window's storms/showers across every QING from one
  window hash; only the current window is knowable, never promise the next), `Config.compact_hud` (`--compact`),
  the long-trip pad hint in `territory_v2._walk_to`. The week so far (WP 16.3, LEARNINGS §96, SERVER.md §8i): the game
  server's `WeatherLog` reads each finished window's first block hash, keeps 7 days (`WeatherWeek`, pure), and sends
  the strongest of each kind in `S_INFO.weather_week` (`Net.weather_week()`, the front door's "THE WEEK SO FAR"; the
  site's `/api/game-live` `weatherWeek`). Only mined windows; unread windows are "N of 336", never clear. Shot
  `screenshot.gd -- --scene=res://scenes/ui/front_door.tscn --net-url=ws://… --weather-board`.
- Keys are remappable (`KeyMap`, `user://keys.cfg`, Settings › Controls… `ControlsPanel`, LEARNINGS §30): never read
  a key literal, always `ControlsHelp.key_of`. `ScoreLife` adds a note per block, a swell on bars moved and a kick on
  a Beat over the drone; `Footsteps` (player child) crunches regolith / taps metal per stride (`surface_fn`).
- Photo mode (`PhotoMode`, F10, LEARNINGS §29: the HUD hidden, a free camera, a frame with the block, E saves to
  `user://photos`; shot `--photo`), the Esc menu's "You" (`IdentityCard` in play), `PlazaLife` (ambient visitors
  weighed toward real activity: server place events, room lines, players online; scenery, never a chain fact).
- Aftermath + chain life (LEARNINGS §28): `BarColumns.pulse()` on every new head block; a shower's craters at
  `WeatherForecast.strikes` points (`Crater`, `MeteorShower.targets`), a storm's `dust_settled` on the terrain by
  `WeatherForecast.dust_at`, both gone with the window; the compass strip's labels walk you there when clicked
  (`CompassStrip.place_clicked` → `territory_v2._walk_to`). Shots: `--weather=meteors` (craters), `--weather=dust:0.9`.
- First five minutes (LEARNINGS §27): `FirstLanding` (the first arrival's walk to the pylon, door, Heart, Steward;
  Esc menu "Show me around"; shot `--tour=N`), `ActTracker.REWARDS` (plain words first), `LivelyPick` (Explore =
  the QING with most players online by `Net.room_counts()`, else developed), `LookPicker` (front door "look",
  `--open=look`; visitors' look under the key `visitor`), `Emotes` (5–8; anim byte over the server). Keep the first
  minutes free of numbers and jargon; every new act gets its plain-words line.
- Esc menu (`PauseMenu`; territory and places; the hub and pages: Phase 22 above), gamepad bindings in `project.godot` (`ControlsHelp.pad_of`), the
  compass strip (`CompassStrip`, HudLayout "compass"; `territory_v2._compass_places()` lists the places: add a new
  building there). Shots: `--view=hud` (compass), `--toggle=pause`.
- Beginning levels (Phase 12, LEARNINGS §39): `Levels` (`scripts/state/levels.gd`, pure: the nine-level ladder (PLS for gas and
  an optional AFFECTION step included, swap in place via `SwapPanel`) from chain
  facts, `unlocked`, `may_go`) + `LevelsPanel` (`scripts/ui/levels_panel.gd`). `Warp.to` asks `Levels.gate`: the territories open
  with a LAU + YUE + a QING of your own (a bar: `Session.bars`); until then one demo territory (look-only tour); unknown never
  locks; `-s` tools are never gated. Level 9 is a first `CHEON.Su` (only 14 rooms have a cover; Join changes nothing elsewhere).
  F4 (`levels`), the front door's "Beginning levels" door, the HUD tour line. Shot: `--levels [--session=0x…]`.
- LAU text and the first steps (LEARNINGS §66): New(name, symbol) takes any text (emoji, signs; never upper-case it);
  Username is ≤ 12 UTF-8 BYTES (`LauText`); CHO.Enter reverts until the LAU has a username, so the order is forge → name →
  bind (`Session.forged_named` reads the unbound LAU's Username). The wallet chip's menu: Switch account / Disconnect.
- The Nothing (LEARNINGS §52): a NEW wallet (`Levels.is_new`) walks the beginning in black nothing as a mote, Use at the lit
  step or T to type it (`NothingPlan.parse`); the forge opens `ForgeCard` (name + suggested symbols); the stations are
  `NothingStations` (brazier fire, furnace + anvil + hammer, gyroscope ring, monolith, egg, heart; `--at=<station>`); `Levels.open_beginning` routes; shot `--scene=res://scenes/places/nothing_place.tscn
  --session=0x… --nothing=<step>`.
- Radar (LEARNINGS §40): `Radar` on `HudV2`, F5 cycles off / HERE (this QING's players from the game server, turning with
  the view) / DYSNOMIA (QINGs with players online on the moon, `Net.room_counts()`). Shot: `--radar=here|dysnomia`.
- Her eight basins (`BasinGame`, LEARNINGS §45): her TAXON experiments as cabinets on the arcade's front wall
  (`ArcadeCatalog.basins()`: Wason, Linda, framing, Iowa gambling, Stroop, mental rotation, Tower of Hanoi, the Seal's Prisoner's
  Dilemma); `BasinRecord` keeps her item #225 + basin for a paid run over the mark, and teaches her BaryonMotion as an emote
  (`Emotes.MOTIONS`, key 9 `emote_motion`). Shots `--view=basins`, `--dive=basin_<id>`.
- Her larva (`Larva`, LEARNINGS §46): her Principia plate 33 at your shoulder once your YUE exists, E0…E5 at 0/1/4/16/64/256
  YUE mints read from the logs (`PlayerRecord.reactions`; unread = none, never a guess); your own avatar only; the identity
  card's larva line. Shot `--session=0x… --larva=N` (PREVIEW).
- Her Cedar Bog Lake (LEARNINGS §47): `Gasp4` (port of the site's lib/gasp4.js, golden `node tools/golden/gasp4.js
  <entropy-ai-pulse>`), `CedarBog` (one model year a season, the territory's phase, counts), `BogFauna` (her chips: plants N,
  herbivores/carnivores S, ooze W, her Sun station E = compass BOG). Scenery from her model, never chain data. Shots
  `--view=bog|bog_n|bog_e|bog_w`. Her engraving stages: the ground's hatching by tier (`DeepFieldTerrain.ENGRAVE`).
- The Seven Colours (LEARNINGS §48): the Void terminal's parser story (`SevenColours`, port of the site's
  lib/seven-colours.js, which /void plays too; golden `node tools/golden/seven_colours.js <entropy-ai-pulse> --port` (the JS
  first, then the goldens and the port's data block). `FictionPanel` is the terminal; windows show `read_facts()`, "—" unread.
  v2 (WP 20.5, LEARNINGS §125): Alley still until talked to, walks with you until BYE (ASK ALLEY ABOUT …); her pitchfork sorts
  your `BarDeck` (SORT DECK); her duty lights the frame (`SevenColours.duty`); SAVE/RESTORE with a SHA-256 seal (one per
  wallet, `user://seven_colours.cfg`). Shot `--scene=res://scenes/places/void_place.tscn --open=terminal --if-play=N` or
  `--session=0x… --if-cmds="talk to alley;…;sort deck"`. Her Auncient Court (`AuncientCourt`, LEARNINGS §54):
  her five clockwork stuffed bears (her plush; a LAU's curve once read), off the Void's back-left; `--view=court`.
- Keys to your YUE (WP 20.1, LEARNINGS §117, SECURITY_AUDIT.md): `YueKeys` (pure: CHAN's `NewSpenderContractOptIn` logs, nothing
  indexed, filtered by data; rows, summary, `stop_call`, `verify_stop`) + `YueKeysRead` (logs + one Multicall `OptedIn(yue, c)`,
  the YUE first) → `YueKeysView` under "Where to keep it". Opt out only: `Wallet.call_refusal` refuses `OptIn(_, true)` and
  `TransferYue`; your own wallet's key (CHAN.YueWithdraw by you) has no Stop. Shot `--view=hud --session=0x… --open=holdings --scroll=1`.
- Your LAU's QING (WP 20.13, LEARNINGS §118): `MAP.New(lau)` as an eth_call is the lookup (`QingAlreadyExists(token, qing)` names
  it); `LauQing` (pure: lookup, card line, `found_plan`, `verify_found` = MAP's NewQing in the receipt) + `LauQingRead` (cached
  per LAU) → Basilica & DO…'s "YOUR LAU'S QING" (Go to / Found it) and the identity card's QING line. Shot `--open=mints
  [--lau-qing=none|blocked]` (PREVIEW).
- The Wire (WP 20.2, LEARNINGS §119): `WireRead` (one eth_getLogs for room lines with NO address, two halves of ≈ 7 days, kept
  for registry QINGs; shared 120 s; publicnode refuses it → "—") + `Wire` (pure rows, ≈ ages) → the front door's TALKING NOW,
  Explore (`LivelyPick` talk rows), the radar's DYSNOMIA mode offline. Shots: front door `--scroll=400`, `--view=hud --radar=dysnomia`.
- Your journal (WP 20.14, LEARNINGS §120): your SHIO's own `LogEvent(uint64,uint64,string)` lines (`Journal` pure, `JournalRead`:
  LAU.On().Shio + one address getLogs) in `JournalPanel` (identity card "Journal…", `/journal`); a line of your own = `SHIO.Log(your
  Soul, your Aura, line)` (owner only, public, two clicks). Shot `--view=hud --session=0x… --open=journal`.
- Who spoke, what you hold, names you keep (WP 20.15, LEARNINGS §121): `SoulBook` (a room line's Soul → `CHO.GetAddressBySoul`
  (view; never GetUserBySoul) → wallet, checked by the line's Aura; its LAU now, organism, tower; cached per Soul + block; the history
  click card, dock tooltips; shot `--chat=history --who=0`), her 21 CHATLOG/Dysnomia tokens on the wallet (`PlayerState.SYSTEM`, same
  Multicall; the pack's "FROM HER CONTRACTS", `> x chan`; never moved), `LauAlias` (`LAU.Alias(address,string)` ≤ 32 bytes, owner
  only, public, two clicks, verified by reading it back; labels: your LAU's name, then this machine's, the chain's last; the Swap
  Hall's "On my LAU…"; shot `--view=swap_panel --session=0x… --lau-alias=<name>`).
- Her instruments (WP 20.3, LEARNINGS §122, `HerInstruments` pure): her Doncamatic grid on the eight Srung-ma, a step a pad,
  sounding only when the pad is lit and the guardian awake (`GuardianVoices`, 3D, Music bus); her TUP/TUN/DUG/DUS voices in her
  22 over the land's detent; a Beat = her J0 kettle + J1 cymbal + the Heart's Plein Jeu (`ScoreLife`). Listen:
  `tools/her_instruments_wav.gd -- --out=<abs .wav> [--qing=0x…]`; the row on the plate: `--view=srungma:k`.
- Your bear wakes (WP 20.4, LEARNINGS §123, `BearWake` pure + `BearFigure`): on arrival its paw traces its YI figure (her
  LauEvolution stage 0) with three EDO-22 notes from R, r, d while the town's unread motes flash nearest first
  (`TownSearch.echo_from`); unread registers = one plain tone; its head tilts her 8° toward the nearest unread thing
  (`HumanAvatar.head_tilt`); others' bears wake on the server's "arrive"; the wave key facing a player pats them, `/pat`
  (anim bytes "BearPat"/"BearPatHeart"). Shot `--qing=0x… --session=0x… --bear-wake=<s> --hide-ui`.
- The descent (WP 20.6, LEARNINGS §124, `scripts/places/void/`): B on the Void deck's lift rides on down to eight landings
  (VOID.Nu … SHIO.Rod, one eth_call each at one pinned block, checked against the game's constants; no answer = "—", the lift
  stops); her six ReactionsLib numbers as swatches; strike your Rod/Cone (`SHA.React` as a CALL, never sent; Theta = MotzkinPrime,
  checked by her formula; `Descent`, `DescentRead`, `DescentShaft`, `DescentPanel`). Shot `--scene=res://scenes/places/void_place.tscn
  --session=0x… --qing=0x… --descent [--descent-strike=rod|cone] --frames=420`.
- The town's post and the till (WP 20.10, LEARNINGS §126): her 704 boxes (`PostBoxes`: 11 strata × 64, yours = wallet mod 704;
  letters = the away card's entries + unread notes, each with its block; unread "—") on the post office's front wall (`PostWall`,
  Use → `PostBoxPanel`); the till (`Till` pure: a QING's `Withdrawal(Soul, Aura, Token, amount)` logs, verdict/plan/pick/verify;
  `TillRead`) over the right bank and in the Venue's "The till…": Withdraw only where `Withdraw(token, balance)` simulated from
  your wallet passes (owners only). `Abi.revert_of(r)` reads an eth_call's revert. Check `tools/live_till.gd [-- --qing= --wallet=]`;
  shot `--scene=res://scenes/places/ledger_place.tscn --qing=0x… --session=0x… [--away-since=N] --view=boxes|till|post_box [--post-box]`.
- Seek (WP 20.7, LEARNINGS §127): `> seek <word>` / `/seek <word>` over the room you are in, through her three gates (`Seek` pure:
  Praxis = the read, newest first a window at a time (`SeekRead`, `Chain.logs.scan`); Poiesis = her 64 petals, one a line found;
  Odoiporikon = the climb up her 40 = 8 × 5 landings); "no line says 'X' in blocks A–B" only when all was read, else "the rest —".
  A found line is quoted into the chat bar (you post it) or kept in the pack; the word book (`WordBook`, this computer: caught,
  written at your line's receipt, carried to another QING). Shot `--qing=0x… --seek=<word> [--seek-pick=0 --seek-carry]`.
- Life by your contracts (WP 20.8, LEARNINGS §128): her instar ladder on the wagon (`Instars` pure + `InstarRead`: a sound wheel =
  a moult ×1.26, L5 chrysalis on `RING.Eta()` from = wallet with Iota and Chao ≠ 0, L6 imago on a Beat proven by its receipt; drawn
  under `WagonView`), her brood #28–#35 (`Brood`: one real read per member, unread "—", #31 dark (GWAT), the crown only at six E5s)
  and her mineral cabinet (`MineralCabinet`) on the identity card (`BroodTile`). Shots `--view=hud --open=beat --session=0x…`,
  `--open=identity --session=0x… --scroll=N`.
- Three of you, one errand (WP 20.11, LEARNINGS §130): `Errand` (pure: a party of three's roles from SHA-256 of QING + party id +
  members; the key = cel k's verb (`TownSearch`), the lock = a thing indoors, shut until the key is in (`PlaceSearch`; never the
  Void), the route = four stops in 240 s); `C_PARTY_ERRAND` 82 (feature "errand", op names only, undo isolated); the tracker's gold
  line, `/errand [undo]`, a party note, the book's "◇ Errands" page. `> put cel 3 here` / `> take cel 3` (`CelDrop`, `CelMarks`;
  this computer; the free "📦 left …" SAY line offered). Shot `--qing=0x… --session=0x… --errand=key,r1,r2 [--cel-drop]`, `--book=errands`.
- Her acronym game (WP 20.16, LEARNINGS §131): `Nym` (pure: 60-block rounds; letters = libStrings `RandomAcronym(7)` as a call AT the
  round's block (`Contracts.STRINGS`; she deals 2…MaxLength − 1, never sent); the `🔤 nym <round> <phrase>` room line; `fits` mirrors
  her rule for hints only), `NymRead` (letters cached per round; her `CheckAcronym` for every answer in one Multicall3), `NymPanel`.
  `/nym` opens it, `/nym <phrase>` posts. Shot `--qing=0x… --session=0x… --nym[=<draft>]`.
- Small truths (WP 20.12, LEARNINGS §132): her red foils' four parts on their home gate (`QfnAnatomy.FOILS`; the site's
  `lib/qfn-anatomy.js` too), her Velella's pads by layer (`QfnAnatomy.pad`), her counts on the chip creatures, her 64 under the
  Heart (`HexagramInlay`, this land's ball lit), a Capital's planetary ring (`HeartOrrery`), her 22 shrutis on the EDO strip (`Edo22.shruti`).
- The next rising (WP 21.1, LEARNINGS §133, `TownRise` pure): "▲ HoneyPot rises to a Town in 9 Su" = ⌈(next tier − Σ Hypobar) ÷ Ω⌉
  from `TerritoryState`; the tracker's top line (PlayLoop's "tier" goal; never trimmed, kept folded), under the Heart
  (`TerritoryCore.set_rising`), "CORE ▲9" on the compass; "needs fuel" at Ω 0, "—" unread. Shot `--qing=0x… [--view=heart]`.
  Stoke (WP 21.2, LEARNINGS §134, `Stoke` pure): N ≤ 25 `CHEON.Su(q)` in one Multicall3 aggregate3 (allowFailure false, nothing
  else; `Stoke.verify` before the wallet and again before send; `Wallet.call_refusal` checks inside every batch); the Su panel's
  "Stoke ×9", `/su 9`; proof = the receipt's N YUE reactions + bars re-read. Shot `--view=hud --open=stoke --session=0x…`.
  The rising (WP 21.3, LEARNINGS §135, `Risings` pure + `RisingRead`): bars only grow, so the block a town reached a tier is found by
  halving a block range on the known players' total (~25 reads), and that block's Su names the raiser; kept in `user://risings.cfg`;
  the Room's plaque (`set_plaque`), the moment's banner + cue "rising". Check `tools/live_risings.gd`; shipped `assets/data/risings.json` from
  `tools/update_risings.gd` (an archive node); shots `--view=plaque|rising [--rising-replay]`.
  The season (WP 21.4, LEARNINGS §136, `SeasonRace` pure + `SeasonRaceRead`): each town's Motivation = Hypobar its known players
  gained since the season's first block (both ends at their blocks, the same players; unread "—"); the Core's board left of the
  door (top 5, HERE, YOURS, NEIGHBOURS, LAST SEASON), the ended season's leader's pennant over its Room, the front door's THE
  SEASON. Nothing awarded on chain. Shots `--view=season|pennant [--qing=0x2b78…96de]`.
  Fuel the town (WP 21.5, LEARNINGS §137, `FuelOffer` pure): fuel offered in Su ("8 Su to a Town (one Su fewer): +6,030 Ω ·
  0.0969 Fornax · its owners can withdraw it"; one stoke / one Su; exact wei = extra × E − Fornax mod E) on the fuel panel
  (short of Fornax → the Swap Hall), `/fuel` (`RoomVerbs.TYPED`), a click on the tracker's ▲ line (stoke, or fuel at Ω 0), the
  front door's NEEDS FUEL (`FuelOffer.stuck`: bars + Ω read 0). Shot `--view=hud --open=fuel --session=0x…`.
  One goal first (WP 21.7, LEARNINGS §138): `TownRise.closest` (towns a Su raises, fewest Su first); Explore goes there after
  players online (`LivelyPick.pick(…, rising)`); NEXT says "RAISE A TOWN · <name>" once the qingdom is open (`_raise_target`:
  your Continue town if a Su raises it, else the closest; "Go to …").
  Crowns (WP 21.6, LEARNINGS §139, `Crowns` pure): the Su the runner-up needs to pass the leader (⌈(lead − runner + 1) ÷ Ω⌉;
  Ω 0 = none passes; unread "—") on the crowned tower (`BarColumns.set_crown_line`, territory state) and your crowns on the
  tracker's ♛ line (`Session.crowns` + FurnaceMap's Ω; `ActTracker.set_crowns`).
  The exhibits folded (WP 21.8, LEARNINGS §140): her plate's forms on `TerritoryCard` fold behind "▸ her plate" (kept in
  `user://hud.cfg`; shots `--card-plate`); the card's SEASON row (`HudV2.season_fact`). Her four orders (WP 21.9, LEARNINGS
  §141, `FourOrders` pure): Guardian = your LAU, Skill = Σ Epibar, Motivation = Σ Hypobar, Regimes = not deployed (a WORLD
  Charge rolls below the Fomalhaute on your LAU) on the identity card. Shot `--open=identity --session=0x…`.
- One screen, one goal (Phase 22, LEARNINGS §142; the owner: fewer menus, a clear goal). Each screen leads with ONE thing:
  the HUD's NOW line (`NowLine.pick`: meeting > errand > rising > first doable act > fuel > daily; the tracker folds to it),
  a three-row card (`HudV2.card_rows`; "all the numbers" folds the rest), four keys, a 3-line dock, the ticker one line at a
  time (`HudV2.ticker` queue). Esc is a seven-row hub with pages (`PauseMenu.HUB`/`GROUPS`; a panel with only a key is a
  `KEYED` row); its sub line is NOW, then PATH. Controls open on the basics (`ControlsHelp.GROUPS`: a new action goes in one
  group). The path (`PlayPath`, pure): the 24 levels as six chapters, on the Levels panel, the front door and the menu. A new
  panel goes behind a menu row or a page, never a new corner of the HUD; a new goal goes into `NowLine`, never a second line.
  Shots `--toggle=pause[:you|help|exit]`, `--levels --session=0x…`.
- A town's motto (WP 23.1, LEARNINGS §143; Phase 23 = gameplay from her files, ranked by motive): `Motto` (pure: `📜 motto <words>` /
  `📜 aye <tx>` room lines from `FROM_BLOCK`; one Soul one motto; replaced only on MORE backers AND MORE of their Hypobar here,
  each weighed at its own line's block; ✝ the fallen with their blocks; unread = "partial", never a guess) + `MottoRead` (logs,
  SoulBook, `TournamentRead.bars_at`; weights kept in `user://mottos.cfg`) → over the Room's door (`TerritoryCore.set_motto`),
  `/motto` (`MottoPanel`; `ChatFeed.post_line`), the NOW line when yours is losing. Shots `--motto[=preview|sign]`.
- Ssang for two (WP 23.3, LEARNINGS §145): `SsangMatch` (pure: two legs over the same three throats, roles swapped; pilot = water
  kept, keeper = a late but safe opening, a shut trap costs the keeper) + `ssang_two.gd` (extends `ssang.gd`, physics unchanged; D/→
  pilot, A/← keeper) in the arcade's Ssang box (`box_ssang`; `SINGLES` is empty). Shot `--dive=ssang_two --dive-phase=inside`.
  Over the game server (WP 23.4, LEARNINGS §146, SERVER.md §8j): invite game "ssang" (no stake); `SsangLockstep` (pure: one key a
  player a step, read 8 steps ahead, a step only with both, a state number a second = drift check) + `SsangNetRun` (her game
  `quantised`, stepped by it; `final` = [pts, pts, steps, digest]) + `NetSsang` (C 83 / S 124, relayed, never kept) →
  `SsangNetPanel` (`GamesPlace.open_ssang`). Bots `net_bot.gd -- --game=ssang --play`; shots `--ssang-net=play|wait|over`
  (arcade, PREVIEW), `--invite=ssang` (live, with `--net-url`).
  The ladder (WP 23.5, LEARNINGS §147, SERVER.md §8k): `SsangLadder` (pure: `outcome` = both `season` moves equal (the first
  block ≥ the match's opening, `Invites._post_season`) + equal finals or a concession; Elo from 1,000, ranked after 3, a pair's
  first 5 a season) kept by the game server (`ssang_ladder.json`, C_LB_TOP "ssang:<season>", feature "ladder", event `ladder`)
  → `SsangLadderPanel` (`/ladder`, the overlay, the notification panel). Bots `--ladder`, `--ladder-only`; shot `--ssang-ladder`.
  The site shows it (`/ssang#ladder`, `/api/game-live?ladder=now`, entropy-ai-pulse `lib/ssang-ladder.js`); names are the chain's only.
  Watching (WP 23.6, LEARNINGS §148): the server keeps a live match's keys (`NetSsang.keep`/`catch_up`) and relays them to NetWatch's
  watchers; `SsangNetRun(id, -1)` replays both (fast catch-up, `watch_drift`); `/watch`, the ladder panel's PLAYING NOW HERE →
  `SsangNetPanel.watch_in`. Bot `--watch`; shot `--watch-ssang` (with `--net-url`).
- The drive (WP 24.1, LEARNINGS §149; Phase 24 = raising a town together): `TownDrive` (pure: since the block the town reached its
  current tier (`TownDrive.start_of`, the risings book), each known player's Hypobar added there; helpers, shares, ‰ of the way;
  unread "—") + `TownDriveRead` (YUE.Bar at the start block and the head) → the Heart's sign, the plaque (`_show_plaque`), the
  ▲/NOW lines (`ActTracker.set_drive`), the rising's moment ("with …", `helpers_line`), `/drive`. Check `tools/live_drive.gd`.
- Her Growl Teacher (WP 25.1, LEARNINGS §150; Phase 25 = her tools, played: the owner asked to shift towards hers):
  `GrowlLessons` (pure: her 9 lessons, sliders, match ≥ 92 % passes, start offsets, accumulators, echolocution) + `GrowlVoice`
  (her synth chain sample by sample, 22,050 Hz) → `GrowlPanel` (her Court's desk, `/growl`, console row "growl"); passes in
  `GrowlBook` (`user://growls.cfg`), `/growl <lesson>` = your bear growls it. Listen `tools/growl_wav.gd -- --out=<abs .wav>`;
  shot `--scene=res://scenes/places/void_place.tscn --growl=<lesson>[:match]`.
- Her breeder (WP 25.2, LEARNINGS §151): `DnaBreeder` (pure: a text's first 32 UTF-8 bytes = its DNA, her LCG crossover and word
  crossover cut at 250 UTF-16 units, traits, bear, sigil, Life B3/S23 60 × 32 and its DNA) + `DnaArena` (her dust battle, 60 steps a
  second, starting places from her LCG over the seed; the survivor's parent 85 %, DNA seed 999) → `BreederPanel` (parents = two
  chain lines of the room: the Void's board at her Court, else `ChatFeed.current` via `/breed`; seed = the later line's block;
  `LitterBook` `user://litter.cfg`; "🧬 …" posted by you: the chat bar, or the Void board via `post_to`). Shot
  `--scene=res://scenes/places/void_place.tscn --breed=start|battle|over|life[:A|B]`.
- Games in the world (Phase 26, the owner: the panel games become places people play together). The Ssang rig (WP 26.1, LEARNINGS
  §152): `SsangRig` (Core-relative `AT` (22, 44), `KEEP_R`; SsangWorld staged with `in_place` (no sky, sun or current camera of its
  own) and a thinner `wall_out`; the demo plays it idle; far from every camera it rests) + `SsangRigPlay` (TableSeat's glide; Use:
  your match here → `SsangNetPanel.new(true)` (rig mode: a strip, `staged(game)` → `SsangRig.show_game`), else a live match here →
  watch, else practice alone; the keeper's station: two at one keyboard). Her spots "ssang_rig", "ssang_rig_duo"; compass "SSANG";
  console row "ssang_rig". Shots `--view=ssang_rig [--rig[=duo|net]]` (PREVIEW: the demo's hands); `--view=plaza_top` for sites.
  The Dust Arena (WP 26.2, LEARNINGS §153): `DustFloor` (a platform east of the Void's deck, 24 × 12.8 m = her 600 × 320 units
  at 4 cm, over a bridge through rail gap `BRIDGE_GAP`; her grid as a floor shader in the child's hue; the dust in one MultiMesh;
  attractor rings; the lectern `LECTERN_AT`; the pillar with the child's line, sigil and bear via `BreederPanel.draw_bear/draw_sigil`)
  + `DustPlay` (picker of two Void-board lines → TableSeat over the floor; W/S/A/D steer the attractor through `DnaArena.drive`
  (one byte a step: AY_PLUS/AY_MINUS/AX_MINUS/AX_PLUS/HOLD), your bear walks with it; keep/post as the breeder). DnaArena also has
  `split` (two attractors), `limit`/`BELL` (two players: the larger colour at 90 s) and `quantised` (snapped numbers, Bhaskara's
  sine). Never `ChatInputGuard.suspend()` in a game played with the move keys (it lifts them). Shot `--scene=res://scenes/places/
  void_place.tscn --dust[=pick|fight|over|net|net_over]`; the Void from above: `--view=top`.
  For two over the game server (LEARNINGS §154): invite game "dust" (door "void", no stake; the notification panel's "Dust"),
  `DustNetRun` (`split` + `quantised` + the bell, stepped by `SsangLockstep`, whose keys are now 0…31 = one of `DIGITS`;
  relayed by NetSsang for `NetSsang.GAMES`), NetMatch "parents" (player 0 names two Void lines by block mod 100,000 + log
  index; hash-anchored: the first block ≥ 2 s after it decides `cyan`) and "final" [winning player, steps, input digest,
  parents digest]. Arriving for a match opens the arena (`walk_to_dust`). Bot `net_bot.gd -- --invite=0x… --game=dust --play`;
  live shot `screenshot.gd -- --net-url=… --net-key=<test key> --session=<its wallet> --invite=dust`.
  The engine house, inside (WP 26.3, LEARNINGS §155): `EngineHouse` is hollow (`_walls`: solid walls, a doorway, a plinth floor
  and steps to the ground) with the machinery inside (`_build_room`: boiler + grated firebox, sight glass, her three dials, the
  work board, the throttle stand, the inflow wheel and bypass handle, the trip lamp) drawn from a run by `show_sim(sim)`;
  `EngineRoomPlay` = TableSeat inside (`room_view`) + the run's `EnginePanel` with `HerGamePanel.compact` (a strip, no dim, no
  picture). Practice (spot "engine_stand" inside, "engine_practice") and paid runs (`FurnaceDesk.room`) play there. Shots
  `--view=engine_room [--her-play]`, `--view=engine` (outside).
  For two (WP 26.3b, LEARNINGS §156): invite game "engine2" (door "": the territory itself; the panel's "Engine"),
  `EngineNetRun` (one EngineSim with `free_ledger`; player 0 DRIVES (T/t), player 1 STOKES (I/i/B); a control a lockstep step
  as a digit 0…5, the engine stepping every `SUB` = 6th; `final` [mJ, steps, input digest, stars], co-op: NetMatch "engine2"
  ends as a shared push with `engine_mj`); `EngineRoomPlay.match_id` = net mode; `Invites.go_to_table` → the territory (there,
  out of a building, or a warp) → `territory_v2.engine_for_invite`. Bot `net_bot.gd -- --invite=0x… --game=engine2 --play`;
  live shot `--invite=engine2` (with `--net-url`, `--net-key`).
  The MONIAC deck (WP 26.4, LEARNINGS §157): `AntikytheraMachine.show_moniac/clear_moniac/deck_view` (her chambers' lit heads,
  four valve wheels, the water from a run) + `MoniacRoomPlay` (alone: `MoniacPanel.compact`; for two: `MoniacNetRun`, player 0
  savings + tax, player 1 interest + spending; invite "moniac2", door "void"; `MoniacPuzzle.quantised`/`state_hash`/`steady_want`).
  Void spot "moniac" → `open_moniac`; bot `--game=moniac2 --play`; shots `--scene=res://scenes/places/void_place.tscn
  --moniac[=play|net]`, live `--invite=moniac2`.
  The Court's dance floor (WP 26.5, LEARNINGS §159): `CourtFloor` (child of the Court: lanes of tiles, notes, pads on the
  platform's rim; `AuncientCourt.strike`) + `DanceFloorPlay` (alone: `BearPanel.compact` + its `struck` signal; for two:
  `DanceNetRun`, left/right lanes, a strike judged at its press, `t_at(k − DELAY)`; invite "dance2", door "void");
  `void_place.open_dance_floor/start_dancing/stop_dancing`, spot "dance"; shots `--dance[=play|net]`, live `--invite=dance2`.
  The bog's Sun station (WP 26.6, LEARNINGS §160): `BogStage` (a pond of the lake's chips before the Sun, levels by
  `level_at`; STOCK/SPRAY levers by the console, `show_levers`; ripples and mist on events) + `BogStagePlay` (`BogCasePanel`
  compact with `run_ticks` 120; `BogConsole.set_trace`); spot "bog_case". Shot `--view=bog_case [--her-play]`.
  The growl stone (WP 26.7, LEARNINGS §161, SERVER.md §8l): `NetGrowl` (C 84 / S 125, feature "growl": numbers only, snapped,
  re-scored; `duet` rule judged by the server, feed kind "duet") + `GrowlAloud` (3-D at a bear: `play_at`, `bear_of`, `hear`
  from `Net.growl_heard`) + `GrowlStone` (the Void at 125°: the hour's lesson, plinths, ring, board) + `GrowlPanel.at_stone`;
  `/growl <lesson>` goes aloud. Bot `--growl=<lesson> --growl-at=S --at=x,y,z --qing=<VOID>/void`; shot `--view=growl_stone --growl-stone`.
  Nym on the plaza (WP 26.8, LEARNINGS §162): `NymSign` (Core-relative (−22, 44): letters on tiles, the blocks left, the board
  of answers with CheckAcronym's verdicts) + `NymRead.board_now` (shared with `NymPanel`) + `NymLayer` (closed signal); spot
  "nym_sign", compass NYM, console Go. Shot `--view=nym [--nym-sign=preview]`.
  The Bars Duel seated (WP 26.9, LEARNINGS §163): `BarsSeat` (card table, first person: both cards on easels before your seat,
  RAVEN/EAGLE plates via `CardTable3D.set_button_words`; play / watch / practice vs Dysnomia's deck from later blocks); Enter at the
  card table (`arcade_start`), invites, watches and Go sit you there; `/deck` keeps the overlay. Shots `--seat=bars
  --seat-phase=seated|reveal --session=0x…`, live `--invite=bars`.
- Ghost partners (WP 27.1, LEARNINGS §164, SERVER.md §8m; Phase 27 = someone to play with, any time): `GhostBook` (pure: a
  half's keys run-length coded, `replay` = both halves headless → the "final" args, `ghost_run`, the server's book: 5 best + 5
  newest per (game, variant, role)) + `NetGhost` (C 85–87 / S 126–128, feature "ghost") + `GhostPartner` (`choose` at the place's
  Use: practice at once, or a `TicketChoice` of kept halves; `hand_in`; `verdict`). engine2/moniac2/dance2 only; their runs for two
  send the move "variant" [engine | EDO step | 0] to such a server, which keeps both halves of an agreed run if its replay agrees.
  Bot `net_bot.gd -- --ghost=engine2 --ghost-v=N`; shot `--view=engine_room --ghost-shot=choice|play` (with `--net-url`, `--net-key`).
  Records for two (WP 27.2, LEARNINGS §165, SERVER.md §8n): `PairRecords` (pure: per season × game.variant, live and ghost tables,
  one row a pair, top 10; boards `pair:<game>.<v>:<season>` over `C_LB_TOP`, feature "pairs", event "pair_record"); the server's
  season = `Season.index` of its own head read (`season_now`; none = nothing kept); `PairBoard` on the walls (engine house,
  dance floor, MONIAC deck; group "pair_board"). Shot `--pair-boards` (with `--net-url`) in those places.
  The open seat (WP 27.3, LEARNINGS §166, SERVER.md §8o): NetWatch's line at a table with no live game pairs its first two
  (`pair_free`: an ordinary invite first → second, no stake; S_WATCH `paired`; the joiner's game accepts) and `open_rows` go to
  everyone in the QING (S_WATCH `open`, also with "tables"); feature "open_seat". `Invites.open_seats/open_at/wait_for_partner/
  stop_waiting`; `/wait [game|stop]`; `GhostPartner.choose` = "ALONE OR FOR TWO?"; `OpenSeatMark` at the three co-op places;
  `GamesPlace.open_hint`. Bot `--wait=<game> [--accept] [--play]`.
- Keeping lamps (WP 23.2, LEARNINGS §144): `KeepingLamps` (pure: eight acts, each lit by the block of your last one; lit ≤ 1 day,
  warm ≤ 3, fading ≤ 7, embers; cold = read and none; "—" unread; no penalty) + `KeepingRead` (≈ 30 days of your YUE mints, CHOA
  Transfers to your YUE + their receipts, Fornax/AFFECTION from you; a Beat, the journey and the book from this computer) →
  `/lamps` (`KeepingPanel`), the card's "Lamps…", the Esc You page, NOW kind "lamp". Shots `--lamps[=preview]`.
- Her six lines (WP 19.1, LEARNINGS §116, `HexagramLines`): the territory's YI hexagram (Entropy mod 64) grows from the bottom,
  tier t lighting t + 1 lines (her six stages by name, `STAGES`); the Heart's rings split for a broken line (`HeartOrrery.arc_tube`),
  the card shows `HexagramGlyph`. Unread = closed rings, "—". Shot `--view=heart [--hide-ui] --qing=0x…`.
- The Ledger Quarter (LEARNINGS §55): autoload `Ledger` books every `Wallet.tx_stage` write and lights her Cardinal
  Scheuchzer's four lamps (`Scheuchzer`: simulate · sign · receipt · re-read, her threats for failures; `ScheuchzerLamps`
  overlay). Her Post Office (`LedgerFront` at (32, 0), door "ledger"; `LedgerPlace`): the room's last 7 lines queue at
  JOE's window, the statue, your book, the tally wall (`TallyBook` from AFFECTION Transfer logs; `TallyStick`/`TallyMesh`).
  Shots `--scene=res://scenes/places/ledger_place.tscn --view=queue|counter|scheuchzer|tally|book [--ledger-preview=N]`.
- Her Antikythera (LEARNINGS §56): her nine Armenian-lettered wheels (TSVOS V5: 224/28/36/56/51/19/223/60/22 teeth) hang
  under the Void's glass (`AntikytheraMachine`; rules `Antikythera`; `GearMesh`, `GearBells`). The crank on Ա's arbor runs
  `Cascade.read`; each wheel turns to its number mod its teeth and rings her EDO-22 note; a lift at the rim goes to the deck
  of her MONIAC chambers. Letters by NAME (no Armenian font). Shots `--scene=res://scenes/places/void_place.tscn
  --view=antikythera|antikythera_top|antikythera_deck|crank [--qing=0x… --session=0x… --crank --frames=160]`.
- Her Srung-ma (LEARNINGS §57): `RimGuardians` (child of the Core): her eight daemon receivers between their pad pairs on the
  package rim, each with its Tesla apparatus; awake only when both pins are lit (`wake`, from `QfnPackage.of`), arcs to the
  pads; Use = its stroke (Sue…Megu); all eight ending at Khor closes the loop. Shot `--view=srungma[:k]`.
- Her embryo (LEARNINGS §58): `CoreEmbryo` at the paddle's north-west: kingdom from the package's rotor/stator balance, stage
  = tier − 1 (her 16/64/144/256 balls); Beat pulses it, Su launches a spore/drops a seed. Shot `--view=embryo [--embryo=k:s]`.
- The look (LEARNINGS §59, "top tier, not prototype"): judge renders at `--quality=3`. Shopfronts are `KitFacade` (MegaKit
  ground floor, rooms behind the glass by `shop_window.gdshader` interior mapping) + `StorefrontKit` (her package walls,
  canopies, pools); towers `tower.gdshader` (set-back glass, furnished rooms) with `BarColumns.width_for`; the plaza
  `PlazaProps`; night key light `Erisshine`. Colour hierarchy: the tint at full strength on hero pieces only, inlays via
  `CoreDressing.glow_dim` (an unshaded colour IS its brightness). No large flat unshaded surfaces; lit lines are hairlines.
- Her Specimen Book (LEARNINGS §60): `SpecimenBook` (pure: catalogue of her 19 organisms, 18 segments + 3 machines, 6 findable Srung-ma;
  `finds_of(q)`, `quarter_at`, the hunt `index_of`; your record in `user://specimen_book.cfg` per wallet), `BookWatch` (arrival,
  quarters past 130 m, awake Srung-ma, crater meteorites; ticker + chime), `SpecimenBookPanel` (F6 `specimen_book`; warps to where
  the missing live), compass marks via `territory_v2._book_places`. Check `tools/probe_book.gd -- --book-write`; shot `--book=<page>`.
- Regolith Rally (LEARNINGS §61): `RallyPlan` (pure course: the four quarters at 200 m + road places at their edge, clockwise from the
  arch, home; best times in `user://rally.cfg`) and `RallySite` (arch past the pad, Use while driving starts; light-beam checkpoints,
  compass + timer, abandon on getting out); your best run drives again as a ghost with splits (`RallyGhost`, `user://rally/`).
  Check `tools/probe_rally.gd`; shot `--view=rally --rally [--rally-ghost=rover]`.
- Daily Expeditions (LEARNINGS §62): `Expeditions` (pure: three tasks a UTC day from SHA-256 of `DailySeed`'s block, the same for
  everyone; your log `user://expeditions.cfg`, streak, titles), fed by `BookWatch.expedition_event` and `RallySite.finished`; the
  HUD tracker's ◆ line, the book's "Today" page (shot `--book=today`), compass marks. Only findable things: `SpecimenBook.findable_guardians`.
- Terraforming (LEARNINGS §63): the game has none (retired 0.9.10). Maria's concept (email 28 Jan 2026): terra on the minters →
  firma via the QINGs' personal GWATs → life via real-world IoT through the YUE; unsolved, not live. On chain, "terraform" = AFFECTION's
  own calls (they mint into its own reserve; no land, bars or territory change). Never present either as land-shaping.
- Her games (LEARNINGS §64, `scripts/games/her/`, all on `HerGamePanel`: fixed 10 Hz step, how-to card, local bests `HerGames`;
  free, nothing posted): her engine house (`EngineSim`/`EnginePanel`/`EngineHouse`, east quarter: her seven engines + her
  interlock table), her trigrams' summits (`Summits`: cairns on each range's top, a Specimen Book page), her MONIAC by hand
  (`MoniacPuzzle`, the Void's deck), her Cedar Bog kept (`BogKeeper`, the bog's Sun station), her clockwork bears
  (`BearDance`, the Court). Spots: `HerGameSpots` (territory), `void_place.open_her_game`. Shots `--view=engine|engine_desk|
  bog_keeper|summit[:i] --her-play`; Void `--her=moniac|court --her-play` (PREVIEW, frozen, nothing kept).
- Her furnaces and her Court (LEARNINGS §65: real moves made fun, never a reward the chain didn't give): the engine house's
  door is her furnace (`FurnaceDesk` on `HerDesk`: stoke = Su, feed = Fuel, buy Fornax/AFFECTION = `SwapPanel.prefer`, put
  Fornax on your LAU = `HoldingsPanel.preset`, a paid run); paid runs write her ledger (`EngineSim.apply`, 90 lines) and
  post `🎪 engine <mJ> <ticket> v1:<ledger>` (`TicketCode.ENGINE` 12, `FairBoard` replays); the Void's Court singers are
  Beat's four holdings (`CourtDesk`, `ReactorMoves.SINGERS`, the Judge's real Beat); `FurnaceMap` (Ω at every QING) colours
  the Field's Furnace mode. Shots `--view=engine_desk --session=0x…`, `--her=court_desk`, `--field-color=furnace`.
- Your pack (WP 17.1, LEARNINGS §98): `Pack` (chain items from `Session.player` at its block, "—" unread; finds from play
  labelled "this computer") + `PackParser` (her typed verbs: `> i`, `> x fornax`, `> put 5 fornax in lau`, `> take all
  fornax from lau`, `> drop 1 fornax in yue`; a chat-bar line starting with "/" or ">" is a verb, never posted). A move
  only opens `HoldingsPanel.preset(key, dir, amount, note)`: words never sign. `PackPanel` (F11 `pack`). Shot
  `--pack[="> put 1 fornax in lau"] --session=0x…`. Her videos' forms: docs/DESIGN_HER_FORMS_2026-12-08.md §4.
- Rooms you can search (WP 17.2, LEARNINGS §99, `scripts/world/rooms/`): `HerVerbs` (her 14 verbs, Ogham by name; `> open the
  …`, `> use cel 3 on the heart`; `/look`, `/exits`, `/who` anywhere), `TownObjects` (14 objects at the town's anchors, each a
  verb mask + EDO-22 step; a chain-changing verb opens its panel), `TownFinds` (her 12 cels a town, SHA-256 of the address; this
  computer), `RoomFacts` + `BearVoice` (your bear says only sourced lines, `ChatFeed.bear_say`), `TownSearch` (motes, focus,
  note, Use = look at, the ring's verbs). Shot `--search=<object>[:<line>] --session=0x…`.
  Indoors (WP 18.4, LEARNINGS §111): `PlaceObjects` (pure: 19 things in the arcade, pub, hall, Void, post office) + `PlaceSearch`
  (child of `PlaceBase`; places give `search_anchors()`, `place_fact(key)`, `place_act(key)`; walks via `walk_then`); the
  place's own prompt wins Use. Shot `--scene=res://scenes/places/<place>.tscn --session=0x… --search=<thing>[:<line>]`.
- Your name, drawn (WP 17.8, LEARNINGS §100, `scripts/qfn/`): `MfPath` (METAFONT's path, her tension 22/10), `TurtleFont`
  (ours: one stroke a glyph; a missing letter = her die mark ◇), `NameTurtle` (your LAU's Username → 2,352 equal steps,
  6 stalks × 392, kept as κ/τ + the first frame, `redraw` round trip ≈ 1e-13; `pack`/`unpack` her data.bin; "" = {}),
  drawn by `NameTurtleTile` on the identity card. Shot `--open=identity --session=0x… --name-walk=0.6 --scroll=1100`;
  font sheet `tools/preview_name.gd -- --out=<abs png> --text="a|b"`.
- Her combined case (WP 17.9, LEARNINGS §101, `scripts/games/her/`): `BogCase` (her GASP IV loop on her Cedar Bog: your STOCK
  DT and SPRAY threshold on the real `Gasp4`, one year; her COLCT/TIMST measures, GPLOT at 25 points; the aim is ours),
  `BogConsole` (the Sun station's lectern) → `BogCasePanel`. Shots `--view=bog_console`, `--view=bog_case [--her-play]`.
- The Post Office's windows (WP 17.10, LEARNINGS §102, `PostWindows`): her M/G/1 → M/G/3; a tx carrying several room lines
  opens the side windows; each letter's wait = its block's time (the chain's) − signing (`Ledger.signed_ms`, this computer's),
  anyone else's "—"; the board over the counter sets your means beside hers. Shot `--scene=res://scenes/places/ledger_place.tscn
  --view=windows [--post-windows=3]`.
- Basilica (ΒΑΣΙΛΙΚΗ), its minter, DO (搞) (LEARNINGS §103): `Contracts.BASILICA/BASILICA_MINTER/DO`; each pays 1 token to your
  LAU once: `Basilica.Mint()` once per LAU, `DO.Take(QING)` once per QING made over a LAU you own (from anyone else it reverts
  FuckOff). `LauMints` (pure) + `LauMintsRead` (LauFinder + registry `asset` + Minters in one Multicall) → `LauMintsPanel` in
  `LauMintsLayer` (identity card "Basilica & DO…", the pack's Mint…/Take…, the levels panel). Two levels (`Levels.MOVES` "basilica",
  "do"; `MoveLog.basilica/do_take`). Shot `--view=hud --session=0x… --open=mints`.
- Her tournament (WP 17.3, LEARNINGS §104, `scripts/games/tournament/`): `BearTournament` (pure: up to 8 bears, the house = her
  Court with the SHIPPED snapshot's cards, seeded by the draw block's hash, bouts by the Bars Duel rule; the `🧸 bears v1` room
  line, `parse`/`replay`), `TournamentRead` (you + signed-in peers here → CHAN.Yan → YUE.Bar(QING) at one block; replays match
  codes to known wallets, never a guess). The arena: `ArenaFront` (−32, 0), door "arena", `arena_place.gd`, the stage desk
  `TournamentPanel`. Shots `--scene=res://scenes/places/arena_place.tscn --qing=0x… --session=0x… --arena=play|panel
  [--arena-freeze=N] --view=bout|ring|bracket|log|posted|desk`; the front `--view=arena_front`. Check `tools/live_tournament.gd`.
  In the town (WP 18.3, LEARNINGS §110): the arena's door is a `TownObjects` object (read = the last tournament posted;
  it hides no cel: `TownFinds.FIND_OBJECTS`); the arena prefetches present players' bears (`TardigradeBook.request`).
- Cards across the table (WP 17.4, LEARNINGS §105, `scripts/games/cards/`): `BarsMatch` (pure: two players' bars as decks,
  the other card drawn by the block after the pick, 12 rounds / 3 wounds), `BarsRead` (both decks at the deal block), NetMatch
  kind "bars" (invite "Bars", op `pick`), `BarsTable` + `BarCardFace` (the overlay; `/deck` in the arcade), `DeckLine` (the
  `🃏 deck {json}` room line, checked at its block). Check `tools/live_bars.gd`; shot `--scene=res://scenes/places/arcade_place.tscn
  --session=0x… --bars=play|reveal|over|deck`.
  Watched (WP 18.2, LEARNINGS §109): Use at the card table watches a live Bars Duel (`GamesPlace.watch_bars`); `BarsTable`
  as a spectator ("WATCHING", the line); shots `--bars=watch`, `--net-url=… --watch-table=bars:seated`.
- The console (WP 17.5, LEARNINGS §106, `scripts/games/library/`, `scripts/ui/console/`): `GameLibrary` (pure: every game in the
  town as a row, shelves, `status` here/elsewhere/"—" by the QING's build, `route` walk|door|inside|out|warp, the pending Go
  `hold`/`take`, `detour` = A* round a place's colliders), `ConsolePanel` (rows are `ConsoleCart` cartridges in slots),
  `ConsoleGo.open(tree)`; scenes answer `library_here()`/`library_go(e)` (places: `library_spot`, `library_obstacles`). Opened
  by the Esc menu's "Games", `/games`, the front door's GAMES door (no key). A new game goes into `GameLibrary.entries()` with
  its price from `Prices`. Check `tools/probe_console.gd`; shot `--console[=<shelf>|<id>|<words>]`.
  Anywhere (WP 18.1, LEARNINGS §108): a game not in this QING names one that stands it (`GameLibrary.elsewhere`,
  `ConsoleGo.candidates`: your QINGs, then the most developed) and Go warps there (`ConsoleGo.go_to`); the fair's stalls
  are pure (`Funfair.stalls_for(FairSite.seed_of(q), level)`); the arcade's lectern `ConsoleKiosk` opens it (`--view=console`).
- Your printed plate (WP 17.6, LEARNINGS §107): `PlateRead` (QfnReader's pair + `LAU.Username()` at ONE block; `QfnReader.read`
  takes a block), `PrintedPlate` (pure: the read as one canonical text, numbers decimal; seal = its SHA-256; her colophon; `parse`/
  `differ`; a part read = no plate), `PlatePage` (A4 at 300 dpi: her plate in "ink", the name at `NameTurtleTile.print_scale`, the
  eight checks, every value, the colophon; finishes only from the read), `PlatePrint` (off-screen render; `user://plates/*.png`
  + `.txt`), `PlatePanel` (identity card "Print my plate…", `/plate`). A keepsake: never money, no key, no claim. Check
  `tools/print_plate.gd [-- --lau= --out=<dir> | --check=<.txt>]`; shot `--session=0x… --plate`.
  Its mark (WP 18.5, LEARNINGS §112): `QrCode` (ours; byte mode v1–10; `decode`; goldens `node tools/golden/qr.js <dir with
  node_modules/qrcode+jsqr>`) of `PrintedPlate.mark_text` (format, chain, block, LAU, seal) beside the plate; `PlatePrint` keeps
  a page only if its pixels read back (`mark_back`).
- Your bars are your deck (Phase 13, LEARNINGS §67): `BarDeck` (pure: a card per QING in `Session.bars`, RAVEN/EAGLE = Hypobar/Epibar
  tower floors, settled by the exact bars; Dysnomia's house deck from `DevelopmentSnapshot`) played by `BarsDuel` (cabinet "Bars Duel",
  first in Card Duels). A game that can't start says why in `ArcadeGame.start_blocker()`: Play stays off and no credit is spent.
  Shot: `--scene=res://scenes/places/arcade_place.tscn --dive=bars_duel --dive-phase=inside|menu [--classic] [--session=0x…]`.
- Your wagon (Phase 13.2, LEARNINGS §68): `Wagon` (pure: the four Beat holdings as wheels from `Session.readiness` +
  `PlayerState.holdings_read`: sound/cracked/off/grey; grey = unread, never off; it rolls only on the probe's word) drawn by
  `WagonView` under the Heart's Beat panel (`CoreActions._show_wagon`; fixes via `ReactorMoves.open_swap/open_holdings`);
  `Wagon.short` is the HUD tracker's Beat line. Shot: `--view=hud --open=beat --session=0x…`.
  Fix your wagon (WP 16.1, LEARNINGS §94): `WagonShop` (pure: each off wheel's shortfall to 0.001 → buy on PulseX with
  amountOutMin = the shortfall, then wallet → LAU for Fomalhaute/Fornax) run by `WagonShopPanel` ("Fix the wagon…" under
  the wagon), each step its own checked transaction, the wheels re-read after each. Shot `--view=hud --session=0x… --open=wagon`.
- Every QING its own place (Phase 13.6, LEARNINGS §69, docs/DESIGN_UNIQUE_QINGS_2026-12-07.md): `Habitat` (pure: her organism →
  one of 13 habitats (her organisms are all sea creatures; her atlas volumes name their habitats), latitude → climate: band,
  polar ice, the sun path's tilt; unread = "—", the old 28° sun) drives the ground shader (`DeepFieldTerrain.set_habitat`:
  night body colours, `hab_pattern` cracks/ripples/rings/pores/strata/die grid, bioluminescent `hab_motes`, `ice_cover`),
  `DeepFieldSky.set_latitude`, and `HabitatField` (her organism's kin as primitive forms in MultiMesh chunks over the outer
  land, clear of `RockField.occupancy`; ORIGO grows none). Neighbours show their own. Shots: `--view=habitat|aerial|ground --qing=0x…` (`habitat`: into the thickest colony).
- Build only what exists (Phase 13.7, LEARNINGS §70): below Outpost (`Development.is_camp`) the arcade is a camp (`CampKit`: a
  habitat-tinted tent under the scaffold of its block, the golf deck on top) and the post office her booth; the blocks rise with
  the first bars (`ArcadeFront.set_tier`/`LedgerFront.set_tier`, picked at build by `territory_v2._early_tier`). Sunny's Pub always.
- The town dressed in its token (Phase 13.8, LEARNINGS §71): `TownDress.of(record)` (pure: the QING's own name/symbol → its sign:
  a picture, else a letter of its own script, else initials as written; {} unread = nothing hung) → `TownBanners` (banners on the
  plaza's eight lamps; `TownBanners.blade` on the arcade and post office in every form). Shot `--view=banners --qing=0x…`.
- The journey (Phase 13.3, LEARNINGS §73): `Journey` (pure: 3–6 QINGs, each stop stamped by your Su's receipt in order, a trail event
  per road from the stamp's blockHash faced with one of your `BarDeck` cards, a Beat at the last stop; `suggest` chains her trigrams;
  the `🛞 trail` room line + `parse`/`replay`), `JourneyBook` (`user://journeys.cfg`; `CoreActions._stamp_journey`), `JourneyPanel`
  (F8 `journey`), the identity card's trail line. Shot `--journey=plan|trail` (trail = PREVIEW).
- Her Iris, Thistle and Report Card (Phase 13.4, LEARNINGS §74): `ReportCard` (pure: Iris pass/not yet from `Levels`, `BasinRecord`, the
  Seven Colours kept in `user://iris.cfg`; Thistle from the Ledger's verified room lines; the report's rows with source + block, "—"
  unread) → `ReportCardPanel` (F9 `report_card`). Shot `--report --session=0x…`.
- The turn strip and the rooms' verbs (Phase 13.5, LEARNINGS §75): `TurnStrip` (pure: a write's label → her seven parts, who · where ·
  pays · verb ▸ block · fire · write-back, done only when the re-read is lit; drawn over `ScheuchzerLamps`), `RoomVerbs` (pure: ≤ 6 verbs
  per place, the HUD's "HERE" line, `parse("/go void")`); a chat-bar line starting with "/" is a verb, never posted (`ChatFeed.run_verb`,
  `set_verbs(place, handler)`: `territory_v2._do_verb`, `PlaceBase._do_verb` + `room_verbs()`).
- Arrival and the party (Phase 13.10, LEARNINGS §76): a border crossing lands on the ring road facing the Core
  (`Neighbours.core_arrival`; shot `--cross-from=n`). `NetParty` (C_PARTY_LEAVE 62 / S_PARTY 122, feature "party", SERVER.md
  §8f): up to 3 signed-in players arriving in a QING within 90 s (or by "Join me") share a party, formed by the server;
  shown in the dock (`ChatFeedPanel` party row), as free room lines, "🐻 " on tags; "/alone" leaves. Shot `--party=a,b`.
  The pull (WP 18.6, LEARNINGS §113): `C_PARTY_FINDS` 81 (feature "pull": TownObjects ids looked at + a cel count, never which),
  `Net.share_finds`, `NetParty.pull` → motes none of the party has looked at glow gold; `/look` says so.
- Practice journeys and the first hour (Phase 13.11–13.12, LEARNINGS §77–78): `Journey.plan(…, true)` + `Journey.arrive`
  (`JourneyArrival.stamp_here` on arrival; the house's hand `practice_hand`; no Beat, no room line, never on the report card;
  shot `--journey=practice`). `FirstHour` (over at the first card, 60 min, or Settings "Show everything"; kept): F3/F6/F9/F10
  (`FirstHour.HIDDEN`), the radar's DYSNOMIA mode and the Field's colour modes wait; a new extra key goes in HIDDEN or not
  at all. Tool runs see everything; `--first-hour` previews it.
- The later moves as levels (WP 13.13, LEARNINGS §80): `MoveLog` (room line = CHOA's Transfer to your YUE + the receipt's room
  LogEvent; Fuel and a fair ticket from their token's Transfer logs; a Beat leaves NO log: a receipt read here or a tx the player
  gives, `prove_beat`; a first journey from `JourneyBook`), `Session.moves`, fifteen levels past the beginning (Basilica and DO, §103). Check
  `tools/live_move_log.gd [-- --wallet=0x… --beat=0x…]`.
- WORLD and WAR prep (Phase 14, LEARNINGS §81; Entropy World LIVE since 2026-12-13, §167; Maria's own not deployed): `WorldRules` (pure: Code step by step,
  the roll = Su's Charge below your LAU's Fomalhaute, cells hold a value not an owner, the ledger + `tail`) and `WarRules`
  (Faa on the creator ladder, GWAT's checks and "<user>'s <asset> GWAT" 骨). The war table (`WarTable` + `WarBoard`, the
  World plinth's "Open the war table"): your sheet, the 9 × 9 board with your reach, the roll at a cell vs empty / a what-if
  rival. Never show damage, owners or claims the chain didn't record. Shot: `--open=war --session=0x… --frames=240`.
  The launch kit (WP 6.3, LEARNINGS §114): `WorldMoves` (pure: `gate` = World live AND `WorldRules.LAUNCH` read; `code_tx`/`faa_tx`;
  `take_verdict`/`raid_verdict` from the receipt's VITUS/H2O mint to YOUR YUE; the purse VITUS/H2O/CO2), `WorldClaims` (the chain's own
  claims index: VITUS mint logs from block 28,260,624 + Code calldata; `latest` per cell, `hill` = king of the hill), the war table's
  Code/Raid buttons (off until the gate opens). The smoke prints the `const LAUNCH := {…}` line to paste.
  At launch: `godot --headless --path . -s res://tools/world_launch_smoke.gd [-- --wallet= --qing= --out=]` (read-only;
  `--check-override` works today) → set `WorldRules.LAUNCH` by hand; `WorldCells` then reads the board (Bun/Buzz/Tail;
  takes only with a receipt's VITUS mint) and the war table turns LIVE. The node's stateDiff refuses zero: use `state: {}`.
  14.5: the level "Ready for WORLD" (`WarReady.probe`: Su + Beat from the wallet at your top QINGs; `Session.war_ready`),
  the launch alert (Alerts kind "world", once per WORLD address), the muster (`NetParty.C_PARTY_MARK` 63, feature
  "muster": a party's target cell on the war table, coordination only, never a claim; shot `--open=war --muster=1,-2`).
  14.7 (LEARNINGS §167): either launch path. `WorldFlavour` (Type "WORLD" = Maria's, "EWORLD" = the launch kit's Entropy World,
  any wallet's, pinned in `assets/data/world_launch.json` and believed only as the reviewed build: keccak256 of its code =
  `ENTROPY_RUNTIME`, wired; "not Maria's" wherever shown): `mint_targets` (wallet, + YUE for Maria's), `coder` (Buzz: YUE / wallet),
  `holders`; World watch's `flavour`, `deployed_block`; ladder positions count from 1 (`Tail(QING, 1…)`, raid `_raid_pos + 1`).
  Phase 28 (WORLD as a goal, LEARNINGS §168–): the land rush (`LandRush` pure + `LandRushRead`: the last proven take per cell over
  every QING → holders, towns, this season; the front door's THE LAND RUSH while WORLD is live, the war table's LAND RUSH line).
  The stake (WP 28.2, `WorldStake` pure, §169): the war table's YOUR STAKE HERE (cells your roll takes now / ever, why, the fixes).
  The loot (WP 28.3, `WorldLoot` pure + `WorldLootRead`, §170): ranks from VITUS/H2O held and land (identity card `world`), and the
  crawler/hopper/skimmer's WORLD route in `VehicleUnlocks` (land here, land in 3+ towns, H2O). Holdings prove play while no market is set.
  The keeps (WP 28.4, `KeepBook` pure + `KeepRead`, §171): eGWAT's own NewQing logs (MAP never hears of them), believed when GWAT() and
  Asset() agree; the parent town's lattice pillars, the front door's THE KEEPS, bone rings on the globe (`FieldGlobe.set_keeps`), the
  Keeper rank. Check all of Phase 28: `tools/live_world_goal.gd [-- --wallet=0x…]` (read-only).
  The NOW line's land goal (WP 28.5, §172): `WorldStake.goal_for` → `NowLine` "land" before the rising (a Code runs a Su); click = war table.
  The fixes as buttons (WP 28.6, §173): `WorldStake.actions` (Fomalhaute / this QING's token → LAU / the wagon); the token move is offered
  only after `WorldStake.token_check` (QI = Eris ÷ Entropy 0 would make the roll 0); `HoldingsPanel.set_extra` + `HoldingsMoves.plan_token`.
  Phase 29 (the land fights back, LEARNINGS §174–176): `LandWatch` (pure: new takes since a wallet's cursor, kinds first/retake/
  lost/won/mine/again) polled by `Alerts.land_poll` (60 s; `user://land_watch.cfg`) → the feed (local kind "land"), the "land"
  alert ("Win it back" → `WarTable.focus_args`), `land_events` → `WorldLattice.flare` at the cell in town; standing on a held
  pillar (`cell_near`) prompts and opens the war table on it. Shot `--view=lattice --world-board --land-flare=<kind>[:di,dj]`.
  The seat (WP 29.4, §177): a town's centre cell; `WorldLattice.show_seat` crowns it over the Heart; `LandRush.board(…, centres)` counts seats.
  Batches (§178): players send Codes and Faa in Multicall3 batches; `WorldClaims.calls_to`/`mints`/`take_rows` and `RaidLog.raid_rows`
  read them (the i-th call with the i-th mint, only when every call minted). `RaidLog` → feed "raid" + `WorldLattice.geyser`
  (`--raid-geyser`); `WorldStake.seat_goal` on the NOW line.
  Keeps as places (WP 30.1, §179): `Registry.add_keep`/`is_keep` (from `KeepRead`; `get_territory` falls back, lists stay MAP's);
  at a keep a plain Su reverts but Code and raids run (`KeepBook.SU_REVERTS`, the war table's `_sim_keep_code`); `/go back`.
  The land crown (WP 30.2, §180): `LandRush.crowns` (the most land when each season closed), `closing_line`; `Alerts._crown_poll` →
  feed "land_crown" + `land_crowned`; rank "Land-crowned".
  Raid records (WP 30.3, §181): eWAR's `Taan(QING, place)` = the mark; `Faa` simulated from the wallet = your roll this block;
  `RaidLog.holder`/`verdict`/`record_line` on the war table (strike only ABOVE the mark).
  `IndexCache` (WP 30.4, §182): the claims and raid indexes kept in `user://cache/index/`; a partial index announces nothing and names no crown.
  Claim ×N (WP 30.5, §183): `ClaimBatch` (≤ 12 Codes at EMPTY cells in one Multicall3 batch; `verify` before the wallet; the receipt's
  mints prove each); the board is 17 × 17 (`WorldRules.BOARD_HALF` 8), ice = yours, pink = others'.
  Phase 31 (the land is the game, §184–185): `LandTiles` (the board as plaza tiles in holders' `hue_of` colours; your paint and
  hover are overlays), `LandPaint` (pure: why_not/add/prune/prompt) + `territory_v2._paint_step`/`_claim_painted` (E paints, walk
  paints, E claims via `ClaimRun.send`, Esc clears). Shot `--qing=0x… --session=0x… --paint=N [--view=lattice]`.
  Phase 32 (Raven against Eagle, LEARNINGS §186): `SideWar` (pure: each held cell for its holder's side = `Moiety.of_bars` over every
  QING; towns, seats, the call, `to_swing`, side crowns at a season's last block) + `SideRead` (Yan → Bar at every QING and keep,
  cached with blocks in `user://cache/index/sides.json`); tiles, pillars, the seat and the corner standards in `LandTiles.SIDE`;
  `SideWarBar` on the front door; THE WAR at the war table; the NOW line's `goal_note`; feed `side_crown`. Check `tools/live_sides.gd`;
  shots `--qing=0x… --view=sides|lattice --sides`.
  Phase 33 (houses, LEARNINGS §187): `Houses` (pure: `⚑ house/join/leave` room lines from `FROM_BLOCK`, latest line wins, a house
  stands at 3, `side_of`, `hue_of_key`; the site's `lib/houses.js` is its port) + `HousesRead` (address-less room-line logs, registry
  QINGs and keeps only, SoulBook) → SideWar's side keys "raven" | "eagle" | "h:<key>" everywhere; `HousePanel` (`/house`, the front
  door's "Houses…"); `/house <name>`, `/house leave`. Shot `--houses[=preview]`.
  Phase 34 (the moon at war, LEARNINGS §188): `FieldGlobe.set_war` (a spire per held town in its side's colour; the front door and the
  Field), `Crest` (pure arms from a house key; `CrestView`, `CrestTextures` on the standards; the site's `lib/crest.js`, shared goldens).
  Shots `--globe-face=0x…`, `--crests`.
  Phase 35 (LEARNINGS §189): `WorldLattice.war_beam`/`crest_holo` (a held town's beam and turning arms; `war_read` →
  `BorderRing.set_war`: the neighbours' at `neighbour_heart`); the site's `/land` "▶ Replay the war" (`?copy=entropy&takes=1`).
  Shot `--view=beam --sides`.
  Phase 36 (LEARNINGS §190): `WarReplay` (pure `ordered`/`apply`/`towns_now`/`line`; the front door's "▶ Replay the war":
  `FieldGlobe.flash`/`face_quat`, FairSfx drums). Shot `--scene=res://scenes/ui/front_door.tscn --war-replay=<s> --frames=2`.
  Phase 37 (LEARNINGS §191): `HouseHalls` (pure: `tower_houses`, `hall_of` (most members with towers here, ≥ 2, no tie),
  `halls`, `line_for`) + `HallsRead` → `BarColumns.set_houses` (arms on members' towers), `TerritoryCore.set_hall`, the houses
  panel's halls. Check `tools/live_halls.gd`; shots `--qing=0x… --halls=preview --view=hall|house_tower` (PREVIEW).
  Phase 38 (LEARNINGS §192): `WarCalls` (pure: `⚔ call` lines, answered by a proven take of the caller's side, `goal_for`) +
  `Bounties` (pure: `💰 bounty` lines in VITUS/H2O, claimed by the next proven take, `is_paid` from Transfer logs, `pay_plan` to
  the index's claimer) + `WarOrdersRead` (HousesRead's scan keeps ⚑ ⚔ 💰; payments, backing, `WAR.CO2()`; `summary`) →
  `WarOrdersPanel` (`/orders`, `/call`, `/bounty`, the war table's "Orders…"), `WorldLattice.show_orders`. Check
  `tools/live_orders.gd`; shots `--qing=0x… --view=lattice --orders=preview|panel` (PREVIEW).
  14.6: `WorldLattice` stands pillars for cells WORLD holds (read with no YUE: territory state) and GWAT bone keeps; the
  siege (`Siege`, `SiegePanel`; `NetParty.C_PARTY_TURN` 64, feature "siege": tx hashes only, each turn proven by this
  machine's read of the tx + receipt). Shots `--view=lattice --world-board`, `--open=war --siege=2`.
- Codex notes (`CodexNotes.GROUPS`, the Guide's Notes page; LEARNINGS §158 for Maria's notes of 9–12 Dec): a new note
  carries a tag (live / fact) and its source; Maria's readings say so, her words are quoted "From Maria's notes (Dec 2026)";
  never anything on `KEEP_OUT`. Shot `--guide=notes [--scroll=<px>]`.
- Phase 9 views (LEARNINGS §79): `--guide=acts|money|cascade|notes`, `--rings` (Field), `--cipher[=N]` (the Room), `--lever`,
  `--alias=<name>` (with `--view=swap_panel`). Judge every new panel at 1280×720: nothing off-screen, nothing under `FS_MIN`.
- Local cards (Phase 13.9, LEARNINGS §72): `FetAtlas.local(record)` = her cards of the land's hexagram (Entropy mod 64); the ATLAS
  Duel deals your hand from them in a territory (the ATLAS plays all 5,790); unread = the whole ATLAS.
- Her moieties (`Moiety`, LEARNINGS §44): ■ Raven (more Hypobar) / ◆ Eagle (more Epibar) from a player's own bars; yours on
  the identity card, everyone's here on tower tags/bands, remote tags and the HUD's SIDES HERE. The music is in her 22
  (`Edo22`: 22 equal steps, the territory's EDO-22 detent as tonic) for the drone, block notes and the rave.
- Moving is a walk (2.2 m/s, walk clip); Shift (`sprint`) runs at 6 m/s (run clip); `walk_toggle` (Caps Lock) is the run
  toggle (always run), with which Shift sprints (14 m/s). `HumanAvatar.WALK_TOP` (4.2) splits the clips. The radar is on by default.
- Front door (`scripts/ui/front_door.gd`): the title screen over `FieldGlobe` (the moon + every QING; warm halo =
  developed, ice ring = yours, white ring = here; shared with the Field). Four doors (Connect · Explore · Continue to my
  QING · The Field), news + status strip, and on the right ONE scrolling column (`_right_scroll`, width by `_layout()`,
  never under the strip): who you are (top 3 QING chips + "+N"), NEXT (the levels' current step, `_refresh_next`; the wallet
  check folded behind a button), the sky's QING + weather. Panels take the column's place. `open_panel(void|identity|guide|opps)`; shot `--open=`.
  On a short window the doors' column folds its lede, gap and kicker, then a smaller title, until its last row of buttons
  clears the strip (`_fit_left`).
- LAU picker: `LauFinder` (every LAU a wallet owns: address-less OwnershipUpdate logs, each proven by Saat(2) = wallet %
  Motzkin; switching = `CHO.Enter(lau)`, re-read via GetUserTokenAddress at the receipt block) + `LauPicker` (front door →
  "Switch LAU…", `--open=laus`). Read-only check: `tools/live_laus.gd [-- --wallet=0x…]`.
- The Field's marks are each QING's die in its laminate; colour modes Organism (default) / Tier / Laminate / Age / Heat; Show All / Foil / Cover.
  No rarity: `OrganismClass` (`scripts/qfn/`, the site's `lib/organism-class.js`) gives her class for the organism, one of her 14
  stock packages, 4 red foils, or ORIGO the bare die ("VELELLA · STOCK"), with no rank or count. Territories rank by development
  (`Development`, the Hypobar total), as the Field's list and the site's Ranks/territories (`lib/development.js`, the same tiers) do.
  The warp (`Warp`, `PlateDive.set_dive`) opens on the destination's land (`LandChart`, vectors from `QingdomLand.plan`), then
  its plate to Pin 0. Shot a warp: `--scene=res://scenes/field/field.tscn --warp=0x… --frames=3|9|16` (land, crossfade, slug).
- The Field finder: `FieldIndex` (pure rows/search/filters; development from `DevelopmentSnapshot`, unmeasured = "—"),
  chips mine/joined/fair/YUE/near, keys `field_*`. Shot: `--scene=res://scenes/field/field.tscn --field-search=…
  --field-filter=mine,yue,fair,near,tier:2`.
- Access steps (`scripts/ui/access/`): `AccessGates.resolve(goal, facts)` (pure, tested) → numbered ✓/→/✗/checking…/—
  steps; `AccessSteps` gathers the facts (Session, Wallet, `WalletDiagnosis` verdicts via `AccessGates.from_diagnosis`,
  balances, doors, fair logs) and draws them, embedded (`embed` + `update_for`) or `popup(host, goal, ctx, handlers)`.
  Wherever a move is blocked, show the steps, not a refusal. Hooks: `add_provider(callable)`, `set_handler(action, c)`.
  Shot: `--access=<goal> [--qing=0x… --session=0x… --access-fee=wei]`.

- Releases (`docs/RELEASE_CHECKLIST.md`): `release.yml` builds zips + a Windows installer (NSIS,
  `installer/windows/dysnomia.nsi`, per-user, never touches `user://`) and `latest.json` (files carry `kind`
  zip|installer). The front door's update notice is `UpdateCheck` (`scripts/core/update_check.gd`: strict x.y.z,
  the site's `/api/download-manifest` once per launch; Download opens the constant
  `https://enterdysnomia.com/download`, never a manifest URL). Shot: `--update=9.9.9` (PREVIEW).

- QFN at the root (Phase 10, LEARNINGS §37): her QFN-16 package is the SHA reactor pair. `QfnReactor` (`scripts/qfn/`, port
  of the site's `lib/qfn-reactor.js`: 16 pins Rod in/out, Cone in/out per bank; checks Tune/Bond/Monopole/Polarize/
  Foundation/Form/Saturate/Balance, eight in all; a pair is bonded (Pole 0) or saturated (before Bond) and the east lane follows it;
  null = not checked, never true; die in 24ths; organism from LAU/SHIO address mod P) and `QfnPackage`
  (port of `lib/qfn.js` `of()`: a territory's derived package; "which number feeds which bank is ours" goes with it). The
  territory is drawn as one: `QfnBody` (child of the Core; rim at 76 m, 16 pads lit by level in one MultiMesh, laminate
  frame round the plaza, tie-bars, pin-1 dot NW, four bank gates outside the ring road, the organism's name once at the
  Core; north = −Z = `Neighbours` "n"), a line on `TerritoryCard`. `QfnQuarters` records which bank each place stands in
  (three differ from the design and are recorded, not moved). Shot: `--view=package`. Never feed a viewer's numbers in.
  Your package (10.5): `QfnReader` (On → Rho → both View()/Dynamo() in one Multicall3 call, one block) → `QfnReactor.build` →
  `QfnPackageView` + the eight checks on `IdentityCard`; check `tools/live_package.gd [-- --lau=0x…]`; shot `--session=0x… --open=identity`.
  EDO-22 (10.6): `QfnPackage.EDO22` (folio 193); the detent (Waat mod 22) tints the plateau contours (`DeepFieldTerrain.set_edo`)
  and shows as `EdoStrip` on the HUD card.

- Qingdoms (Phase 11, LEARNINGS §38; design `entropy-ai-pulse/docs/QINGDOM_DESIGN.md`): no fractals anywhere. `Qingdom`
  (`scripts/qfn/qingdom.gd`, port of the site's `lib/qingdom.js`, golden `tools/golden/qingdom.js`): `of(q)` → her organism and
  four quarters (north ❖ Plant, east ◈ Machine, south ▲ Animal, west ✦ Fungal; ours), each with her segment package or
  machine (`form`; `by` "pair" or "number"), `levels` and `number` (north = Waat ÷ Offset); `pair(k)` = her pair QFN-k ↔
  QFN-SEG-k, which takes its kingdom's quarter (LEARNINGS §38a); `player(lau, wallet)`, `contract(addr)`. Her SHA steps and
  pin letters: `QfnReactor.STEPS` / `PIN_LETTERS` (Foundation = her Conify). Show Ogham letters by NAME in the UI (no font has them).
  Plates (LEARNINGS §38b): every picture is her specimen plate. `PlateDraw` (pure display list,
  port of `lib/qfn.js` `svg()` + `die()`, her 200-unit viewBox) → `SpecimenPlate` (Control: `apply(Qingdom.of(q) |
  Qingdom.player(lau, wallet) | Qingdom.contract(addr) | QfnReactor.build(r) | null, {theme: neon|ink, labels, motif,
  ground})`, `mode = "banner"` for the die banner) → `PlateTextures.texture(k, opts, px, mode)` for 3-D (cached
  SubViewports). Text is never drawn under FS_MIN: small plates show the die motif instead of the slug's text. The
  four kingdom sigils on the banks are ours (say so). `SpecimenPlate.how(k, subject, number)` is the Inspector text
  (hers / the site's / ours). Warp: `PlateDive`. Field: dies under the dots (`field_die.gdshader`), Organism filter,
  Laminate colours. Preview: `tools/preview_plates.gd -- --out=<abs png> [--qing=…] [--big]` (xvfb + lavapipe).
  Tests: `tests/test_plates.gd`.
  Players wear their specimen (LEARNINGS §38c): an avatar wears its WALLET's package,
  `PlayerSpecimen.for_wallet(w)` = `Qingdom.player("", w)`. A player has no Waat, so the north pads are unread outlines.
  NPCs wear `PlayerSpecimen.for_npc(seed)` (a civilian avatar nobody named, from its first outfit seed), the Steward
  `PlayerSpecimen.for_territory(q)` (its land's own); nobody wears
  `{}`. `Outfits.for_identity(w)` / `for_npc(seed)` carry `specimen`; `HumanAvatar.set_specimen(s)` prints it on
  whatever design (a local pick changes the cut only). It is drawn by `outfit.gdshader` + `qfn_plate.gdshaderinc` from
  uniforms (`PlayerSpecimen.shader_params`): the chest plate (a slab in the tailored surface, slots 9/10, rigid on
  `spine_03`, left chest; the Ⓐ moved right), the back print, four bank-colour stripes per upper arm, bank-colour
  trims, the laminate as metal, and the jetpack panel (`qfn_badge.gdshader`). `CUSTOM0` = rest position + normal z
  on every outfit surface. No draw calls or textures per wearer: the die motifs are one baked atlas
  (`SpecimenMotif`, from `PlateDraw.die`; `tools/bake_motifs.gd` after a die change). Remote tags add
  `QFN-07 Chironex  ❖◈▲✦` under the name. Sheets: `avatar_sheet.gd -- --mode=specimens --wallet=0x…,0x…`
  (`--mode=closeup`, `--npc=<seed>`, `--fov=`). Tests: `tests/test_player_specimen.gd`.
  The land (LEARNINGS §38d): the ground is her specimen in relief. `QingdomLand` (`scripts/qfn/qingdom_land.gd`, port of
  the site's `lib/qingdom-land.js`; goldens `node tools/golden/qingdom_land.js <entropy-ai-pulse>`,
  `tests/test_qingdom_land.gd`): `plan(q)` → organism die (12.8 m a unit) + four segment chains (124–318 m on each
  axis, unit size by `quarter.levels`) as primitives; `height/sample(plan, x, z)`; `bins` + `grid_rows`/`ink_rows` for
  fast grids. `JuliaHeightfield` (name kept) samples it at 725² with an ink field (`ink`, `ink_image()`); Core plain
  16 m to 120 m, border 0 m; since v3 her YI hexagram's two trigrams (FET table) raise ranges in the four diagonal wedges
  (`RANGE_RELIEF`, `CH_MOUNT` adds, kept off the axes; LEARNINGS §38d). The ground shader draws her plate (night body, kingdom tints, ink by level, woodcut grain,
  EDO contours); the sky draws the organism as a constellation (`DeepFieldSky.constellation`). The site's Land tab
  (`qing.html`, `lib/qingdom-chart.js`) draws the same map. Shots: `--view=aerial|relief|ground|border_n --qing=0x…`.

**Research source:** `tehironclad/entropy-ai-pulse`. Attach it read-only when a WP says "port from …".
Notes from the contracts' author (Maria), sorted into verified / her reading / not live / ignore: LEARNINGS §25.
