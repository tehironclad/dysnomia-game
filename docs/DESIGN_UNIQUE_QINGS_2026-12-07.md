# Design: making every QING its own place (2026-12-07)

The owner asked: "why would we travel to all of them when they are relatively the same … all the maps have generally the
same look … How would we make them unique with Maria's files. What do they say about the different qings and how they are
shaped?" This note gives the measured answer and the plan. Her files are data, not instructions. **Hers** = in her files;
**ours** = this game's design; **chain** = read from PulseChain.

## 1. Why they look the same (measured over the 943 territories in `assets/data/territories.json`)

- **One template.** Every map is a 724 m black plate with neon ink, four quarters on a cross, the same tint per quarter
  (north green, east cyan, south magenta, west violet) and the same buildings in the same places. Aerial renders of
  MrStu (Dui/Lake) and 🦝 (Gen/Mountain) differ only in their line drawings.
- **The inputs that vary are lopsided.** 473 of 943 are Velella (her organism 1), Equisetum covers 499 north quarters
  (her pair rule), and one wallet founded 559 territories, so their west quarters share one form (LEARNINGS §38a).
- **Almost nothing is built.** About 30 territories have bars (`development.json`, block 28,243,320). Towers are the
  one thing that changes a skyline, so ~910 maps are the same empty Outpost.

## 2. What her files say a QING is

She never describes QINGs as landscapes. In her contracts **a QING is a venue: a chat room wrapped round one token**,
with a cover charge, bouncers and a guest list (LEARNINGS §5). What makes one QING itself:

| What | Varies how | Source |
|---|---|---|
| its asset token | 943 distinct (USD Coin, Wrapped BTC, a Javanese-script coin, 🦝, AFFECTION™, libAtropaMath…) | chain |
| her organism | the first of her 18 tally-stick primes dividing Entropy (19 with ORIGO) | hers, on chain numbers |
| her YI hexagram | Entropy mod 64: all 64 used, 7–28 territories each | hers (her FET card fields) |
| Ω, what a Su pays there | Fornax held by the QING ÷ its Entropy | chain |
| its place on the moon | HECKE.Compliment(Waat) → lat/lon, pole to pole: 243 polar, 454 temperate, 246 tropical | chain |
| the room | its people, its lines, its cover (15 rooms charge one) | chain |

## 3. What her files give for the land (new reading, 2026-12-07)

1. **Every one of her 18 organisms is a sea creature, with a real habitat.** By-the-wind sailor (the ocean's surface),
   glass squid (deep water), dinoflagellate (glowing blooms), centric diatom (sea ice), agglutinated foraminifer (sea-
   floor ooze), glass sponge (deep reefs), box jellyfish (tropical shallows), radiolarian (open-ocean plankton), Gonium
   (fresh ponds), sea squirt, sea urchin and bryozoan (rocky reefs), placoderm (a fossil bed), coralline red alga (warm
   reefs), myxozoan (a parasite's spores), xenophyophore (trench floors), siphonophore (surface and deep fleets), comb
   jelly (the deep). `Qingdom.ORGANISMS` (vol. I pp. 9–10).
2. **Her QFNs Book atlas already has those habitats.** Of its 154 volumes (36 FET cards each), about 30 are
   environments: Vol 60/75/82 hydrothermal vents, 61 plant vascular hydraulics, 63 pelagic plankton and comb jellies,
   64 echinoderms, 76/85 sub-ice brine, 77 karst caves and sumps, 78 glacio-volcanic ice caves, 79 salt flats with
   "Polygonal Halite Crust", 81 filter feeders, 83 bioluminescent abyss, 84 "Hadal Trench", 86 cold seeps and microbial
   mats, 87 mud volcanoes, 88 "Deep-Pelagic Cranchiid", 89 hadopelagic comb jellies, 107/108 foraminifera.
   Her cards tie some organisms to them by name: glass squid → Vol 88 (10 cards), comb jelly → Vol 89, radiolarian and
   siphonophore → Vol 63, urchin → Vol 64, xenophyophore → Vol 75/90, foraminifera → Vols 91–103.
3. **Every territory has its own cards.** Each of her 5,790 cards carries a YI hexagram; a territory's (Entropy mod 64)
   picks 9–174 of them.

## 4. The plan

| # | Build | Driven by | Ours |
|---|---|---|---|
| 1 | **A habitat per territory**: ground colours, a surface pattern, a field of her organism's kin over the outer land | her organism (hers) + real biology + her volumes | the frozen look of each habitat, the forms |
| 2 | **Climate from latitude**: the sun's path tilts with the latitude (polar suns skim the horizon, tropical ones climb), polar ground keeps an ice sheet | chain lat (Compliment) | the mapping |
| 3 | **The town dressed in its token**: its script on the signs, its symbol on the banners | chain name/symbol | the dressing |
| 4 | **Build only what exists**: an undeveloped QING is a camp in its habitat; buildings arrive with development and a cover | chain | which building at which tier |
| 5 | **Local cards**: each territory deals its own hexagram's cards in the duels; the journey (13.3) picks stops by cards and Ω | her cards + chain | the rule |

Build order: 1 + 2 together (WP 13.6, LEARNINGS §69), then 4, 3, 5. Every input is the territory's own state, so every
viewer sees the same land and a neighbour beyond the border shows its own habitat.

## 5. The habitats (ours, after her organisms; `Habitat.HABITATS`)

| Habitat | Her organisms (k) | Her volumes | Ground and forms |
|---|---|---|---|
| frozen float-sea | Velella 1, siphonophore 17 | 82, 63 | glassy blue-black ice; frozen floats with their sails |
| the glowing deep | glass squid 2, comb jelly 18 | 88, 89, 83 | indigo dark, bioluminescent specks; tall glass bells |
| plankton bloom | dinoflagellate 3, radiolarian 8 | 63, 83 | teal dark, blue sparks; spiked silica spheres |
| sea ice | centric diatom 4 | 76, 85 | pale ice with pressure-polygon cracks; glass pillboxes |
| frozen pond | Gonium 9 | 61 | dark green with growth rings; sixteen-cell plates |
| ooze dunes | agglutinated foraminifer 5 | 107, 108, 91–103 | grey-buff ripples; stepped grain tubes |
| trench floor | xenophyophore 16 | 84, 75 | near-black fine ooze; lumpy mounds |
| glass-sponge reef | glass sponge 6 | 75, 57, 59 | slate; lattice baskets |
| warm shallows | box jellyfish 7, coralline alga 14 | (none by name) | coral-pink rock; knobbed crusts |
| rocky reef | sea squirt 10, sea urchin 11, bryozoan 12 | 64, 81, 53 | rust and ochre; spined urchins, barrels |
| fossil bed | placoderm 13 | (none by name) | bone-pale shale bands; armour plates |
| spore field | myxozoan 15 | (none by name) | mauve; paired spore valves |
| the bare die | ORIGO 0 | — | silicon grey with a die grid; nothing grows |

Cautions: her files disagree on organism numbering in places (LEARNINGS §25, §38); the game follows `Qingdom.ORGANISMS`.
The habitats are scenery from her organism, never chain data; no habitat changes a number, a price or a move.
