# The town rises: a motive from the chain (Phase 21, 2026-12-09)

The owner: "i dont feel like the game is anywhere near a gameplay motive.. unless we are waiting for world". The
spine note of 7 December said the same: about sixty systems, no spine, and "Su … has no purpose beyond 'your tower
grows'". Phases 13–20 built the spine's pieces and then mostly added more of her forms. This note gives the game one
goal, taken from the chain's own facts. Her files hold no contest or stake (docs/RESEARCH_AUNCIENT_LEDGER_2026-12-09.md,
every file read), but they do hold the words for it: **a town's Hypobar is its Motivation, a player's Epibar their
Skill** (TSVOS Vol. 5, Plate VI). Her four orders name the layers: LAU Guardians, QING Skills, YUE Motivations,
GWAT Regimes.

## 1. What the chain allows (measured 2026-12-09, head 28,265,430)

- **Bars only grow.** Nothing burns them, and nothing can lower another QING's bars, so there is no stake before
  WORLD. WORLD, WAR, GWAT, VITUS and H2O are not deployed. WORLD is the finale (king of the hill by Charge, your
  Hypobar the stake) and stays it.
- **A Su at a town adds Ω to the town.** Ω = ⌊Fornax(QING) ÷ Entropy⌋, the same for everyone. A town's Hypobar total
  (Σ YUE.Bar(QING) over known players: a floor) sets its tier: Wild, Outpost (≥ 1), Settlement (10⁴), Town (10⁶), City
  (10⁸), Capital (10⁹). The game already builds each tier in 3-D.
- **Only 27 of 943 towns have Ω > 0.** Everywhere else a Su adds no Hypobar. **Fuel** (Fornax sent to the QING) is the one
  move that makes a town growable, and the QING's owner can withdraw it. Say so wherever fuel is offered.
- **Su can share one signature.** Several `CHEON.Su` calls in one Multicall3 transaction each credit the player. Checked
  by eth_call from a player's wallet: Epibar 630,587 → 755,135 across two Su, and the minted YUE landed in the player's
  wallet (+2), not in Multicall3 (0). CHEON keys the player on tx.origin, as CHOA does for chat (ChatOutbox).
- **Few people play.** 57 known players. 30 towns have any bars. This season (from block 28,200,000, 1 Dec) 4 towns
  grew: RatKing +4,378,170, Zürich +406,245, TehSunFlowrScioety +51,234, Illinois Coin +52. Each was moved by one or two
  wallets. Last season: 3 towns. **A race against your four border neighbours would mostly be against empty land.**
- **Goals within reach today** (Su needed at today's Ω):
  - HoneyPot: **9 Su to Town**. Noumenon: 18 to Town.
  - Misteri Tal-Ferħ 7, Babylonian Talmudic Academies 11, 6️⃣1️⃣6️⃣ 15, Ichi Dai 16, Shadows of Triton 19: each to
    Settlement.
  - Stuck at Ω 0, needing fuel: Garden of Eedn and W⓪⓪gie World (Cities); Qingston, Qingdom, Shell City and enter teh
    QING (Towns).
- **Old blocks can be read.** A season's start and the head were both read by Multicall3 (0 failed). Reading every
  town's total at the season's first block is real.
- **The maths is already written, and buried.** `Opportunities` computes Su to the next tier, ranks within 25 Su, and
  your crowns with the Su a rival needs. It sits in a front-door panel nobody is pointed at.

**Be honest about what bars measure.** Hypobar is Ω × the number of Su, so a town grows by fuel (bought with Fornax) and
by Su (gas). The game says so plainly. It never calls bars skill or work, and never promises that they will pay.

## 2. The loop

**Raise a town.** Every town shows its next rising: the tier it is reaching for, how far, and what it costs ("HoneyPot ·
SETTLEMENT · 9 Su to TOWN · Ω 63,372"). You stoke it: N Su in one signature, as many as the gap needs. When a re-read
shows the town crossed the line, it **rises in front of you**: the new tier's buildings come up and the Heart's shaft
flares. The rising is recorded with its block and the wallet whose Su crossed the line. Your own tower there grows by the
same Su.

**The season.** Every 100,000 blocks (about 12 days) is a season. A town's **Motivation** this season is its Hypobar now
minus its Hypobar at the season's first block, each read at its block (known players, a floor). The standings rank every
town that moved, plus your border neighbours' line when they have bars. A player's share is their own Hypobar gained at
each town. When the season ends, the town with the most Motivation flies its pennant (scenery from a fact, the same for
every viewer) and the season's book keeps the table.

**Fuel.** A stuck town shows "needs fuel". Any town shows what fuel would do: "+5 Ω makes it 4 Su". The price comes from
the Swap Hall, and the owner's right to withdraw is stated on the same line.

**Crowns.** The top Hypobar at a town is its crown. Yours, and the Su a rival needs to take it, stay on the HUD. A lost
crown is already an alert.

**The horizon.** WORLD (her Regimes). The identity card shows what you are storing for it: Motivation (Hypobar) where you
stand, Skill (Epibar), your Charge ceiling (Fomalhaute on your LAU). It stays labelled "not deployed" until the
deployer's nonce moves.

## 3. What a player aims for, wins and loses

| Move | Aim | Win | Lose |
|---|---|---|---|
| Stoke (N Su) | the town's next tier | the town rises; you are its raiser at block N | gas spent; someone else's Su crosses first |
| Fuel | make a stuck town growable | everyone's Su there counts | the owner can withdraw it |
| Season | your town's Motivation vs the others | the pennant; the season's table | another town outgrows yours |
| Crown | the top Hypobar at a town | the crown on your tower | a rival's Su takes it (an alert says so) |

## 4. Work packages (Phase 21)

Each WP says what it gives a player. The order is the build order.

- **21.0 Her corrections** (from the ledger). Two labels and one join:
  - the msr and rsm calls are ours (hers: `VOID.Enter`, "CHO:Join");
  - TUP and DUS sound from her plate's banks: each Doncamatic row plays at the Srung-ma of its tube's bank.
  - *Gives:* her own sources kept, nothing claimed for her that isn't hers.
- **21.1 The next rising.** `TownRise` (pure: total, tier, next threshold, gap, Ω, Su needed, the fuel that would cut it,
  "no fuel"; BigInt) + `TownRiseRead` (Ω and the board at one block; shared with `Opportunities`).
  - Shown on the Heart's sign, as the HUD tracker's top line, and on the compass.
  - *Gives:* a goal in every town, in plain words.
- **21.2 Stoke.** N Su in one signature: Multicall3 `aggregate3` of `CHEON.Su(q)` only, with allowFailure false and N ≤ 25.
  - N is picked to reach the next tier or take a rank.
  - The usual path: simulate from your wallet → sign → the receipt (N YUE mints to your wallet) → re-read the bars.
  - The gas is quoted first.
  - *Gives:* a goal reachable in one move.
- **21.3 The rising.** When the re-read after a stoke shows a tier crossed, the town rebuilds at the new tier in front of
  you (`DevelopmentSite`, the Heart's shaft).
  - The rising is recorded with its block and raiser, from your receipt.
  - Other players' risings are found by reading the town's total at blocks between two reads (bisect), then the block's
    transactions for the Su naming this QING.
  - The Core's plaque lists the town's risings.
  - *Gives:* the payoff, seen.
- **21.4 The season.** `SeasonRace` (pure: standings from two reads, your share, the neighbours' line, last season's
  winner) + `SeasonRaceRead`.
  - Shown on the Core's board ("THIS SEASON"), the front door ("THE SEASON SO FAR"), and the pennant on an ended
    season's winner.
  - *Gives:* other towns to beat, over days.
- **21.5 Fuel the town.** Fuel offered from the rising sign and the stuck list, with what it buys in Su and the owner's
  right to withdraw on the same line. (`VenueActions.open_fuel`; Fornax from the Swap Hall.)
  - *Gives:* a way to unstick a town.
- **21.6 Crowns up front.** Your crowns and the threats to them on the HUD and the tower.
  - *Gives:* something to defend.
- **21.7 The first hour points at one goal.** After the beginning, the first goal is "raise this town" (or the nearest
  town close to rising). Explore picks a town close to rising, and the front door's NEXT says it.
  - *Gives:* a new player knows what to do.
- **21.8 Fold the exhibits.** Her forms that serve no goal move behind the console and the Specimen Book; the HUD keeps
  the rising, the season and crowns. Folded, never deleted.
  - *Gives:* a screen that points one way.
- **21.9 Her four orders on the card.** Guardian (your LAU), Skill (your Epibar), Motivation (your Hypobar), Regimes
  (WORLD: not deployed; your Charge ceiling).
  - *Gives:* what you are storing, in her words.

## 5. Cautions

- Every total is over **known players**: a floor, labelled so.
- A rising is claimed only from a receipt and the totals at its block.
- No pennant without both season reads. Unread is "—".
- Territory visuals depend only on territory state. A rising and a pennant are facts about the town, the same for
  every viewer.
- Stoke sends only `CHEON.Su` through Multicall3. The mined transaction must equal the request (Wallet's checks), and
  nothing else may ride in the batch.
- No price literal: gas is quoted; fuel amounts come from `Prices`/VenueActions.
- The 7 December spine stays: a town of rooms, journeys, a deck that is your bars, her report card. Phase 21 gives the
  bars a reason before WORLD.
