# Dysnomia

[![tests](https://github.com/tehironclad/dysnomia-game/actions/workflows/tests.yml/badge.svg)](https://github.com/tehironclad/dysnomia-game/actions/workflows/tests.yml) [![latest release](https://img.shields.io/github/v/release/tehironclad/dysnomia-game)](https://github.com/tehironclad/dysnomia-game/releases/latest) [![licence: MIT](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)

**Free, open source (MIT), and a community project:** not made, endorsed or run by the creator of
Dysnomia. Download it at **https://enterdysnomia.com/download**, or build it yourself from this code.

- **Your keys never touch the game.** No seed phrase or private-key field exists. A small page in your
  browser hands each transaction to your wallet extension, and you approve every one.
- **Explore without a wallet.** Every QING can be visited with nothing connected.
- **Read what it does:** wallet rules in [`SECURITY.md`](SECURITY.md) and
  [`docs/SECURITY_AUDIT.md`](docs/SECURITY_AUDIT.md); every chain fact in [`docs/LEARNINGS.md`](docs/LEARNINGS.md).
- **Builds come from this repo.** GitHub Actions builds each release from a commit here
  ([`release.yml`](.github/workflows/release.yml)); the download page lists that commit and each file's SHA-256.

| | |
|---|---|
| ![A QING's skyline, one tower per player, built from their real bars](docs/media/skyline.webp) | ![Sunny pours your drink in Sunny's Pub](docs/media/pour.webp) |
| ![The blacklight rave arcade](docs/media/rave.webp) | ![The Affection Fair and the Upsilon Rocket](docs/media/fair.webp) |
| ![Seated pool against another player](docs/media/pool.webp) | ![The Field: every QING on PulseChain](docs/media/field.webp) |

### First launch on a Mac or Windows
The builds aren't signed with an Apple or Microsoft certificate yet, so the first launch shows a warning.
That is about the missing certificate, not the file: check its SHA-256 against the download page.

**Mac (once):**
1. Unzip it and drag **Dysnomia** into **Applications**.
2. Double-click it. When macOS says it can't be opened, click **Done** (not Move to Bin).
3. Open **System Settings → Privacy & Security**, scroll to the bottom, and next to "Dysnomia was blocked"
   click **Open Anyway**. Enter your Mac password, then click **Open Anyway** again.

On macOS 14 or older, right-click Dysnomia → **Open** → **Open** also works. If macOS says the app "is damaged",
run this once in Terminal, then open it again:

```bash
xattr -dr com.apple.quarantine /Applications/Dysnomia.app
```

**Windows:** if SmartScreen says "Windows protected your PC", click **More info → Run anyway**.

### Build it yourself
1. Install [Godot 4.6.1](https://godotengine.org/download/archive/4.6.1-stable/) (standard, not .NET).
2. Clone this repo and open `project.godot`, then press F5. Or run `./play.sh` / `play.bat`.
3. Checks: `GODOT=godot tools/check.sh` (import, compile, unit tests). See [`docs/BUILDING.md`](docs/BUILDING.md).
4. Want to help? Read [`CONTRIBUTING.md`](CONTRIBUTING.md).

A viewport onto a living on-chain organism. Dysnomia renders the Dysnomia contracts on PulseChain (chain
369) as a world you can walk:
- every territory's ground is its own Julia set;
- every number carries its source and its block;
- every change you see was made by a real transaction.

It is built with **Godot 4.6** (GDScript). The specification is [`dysnomia-game-spec.md`](dysnomia-game-spec.md)
(v2). The verified facts are in [`docs/LEARNINGS.md`](docs/LEARNINGS.md).

## Play

1. Open the project in Godot 4.6 and press F5, or run a release build.
2. From the front door you can:
   - **Enter the Field** (all ~940 territories), or search for a territory and **Warp** to it;
   - **Connect wallet**, which opens a small page in your browser where your wallet signs;
   - **Enter the Void** to create your identity: Forge, Bind, Name, Wake, Play.
3. In a territory, walk to the Core. Each spot has its own move:

| Spot | Move |
|---|---|
| a pylon | Su |
| the Fornax well | Fuel: Fornax to the QING raises Ω per Su for everyone (the owners can withdraw it) |
| another player's tower | Tip 1 Ⓐ to its builder |
| the Room's door, B | run the venue (bouncers only): the cover charge, the guest list, staff, the bouncer divisor |
| the arcade's roof lift, or the tower's sky deck | Galactic Golf: six holes projected out from the roof, a real swing (three presses), clubs, a black-hole cup; 1 Ⓐ a round or practice |
| Esc → You → Where to keep it… | your tokens on wallet / LAU / YUE, what each place counts for, and moving them (a YUE is one way) |
| the door | the Room |
| the centre | Beat |
| the plinth | WORLD range |
| the monolith | the Void |

Every move previews from your wallet first. Nothing reports success until the chain does.

| Key | Action |
|---|---|
| WASD · Space · Shift · Ctrl | move · jump (triple) · sprint · crouch |
| Mouse (click the game to capture it) · arrow keys · right stick | look around (arrows work while running) |
| Tab · Z | fly · first/third person |
| E | use (Su, Room, Beat, WORLD, Void) |
| H | how is this drawn? (sources and formulas) |
| M | the Field |
| G | Guide: the acts |
| F | flashlight |
| Esc | the menu: resume, controls, guide, "show me around" (the first landing tour), settings, the Field, front door, quit |
| 5 · 6 · 7 · 8 | emotes: wave · dance · sit · talk (others online see them; moving ends one) |
| F1 · F2 · F3 | controls · settings · performance overlay |
| F10 | photo mode: a free camera, the HUD hidden, a framed picture with the block; E saves a PNG (Esc menu: Open the photos folder) |
| Gamepad | left stick move · right stick look · A jump · X use · Y fly · Start the menu (F1 lists the rest) |
| , · ; · . | your own music: previous · pause/play · next (drop .ogg / .mp3 / .wav in Settings › Music › Open folder; request songs from others over the game server) |

F1 in game lists the same controls, read from the input map. Any key can be changed in Settings › Controls…

**Explore** lands where people are: the QING with the most players online by the game server's counts, else a developed one. **Your look** (a front door button; it opens by itself on the first launch) picks your head, outfit and body on this machine, with or without a wallet; a wallet's outfit is what everyone else sees.

## Your avatar

You're a suited LAU in a GTA-style third-person view: the mouse orbits the camera, and your character
turns to face where it runs.

The body is a rigged human (Quaternius Universal Base Characters, CC0), animated with motion-captured
clips (Quaternius Universal Animation Library, CC0): idle, walk, jog, sprint, crouch, jump and a
swimming stroke for jetpack flight. It wears a dark armoured suit with trim in your identity colour.

The head comes from your LAU's own on-chain name and symbol. RatKing's symbol is 🐀👑, so RatKing is a rat
with a crown. Names and emoji for aliens, frogs/Pepe, dogs, cats, skulls, robots, hamsters, foxes, pigs,
apes and birds work the same way. Everyone else is the clockwork LAU bear.

You can also pick your own head on the identity card. That choice is stored on your machine only.

## What to do (press O)

The **Opportunities** board is read from the chain at one block.
- **Hot spots:** the territories where a Su pays Hypobar, ranked by Ω (only 27 of 942 today).
- **Within reach:** leads you can take, with the exact Su count and its gas cost in PLS.
- **Your crowns:** territories you lead, and how many Su a rival needs to pass you.
- **Build together:** how many Su lift a territory to its next tier.
- **Your record:** your streak of DysnomiaDays with a reaction, read from your YUE logs, plus how much of
  today is left.

When someone takes your lead, or you take theirs, you get an alert with the block.

## Day and night

A Dysnomia day is 34 hours, read from block timestamps, so everyone shares it. By day the land sits in hard,
airless sunlight; at night the towers' windows light up, the fair's bulbs and searchlights come on, and a City's
aurora shows. The Steward at the Core greets you, explains what the land asks, and comments on the weather.

React three days running and your tower carries a flame. (A named season every 100,000 blocks can be shown on the
clock from Settings; it is off by default.)

## Weather

Dysnomia has no air, so the sky is clear: stars, Eris, the sun, the Mandelbrot set with this territory's point
marked. Every now and then something rolls through, and the chain decides it: the hash of every 180th block (about
every half hour), mixed with the territory's address, rolls clear, a dust storm or a meteor shower, when it starts,
how long it lasts and from where. Everyone at that territory sees the same storm at the same blocks; the ticker names
the block, and H shows the rule. One block in four also throws a shooting star. Settings can turn the weather off. The front door's sky card lists which QINGs have a storm or a shower this half hour, with a Go button. A shower leaves craters where the block hash says the meteors fell, a storm leaves
a film of dust that settles over the rest of its half hour, and every new block sends a band of light up the towers.

## Territories grow

A territory builds up as people react there. All of this is chain state, so every visitor sees the same
city.
- **The tier comes from the Hypobar total.** Bars only ever grow, so a city never decays:

  | Tier | Hypobar total | What appears |
  |---|---|---|
  | Wild | none | bare regolith |
  | Outpost | any | a beacon |
  | Settlement | ≥ 10⁴ | landing pads |
  | Town | ≥ 10⁶ | city lights along the fractal coast |
  | City | ≥ 10⁸ | ring roads and an aurora |
  | Capital | ≥ 10⁹ | a light spire from the Heart |

- **Each player's bars there make their tower** in the skyline. The leader's is crowned.
- **The Epibar total lights the windows**, the city lights and the aurora.

`tools/live_development.gd` prints the real distribution. On 2026-11-23 it was 889 wild, 11 outposts,
9 settlements, 4 towns, 4 cities and 1 capital (RatKing).

## Places

- **A QING's hall.** Walk through the Room's door at the Core and you're inside: a sci-fi chamber built
  for that territory.
  - Its back wall is the board: the room's own on-chain lines, live.
  - Its Julia set is inlaid in the floor.
  - Holographic echoes of the latest speakers stand in front of the board.
  - Press T to speak. The door takes you back.
- **The Void.** The monolith takes you to an open space with a glass platform and a nebula sky. Void lines
  drift around you, the newest closest. Press T to speak; the portal takes you back.

## Slow PC / no graphics card (Windows)

Double-click **`play_low_end.bat`** in the project folder. It starts Godot with the lightweight
Compatibility (OpenGL) renderer and the Potato quality preset. **`play.bat`** starts the normal renderer.
Both expect Godot at `Downloads\Godot_v4.6.1-stable_win64.exe\Godot_v4.6.1-stable_win64.exe`; edit the
`GODOT=` line if yours is elsewhere. Press F2 in game to change quality.

## Without a wallet

Everything can be read without connecting: territories, bars, rooms, the Void, readiness. Only the writes
need a wallet.

## Truth contract

These rules are kept in short:
- No fabricated chain data. Loading, empty, unavailable and zero are different states, and a failed read
  shows "—".
- Every write runs simulate → sign → verify the receipt → re-read state.
- WORLD, WAR and GWAT are **not deployed** yet. The game watches the deployer and only says "live" once a
  wired WORLD is verified on chain.

For building, tests and tools, see [`docs/BUILDING.md`](docs/BUILDING.md).

## Licence

Code: [MIT](LICENSE). Assets keep their own licences (CC0 models and textures from Quaternius and
Poly Haven, OFL fonts; see [`assets/CREDITS.md`](assets/CREDITS.md)). The Folklore cartridges in
`assets/arcade/cartridges/` are Maria's original work, included with credit.
