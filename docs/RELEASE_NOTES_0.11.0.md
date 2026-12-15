# Dysnomia 0.11.0: the land rush

Draft notes for the release after 0.10.0 (2026-12-13). Paste them into the GitHub release once it is built; the
workflow's own line (download link, commit, "a community project") stays under them.

## WORLD is live

**Entropy World** went live on 13 December 2026: a copy of WORLD, WAR and GWAT that the community launched (it is not
Maria's own WORLD, which is not deployed). The game checks that the contracts on the chain are exactly the reviewed
build before it believes them. Around every town lies a board of land cells, and this release makes fighting over it
the game's new goal. How it works, in plain words: enterdysnomia.com/how-to-play.

## Paint the land with your feet

- **The land is under your feet now.** Around every Heart the town's board lies on the plaza as glowing tiles, each in
  its holder's own colour; the empty ones wait in dim glass.
- **Walk to claim.** Press E on an empty tile in reach and it lights amber; keep walking and every empty tile you step on
  is painted too (up to 12). Press E again and they are all claimed in one signature. Esc clears the paint.
- The tiles change colour the moment the chain says a cell changed hands, with a bloom where it happened.

## Raven against Eagle

- **Every player has a side.** Your bars choose it: ■ Raven if your Hypobar leads, ◆ Eagle if your Epibar does. A Su at a fuelled
  town pulls you to Raven; Fornax on your LAU pulls you to Eagle. The two sides come from Maria's moieties; the war is the game's.
- **Every cell you hold counts for your side.** The front door shows the war as a tug of war across the whole moon, who leads, and
  which side you fight for.
- **Towns fly their side.** The land tiles and pillars take their holders' side colours (platinum-blue Raven, ruby Eagle), the seat's
  crown wears its holder's side, and four standards at the board's corners fly the town's side and its score.
- **Houses: sides players make.** Found a house with one line in any town's chat (`/house Night Owls`), or join one. Once a
  house has three members, its members' land counts for it, in its own colour on the tiles, the standards and the front door.
  No caps and no founder powers. You can also choose Raven or Eagle on purpose (`/house raven`), or leave (`/house leave`).
  The website's land map (enterdysnomia.com/land) shows the houses too, and can found and join them from the browser.
- **Coats of arms.** Every house gets its own crest, drawn from its name (shield, division, metal and charge), on the town standards,
  the houses panel and the website. Raven and Eagle bear their ■ and ◆.
- **The moon at war.** On the front door and the Field, every town where land is held raises a spire of light in its side's
  colour, taller the more it holds. The website's land map turns the same moon in your browser, crests on the spires.
- **Calls to arms.** Mark a cell of a town for your side (`/call 2,-1`, or "Orders…" at the war table): a beam of your
  side's colour stands on it for about six hours, and your side sees it as its goal. It is answered when someone on your
  side takes the cell.
- **Bounties in VITUS and H2O.** Put VITUS or H2O on a cell (`/bounty 2,-1 0.5 h2o`): whoever takes it next claims it, and
  you pay them from the panel, a checked transfer to the wallet the chain shows took it. It shows PAID once the transfer is
  read. A gold coin turns over the cell while it is open. WAR's CO2, which every struck raid adds to, is shown beside them.
- **House halls.** Once a house stands, every member's tower in a town hangs the house's coat of arms under a ring in its
  colour. The town where a house has the most members building is its hall: its banners flank the Room's door, and its arms
  turn over its members' towers. The houses panel lists each house's halls.
- **Replay the war.** On the front door, "▶ Replay the war" plays every proven take so far on the moon, in order: a drum and a
  ring of light at each, the moon turning each town to face you, a line naming who took what and where. The website's land map
  has the same replay.
- **The side crown:** when a season closes, the side holding the most land wears its crown. Season 282's went to ◆ Eagle, 167 to 22.

## Take land

- **The war table** stands at the plinth in every town. It shows the town's land, your roll, and what each cell holds,
  read from the chain. The board is now 17 × 17 cells: your cells in ice, everyone else's in pink.
- **Code** takes a cell when your roll is at least its value. A Code is also a Su, so the town grows too.
- **Claim ×N** takes up to 12 empty cells in one signature. Each take is proven by its receipt.
- **Your stake, before you pay:** how many cells your roll can take here now, and what would make it stronger. The
  fixes are buttons: put this town's token or Fomalhaute on your LAU, or fix your wagon.
- **The seat** is a town's middle cell. Its holder's name floats in a crown over the Heart. Your HUD offers the seat
  when it is empty, or when this block's roll beats it.
- **The land rush** on the front door: who holds the most land, the towns fought over, and your place.

## The land fights back

- When someone takes a cell you held, you are told at once (or at your next launch), with a **Win it back** button that
  opens the war table on that cell.
- When land changes hands in the town you stand in, a beam of light marks the cell. Red means it was yours.
- Stand on a held cell's pillar to see who holds it, and contest it.
- Every take and struck raid goes into the activity feed.

## Raids, keeps and crowns

- **Raids:** each place on a town's raid ladder has a high score. The war table shows it, who set it, and your roll this
  block, so you know before you pay whether a raid would strike. A struck raid bursts from the plinth as water.
- **Keeps:** a raid's roll can create a whole new town. You can now walk into a keep: it has its own land to fight over.
- **The land crown:** when a season (100,000 blocks, about 11½ days) closes, whoever holds the most land wears its crown.
  The first one, season 282, went to "⽍", who took 167 cells at Zürich QING in its last hour.
- **Ranks** on your card: Surveyor, Claimant, Landholder, Dowser, Keeper and Land-crowned. Three moon vehicles can now
  also be opened by playing WORLD.

## What is real money

The tokens you play with trade on PulseX, and moves cost gas. Your score, VITUS, H2O, seats and crowns are proof of
play, not money: nobody buys or sells them today. Nothing in the game promises a profit.

## Fixed

- The game now reads batched moves (several Codes or raids in one transaction): most of the first takes were batched,
  and the land rush had shown 4 takes where the chain held 26.
- The game keeps what it has read of WORLD on your computer, so the land rush is ready in seconds after the first launch,
  and it never announces old takes as news or names a crown before it has read everything.
- Snapshots of every town, its development and its players are from block ~28,297,140.
